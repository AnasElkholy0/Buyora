create or replace function public.create_direct_order(
  p_request_id uuid,
  p_product_id uuid,
  p_quantity integer,
  p_customer jsonb,
  p_payment_method text,
  p_coupon_code text default ''
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_existing public.orders%rowtype;
  v_product public.products%rowtype;
  v_coupon public.coupons%rowtype;
  v_order public.orders%rowtype;
  v_unit_price numeric(12,2);
  v_subtotal numeric(12,2);
  v_discount numeric(12,2) := 0;
  v_delivery numeric(12,2) := 0;
  v_total numeric(12,2);
  v_code text := upper(trim(coalesce(p_coupon_code, '')));
begin
  if v_uid is null then
    raise exception 'Sign in before checkout';
  end if;
  if p_payment_method not in ('cash_on_delivery', 'demo_online') then
    raise exception 'Unsupported payment method';
  end if;
  if p_quantity is null or p_quantity < 1 or p_quantity > 99 then
    raise exception 'Quantity must be between 1 and 99';
  end if;

  perform pg_advisory_xact_lock(hashtext(v_uid::text), hashtext(p_request_id::text));
  select * into v_existing
  from public.orders
  where user_id = v_uid and request_id = p_request_id;
  if found then
    return jsonb_build_object(
      'orderId', v_existing.id,
      'orderNumber', v_existing.order_number,
      'total', v_existing.total
    );
  end if;

  select * into v_product
  from public.products
  where id = p_product_id and is_active
  for update;
  if not found then
    raise exception 'Product is unavailable';
  end if;
  if v_product.stock < p_quantity then
    raise exception 'Product % has insufficient stock', v_product.title;
  end if;

  v_unit_price := round(v_product.price * (1 - v_product.discount_percentage / 100), 2);
  v_subtotal := v_unit_price * p_quantity;

  if v_code <> '' then
    select * into v_coupon from public.coupons where code = v_code for update;
    if not found or not v_coupon.is_active
      or (v_coupon.starts_at is not null and v_coupon.starts_at > now())
      or (v_coupon.expires_at is not null and v_coupon.expires_at < now())
      or (v_coupon.usage_limit is not null and v_coupon.used_count >= v_coupon.usage_limit)
      or v_subtotal < v_coupon.minimum_order_amount then
      raise exception 'Coupon is invalid or cannot be used for this order';
    end if;
    if v_coupon.discount_type = 'percentage' then
      v_discount := round(v_subtotal * v_coupon.discount_value / 100, 2);
    else
      v_discount := v_coupon.discount_value;
    end if;
    if v_coupon.maximum_discount_amount is not null then
      v_discount := least(v_discount, v_coupon.maximum_discount_amount);
    end if;
    v_discount := least(v_discount, v_subtotal);
    update public.coupons set used_count = used_count + 1 where code = v_code;
  end if;

  select coalesce((value #>> '{}')::numeric, 0) into v_delivery
  from public.store_settings where key = 'delivery_fee';
  v_total := greatest(0, v_subtotal - v_discount + v_delivery);

  insert into public.orders (
    order_number, request_id, user_id, customer, payment_method, coupon_code,
    subtotal, discount, delivery_fee, total, status_history
  ) values (
    'BUY-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10)),
    p_request_id, v_uid, coalesce(p_customer, '{}'::jsonb), p_payment_method,
    nullif(v_code, ''), v_subtotal, v_discount, v_delivery, v_total,
    jsonb_build_array(jsonb_build_object('status', 'pending', 'at', now()))
  ) returning * into v_order;

  insert into public.order_items (order_id, product_id, title, thumbnail, quantity, unit_price)
  values (v_order.id, v_product.id, v_product.title, v_product.thumbnail, p_quantity, v_unit_price);

  update public.products
  set stock = stock - p_quantity, updated_at = now()
  where id = v_product.id;

  insert into public.inventory_logs (product_id, product_title, quantity_change, reason, order_id)
  values (v_product.id, v_product.title, -p_quantity, 'Direct order placed', v_order.id);

  update public.orders
  set items = coalesce((
    select jsonb_agg(jsonb_build_object(
      'productId', product_id,
      'title', title,
      'thumbnail', thumbnail,
      'quantity', quantity,
      'unitPrice', unit_price
    ))
    from public.order_items where order_id = v_order.id
  ), '[]'::jsonb)
  where id = v_order.id;

  update public.profiles
  set total_orders = total_orders + 1, updated_at = now()
  where id = v_uid;

  return jsonb_build_object(
    'orderId', v_order.id,
    'orderNumber', v_order.order_number,
    'total', v_order.total
  );
end;
$$;

revoke all on function public.create_direct_order(uuid, uuid, integer, jsonb, text, text) from public, anon;
grant execute on function public.create_direct_order(uuid, uuid, integer, jsonb, text, text) to authenticated;

create or replace function public.get_checkout_config()
returns jsonb language sql stable security invoker set search_path = public
as $$
  select jsonb_build_object(
    'deliveryFeeMinor', round((value #>> '{}')::numeric * 100)::integer,
    'currency', 'USD'
  ) from public.store_settings where key = 'delivery_fee';
$$;

create or replace function public.create_order(
  p_request_id uuid, p_customer jsonb, p_payment_method text, p_coupon_code text default ''
)
returns jsonb language plpgsql security definer set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_existing public.orders%rowtype;
  v_line record;
  v_subtotal numeric(12,2) := 0;
  v_discount numeric(12,2) := 0;
  v_delivery numeric(12,2) := 0;
  v_total numeric(12,2);
  v_order public.orders%rowtype;
  v_coupon public.coupons%rowtype;
  v_code text := upper(trim(coalesce(p_coupon_code, '')));
begin
  if v_uid is null then raise exception 'Sign in before checkout'; end if;
  if p_payment_method not in ('cash_on_delivery','demo_online') then
    raise exception 'Unsupported payment method';
  end if;
  perform pg_advisory_xact_lock(hashtext(v_uid::text), hashtext(p_request_id::text));
  select * into v_existing from public.orders where user_id = v_uid and request_id = p_request_id;
  if found then return jsonb_build_object('orderId',v_existing.id,'orderNumber',v_existing.order_number,'total',v_existing.total); end if;

  for v_line in
    select ci.product_id,ci.quantity,p.title,p.thumbnail,p.price,p.discount_percentage,p.stock,p.is_active
    from public.cart_items ci join public.products p on p.id = ci.product_id
    where ci.user_id = v_uid for update of p
  loop
    if not v_line.is_active or v_line.stock < v_line.quantity then
      raise exception 'Product % is unavailable or has insufficient stock', v_line.title;
    end if;
    v_subtotal := v_subtotal + round(v_line.price * (1 - v_line.discount_percentage / 100),2) * v_line.quantity;
  end loop;
  if v_subtotal <= 0 then raise exception 'Your cart is empty'; end if;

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
      v_discount := round(v_subtotal * v_coupon.discount_value / 100,2);
    else
      v_discount := v_coupon.discount_value;
    end if;
    if v_coupon.maximum_discount_amount is not null then v_discount := least(v_discount,v_coupon.maximum_discount_amount); end if;
    v_discount := least(v_discount,v_subtotal);
    update public.coupons set used_count = used_count + 1 where code = v_code;
  end if;

  select coalesce((value #>> '{}')::numeric,0) into v_delivery
  from public.store_settings where key = 'delivery_fee';
  v_total := greatest(0,v_subtotal - v_discount + v_delivery);
  insert into public.orders (order_number,request_id,user_id,customer,payment_method,coupon_code,subtotal,discount,delivery_fee,total,status_history)
  values (
    'BUY-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,10)),
    p_request_id,v_uid,coalesce(p_customer,'{}'::jsonb),p_payment_method,nullif(v_code,''),
    v_subtotal,v_discount,v_delivery,v_total,jsonb_build_array(jsonb_build_object('status','pending','at',now()))
  ) returning * into v_order;

  for v_line in
    select ci.product_id,ci.quantity,p.title,p.thumbnail,p.price,p.discount_percentage
    from public.cart_items ci join public.products p on p.id = ci.product_id
    where ci.user_id = v_uid for update of p
  loop
    insert into public.order_items (order_id,product_id,title,thumbnail,quantity,unit_price)
    values (v_order.id,v_line.product_id,v_line.title,v_line.thumbnail,v_line.quantity,
      round(v_line.price * (1 - v_line.discount_percentage / 100),2));
    update public.products set stock = stock - v_line.quantity, updated_at = now() where id = v_line.product_id;
    insert into public.inventory_logs (product_id,product_title,quantity_change,reason,order_id)
    values (v_line.product_id,v_line.title,-v_line.quantity,'Order placed',v_order.id);
  end loop;
  update public.orders set items = coalesce((
    select jsonb_agg(jsonb_build_object(
      'productId',product_id,'title',title,'thumbnail',thumbnail,
      'quantity',quantity,'unitPrice',unit_price
    )) from public.order_items where order_id = v_order.id
  ),'[]'::jsonb) where id = v_order.id;
  delete from public.cart_items where user_id = v_uid;
  update public.profiles set total_orders = total_orders + 1,updated_at = now() where id = v_uid;
  return jsonb_build_object('orderId',v_order.id,'orderNumber',v_order.order_number,'total',v_order.total);
end;
$$;

create or replace function public.update_order_status(
  p_order_id uuid,p_status text,p_mark_paid boolean default false
)
returns void language plpgsql security definer set search_path = public
as $$
declare v_order public.orders%rowtype; v_line record;
begin
  if not private.is_admin() then raise exception 'Admin access required'; end if;
  select * into v_order from public.orders where id = p_order_id for update;
  if not found then raise exception 'Order not found'; end if;
  if p_mark_paid and (v_order.status <> 'delivered' or v_order.payment_method <> 'cash_on_delivery') then
    raise exception 'Only delivered cash-on-delivery orders can be marked paid';
  end if;
  if not p_mark_paid and p_status not in ('processing','shipped','delivered','cancelled') then raise exception 'Unsupported order status'; end if;
  if not p_mark_paid and not (
    (v_order.status = 'pending' and p_status in ('processing','cancelled')) or
    (v_order.status = 'processing' and p_status in ('shipped','cancelled')) or
    (v_order.status = 'shipped' and p_status = 'delivered')
  ) then raise exception 'Invalid order status transition'; end if;

  if not p_mark_paid and p_status = 'cancelled' then
    for v_line in select product_id,title,quantity from public.order_items where order_id = v_order.id loop
      if v_line.product_id is not null then
        update public.products set stock = stock + v_line.quantity,updated_at = now() where id = v_line.product_id;
      end if;
      insert into public.inventory_logs (product_id,product_title,quantity_change,reason,order_id,changed_by)
      values (v_line.product_id,v_line.title,v_line.quantity,'Order cancelled',v_order.id,auth.uid());
    end loop;
  end if;
  if not p_mark_paid and p_status = 'delivered' and not v_order.revenue_recognized then
    update public.profiles set total_spending = total_spending + v_order.total,updated_at = now() where id = v_order.user_id;
  end if;
  update public.orders set
    status = case when p_mark_paid then status else p_status end,
    payment_status = case when p_mark_paid then 'paid' else payment_status end,
    revenue_recognized = revenue_recognized or (not p_mark_paid and p_status = 'delivered'),
    status_history = case when p_mark_paid then status_history else
      status_history || jsonb_build_array(jsonb_build_object('status',p_status,'at',now())) end,
    updated_at = now()
  where id = v_order.id;
end;
$$;

create or replace function public.adjust_stock(p_product_id uuid,p_delta integer,p_reason text)
returns void language plpgsql security definer set search_path = public
as $$
declare v_product public.products%rowtype;
begin
  if not private.is_admin() then raise exception 'Admin access required'; end if;
  if p_delta = 0 or abs(p_delta) > 9999 then raise exception 'Invalid stock change'; end if;
  select * into v_product from public.products where id = p_product_id for update;
  if not found then raise exception 'Product not found'; end if;
  if v_product.stock + p_delta < 0 then raise exception 'Stock cannot be negative'; end if;
  update public.products set stock = stock + p_delta,updated_at = now() where id = p_product_id;
  insert into public.inventory_logs (product_id,product_title,quantity_change,reason,changed_by)
  values (p_product_id,v_product.title,p_delta,nullif(trim(p_reason),''),auth.uid());
end;
$$;

revoke all on function public.get_checkout_config() from public, anon;
revoke all on function public.create_order(uuid,jsonb,text,text) from public, anon;
revoke all on function public.update_order_status(uuid,text,boolean) from public, anon;
revoke all on function public.adjust_stock(uuid,integer,text) from public, anon;
grant execute on function public.get_checkout_config() to authenticated;
grant execute on function public.create_order(uuid,jsonb,text,text) to authenticated;
grant execute on function public.update_order_status(uuid,text,boolean) to authenticated;
grant execute on function public.adjust_stock(uuid,integer,text) to authenticated;

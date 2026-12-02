create table public.customer_addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  label text not null default 'Home',
  recipient_name text not null,
  phone text not null,
  address text not null,
  city text not null,
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (length(trim(label)) between 1 and 40),
  check (length(trim(recipient_name)) between 2 and 100),
  check (length(trim(phone)) between 7 and 30),
  check (length(trim(address)) between 5 and 300),
  check (length(trim(city)) between 2 and 100)
);
create index customer_addresses_user_idx on public.customer_addresses(user_id, created_at desc);
create unique index customer_addresses_one_default_per_user
  on public.customer_addresses(user_id) where is_default;
alter table public.customer_addresses enable row level security;
create policy customer_addresses_owner on public.customer_addresses for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
grant select, insert, update, delete on public.customer_addresses to authenticated;

create table public.customer_preferences (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  payment_method text not null default 'cash_on_delivery'
    check (payment_method in ('cash_on_delivery', 'demo_online')),
  order_updates_enabled boolean not null default true,
  updated_at timestamptz not null default now()
);
alter table public.customer_preferences enable row level security;
create policy customer_preferences_owner on public.customer_preferences for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
grant select, insert, update on public.customer_preferences to authenticated;

create table public.user_notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  order_id uuid references public.orders(id) on delete set null,
  title text not null,
  body text not null,
  notification_type text not null default 'order',
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
create index user_notifications_user_created_idx
  on public.user_notifications(user_id, created_at desc);
alter table public.user_notifications enable row level security;
create policy user_notifications_owner_read on public.user_notifications for select to authenticated
  using (user_id = (select auth.uid()));
create policy user_notifications_owner_update on public.user_notifications for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
grant select on public.user_notifications to authenticated;
grant update (is_read) on public.user_notifications to authenticated;

create table public.product_reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  order_item_id uuid not null unique references public.order_items(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  title text not null default '',
  body text not null default '',
  created_at timestamptz not null default now(),
  check (length(title) <= 120),
  check (length(body) <= 2000)
);
create index product_reviews_user_created_idx on public.product_reviews(user_id, created_at desc);
alter table public.product_reviews enable row level security;
create policy product_reviews_owner_read on public.product_reviews for select to authenticated
  using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy product_reviews_owner_delete on public.product_reviews for delete to authenticated
  using (user_id = (select auth.uid()) or (select private.is_admin()));
grant select, delete on public.product_reviews to authenticated;

create or replace function public.get_available_vouchers()
returns table (
  code text,
  discount_type text,
  discount_value numeric,
  minimum_order_amount numeric,
  maximum_discount_amount numeric,
  expires_at timestamptz
)
language sql stable security definer set search_path = public
as $$
  select c.code, c.discount_type, c.discount_value,
         c.minimum_order_amount, c.maximum_discount_amount, c.expires_at
  from public.coupons c
  where c.is_active
    and (c.starts_at is null or c.starts_at <= now())
    and (c.expires_at is null or c.expires_at >= now())
    and (c.usage_limit is null or c.used_count < c.usage_limit)
  order by c.expires_at nulls last, c.code;
$$;
revoke all on function public.get_available_vouchers() from public, anon;
grant execute on function public.get_available_vouchers() to authenticated;

create or replace function public.get_reviewable_order_items()
returns table (
  order_item_id uuid,
  product_id uuid,
  title text,
  thumbnail text,
  order_number text,
  purchased_at timestamptz
)
language sql stable security definer set search_path = public
as $$
  select oi.id, oi.product_id, oi.title, oi.thumbnail, o.order_number, o.created_at
  from public.order_items oi
  join public.orders o on o.id = oi.order_id
  where o.user_id = auth.uid()
    and o.status = 'delivered'
    and oi.product_id is not null
    and not exists (
      select 1 from public.product_reviews r where r.order_item_id = oi.id
    )
  order by o.created_at desc;
$$;
revoke all on function public.get_reviewable_order_items() from public, anon;
grant execute on function public.get_reviewable_order_items() to authenticated;

create or replace function public.submit_product_review(
  p_order_item_id uuid,
  p_rating integer,
  p_title text default '',
  p_body text default ''
)
returns uuid
language plpgsql security definer set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_product_id uuid;
  v_review_id uuid;
  v_title text := trim(coalesce(p_title, ''));
  v_body text := trim(coalesce(p_body, ''));
begin
  if v_uid is null then raise exception 'Sign in to write a review'; end if;
  if p_rating < 1 or p_rating > 5 then raise exception 'Rating must be between 1 and 5'; end if;
  if length(v_title) > 120 or length(v_body) > 2000 then raise exception 'Review is too long'; end if;
  select oi.product_id into v_product_id
  from public.order_items oi
  join public.orders o on o.id = oi.order_id
  where oi.id = p_order_item_id and o.user_id = v_uid and o.status = 'delivered';
  if v_product_id is null then raise exception 'Only delivered purchases can be reviewed'; end if;
  insert into public.product_reviews(user_id, product_id, order_item_id, rating, title, body)
  values (v_uid, v_product_id, p_order_item_id, p_rating, v_title, v_body)
  returning id into v_review_id;
  update public.products p
  set rating = coalesce((
    select round(avg(r.rating)::numeric, 2)
    from public.product_reviews r where r.product_id = v_product_id
  ), 0), updated_at = now()
  where p.id = v_product_id;
  return v_review_id;
end;
$$;
revoke all on function public.submit_product_review(uuid, integer, text, text) from public, anon;
grant execute on function public.submit_product_review(uuid, integer, text, text) to authenticated;

create or replace function private.refresh_product_rating()
returns trigger language plpgsql security definer set search_path = public
as $$
declare v_product_id uuid := coalesce(new.product_id, old.product_id);
begin
  update public.products p
  set rating = coalesce((
    select round(avg(r.rating)::numeric, 2)
    from public.product_reviews r where r.product_id = v_product_id
  ), 0), updated_at = now()
  where p.id = v_product_id;
  return coalesce(new, old);
end;
$$;
create trigger refresh_product_rating_after_review
  after delete on public.product_reviews
  for each row execute function private.refresh_product_rating();

create or replace function public.update_my_profile(p_name text)
returns void language plpgsql security definer set search_path = public
as $$
declare v_uid uuid := auth.uid(); v_name text := trim(coalesce(p_name, ''));
begin
  if v_uid is null then raise exception 'Sign in to update your profile'; end if;
  if length(v_name) < 2 or length(v_name) > 100 then raise exception 'Name must be between 2 and 100 characters'; end if;
  update public.profiles set name = v_name, updated_at = now() where id = v_uid;
  update auth.users set raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb) || jsonb_build_object('name', v_name)
  where id = v_uid;
end;
$$;
revoke all on function public.update_my_profile(text) from public, anon;
grant execute on function public.update_my_profile(text) to authenticated;

create or replace function public.set_default_address(p_address_id uuid)
returns void language plpgsql security definer set search_path = public
as $$
declare v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'Sign in to manage addresses'; end if;
  perform pg_advisory_xact_lock(hashtext(v_uid::text), hashtext('default_address'));
  if not exists (select 1 from public.customer_addresses where id = p_address_id and user_id = v_uid) then
    raise exception 'Address not found';
  end if;
  update public.customer_addresses set is_default = false where user_id = v_uid and is_default;
  update public.customer_addresses set is_default = true, updated_at = now()
  where id = p_address_id and user_id = v_uid;
end;
$$;
revoke all on function public.set_default_address(uuid) from public, anon;
grant execute on function public.set_default_address(uuid) to authenticated;

create or replace function private.notify_customer_order_change()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  v_enabled boolean := true;
  v_title text;
  v_body text;
begin
  select coalesce(order_updates_enabled, true) into v_enabled
  from public.customer_preferences where user_id = new.user_id;
  if v_enabled is false then return new; end if;
  if tg_op = 'INSERT' then
    v_title := 'Order received';
    v_body := 'Your Buyora order ' || new.order_number || ' has been placed.';
  elsif new.status is distinct from old.status then
    v_title := 'Order update';
    v_body := 'Order ' || new.order_number || ' is now ' || replace(new.status, '_', ' ') || '.';
  else
    return new;
  end if;
  insert into public.user_notifications(user_id, order_id, title, body, notification_type)
  values (new.user_id, new.id, v_title, v_body, 'order');
  return new;
end;
$$;
create trigger notify_customer_on_order_change
  after insert or update of status on public.orders
  for each row execute function private.notify_customer_order_change();

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public'
      and tablename = 'user_notifications'
  ) then
    alter publication supabase_realtime add table public.user_notifications;
  end if;
end $$;

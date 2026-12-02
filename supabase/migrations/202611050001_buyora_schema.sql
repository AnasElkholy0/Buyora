create extension if not exists pgcrypto;

create schema if not exists private;
revoke all on schema private from public, anon;
grant usage on schema private to authenticated;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null default '', email text not null default '',
  role text not null default 'customer' check (role in ('customer', 'admin')),
  total_orders integer not null default 0,
  total_spending numeric(12,2) not null default 0,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.categories (
  id uuid primary key default gen_random_uuid(), name text not null, slug text not null unique,
  image_url text not null default '', is_active boolean not null default true,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.products (
  id uuid primary key default gen_random_uuid(), source_id text unique,
  title text not null, description text not null default '', price numeric(12,2) not null check (price >= 0),
  discount_percentage numeric(5,2) not null default 0 check (discount_percentage between 0 and 100),
  category text not null default '', brand text not null default '', thumbnail text not null default '',
  images text[] not null default '{}', rating numeric(3,2) not null default 0 check (rating between 0 and 5),
  stock integer not null default 0 check (stock >= 0), is_featured boolean not null default false,
  is_active boolean not null default true,
  created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.favorites (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade, created_at timestamptz not null default now(),
  unique (user_id, product_id)
);
create table public.cart_items (
  id uuid primary key default gen_random_uuid(), user_id uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  quantity integer not null check (quantity between 1 and 99), updated_at timestamptz not null default now(),
  unique (user_id, product_id)
);
create table public.coupons (
  code text primary key, is_active boolean not null default true,
  discount_type text not null check (discount_type in ('percentage', 'fixed')),
  discount_value numeric(12,2) not null check (discount_value >= 0), minimum_order_amount numeric(12,2) not null default 0,
  maximum_discount_amount numeric(12,2), starts_at timestamptz, expires_at timestamptz,
  usage_limit integer, used_count integer not null default 0
);
create table public.orders (
  id uuid primary key default gen_random_uuid(), order_number text not null unique, request_id uuid not null,
  user_id uuid not null references public.profiles(id), customer jsonb not null default '{}',
  status text not null default 'pending' check (status in ('pending','processing','shipped','delivered','cancelled')),
  payment_method text not null check (payment_method in ('cash_on_delivery','demo_online')),
  payment_status text not null default 'unpaid' check (payment_status in ('unpaid','paid')),
  coupon_code text, items jsonb not null default '[]',
  subtotal numeric(12,2) not null, discount numeric(12,2) not null default 0,
  delivery_fee numeric(12,2) not null default 0, total numeric(12,2) not null,
  revenue_recognized boolean not null default false, status_history jsonb not null default '[]',
  created_at timestamptz not null default now(), updated_at timestamptz not null default now(),
  unique (user_id, request_id)
);
create table public.order_items (
  id uuid primary key default gen_random_uuid(), order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null, title text not null, thumbnail text not null default '',
  quantity integer not null check (quantity > 0), unit_price numeric(12,2) not null,
  created_at timestamptz not null default now()
);
create table public.inventory_logs (
  id uuid primary key default gen_random_uuid(), product_id uuid references public.products(id) on delete set null,
  product_title text not null, quantity_change integer not null, reason text not null,
  order_id uuid references public.orders(id) on delete set null, changed_by uuid references public.profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create table public.store_settings (key text primary key, value jsonb not null);
insert into public.store_settings (key,value) values ('delivery_fee','0'::jsonb) on conflict do nothing;

create index products_active_category_idx on public.products (is_active, category);
create index orders_user_created_idx on public.orders (user_id, created_at desc);
create index orders_status_created_idx on public.orders (status, created_at desc);
create index cart_items_user_idx on public.cart_items (user_id, updated_at desc);
create index cart_items_product_idx on public.cart_items (product_id);
create index inventory_logs_product_created_idx on public.inventory_logs (product_id, created_at desc);
create index inventory_logs_order_idx on public.inventory_logs (order_id);
create index inventory_logs_changed_by_idx on public.inventory_logs (changed_by);
create index favorites_product_idx on public.favorites (product_id);
create index order_items_order_idx on public.order_items (order_id);
create index order_items_product_idx on public.order_items (product_id);

create or replace function private.is_admin()
returns boolean language sql stable security definer set search_path = public
as $$ select exists (select 1 from public.profiles where id = (select auth.uid()) and role = 'admin'); $$;

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public
as $$ begin
  insert into public.profiles (id,name,email)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'name', new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.email,'')
  );
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.prevent_profile_role_change()
returns trigger language plpgsql security definer set search_path = public
as $$ begin
  if new.role is distinct from old.role and not private.is_admin() then
    raise exception 'Only an admin can change account roles';
  end if;
  return new;
end; $$;
create trigger protect_profile_role before update on public.profiles
for each row execute procedure public.prevent_profile_role_change();

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.favorites enable row level security;
alter table public.cart_items enable row level security;
alter table public.coupons enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.inventory_logs enable row level security;
alter table public.store_settings enable row level security;

create policy profiles_read on public.profiles for select to authenticated
using (id = (select auth.uid()) or (select private.is_admin()));
create policy profiles_update on public.profiles for update to authenticated
using ((select private.is_admin()))
with check ((select private.is_admin()));
create policy categories_anon_read on public.categories for select to anon
using (is_active);
create policy categories_customer_admin_read on public.categories for select to authenticated
using (is_active or (select private.is_admin()));
create policy categories_admin_insert on public.categories for insert to authenticated
with check ((select private.is_admin()));
create policy categories_admin_update on public.categories for update to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));
create policy categories_admin_delete on public.categories for delete to authenticated
using ((select private.is_admin()));
create policy products_anon_read on public.products for select to anon
using (is_active);
create policy products_customer_admin_read on public.products for select to authenticated
using (is_active or (select private.is_admin()));
create policy products_admin_insert on public.products for insert to authenticated
with check ((select private.is_admin()));
create policy products_admin_update on public.products for update to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));
create policy products_admin_delete on public.products for delete to authenticated
using ((select private.is_admin()));
create policy favorites_owner on public.favorites for all to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy cart_owner on public.cart_items for all to authenticated
using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy coupons_admin_read on public.coupons for select to authenticated
using ((select private.is_admin()));
create policy coupons_admin_insert on public.coupons for insert to authenticated
with check ((select private.is_admin()));
create policy coupons_admin_update on public.coupons for update to authenticated
using ((select private.is_admin())) with check ((select private.is_admin()));
create policy coupons_admin_delete on public.coupons for delete to authenticated
using ((select private.is_admin()));
create policy orders_owner_admin_read on public.orders for select to authenticated
using (user_id = (select auth.uid()) or (select private.is_admin()));
create policy order_items_owner_admin_read on public.order_items for select to authenticated using (
  exists (select 1 from public.orders o where o.id = order_id and
    (o.user_id = (select auth.uid()) or (select private.is_admin())))
);
create policy inventory_admin_read on public.inventory_logs for select to authenticated
using ((select private.is_admin()));
create policy settings_authenticated_read on public.store_settings for select to authenticated
using ((select auth.uid()) is not null);

insert into storage.buckets (id,name,public) values ('product-images','product-images',true)
on conflict (id) do update set public = true;
create policy product_images_public_read on storage.objects for select
using (bucket_id = 'product-images');
create policy product_images_admin_insert on storage.objects for insert to authenticated
with check (bucket_id = 'product-images' and (select private.is_admin()));
create policy product_images_admin_update on storage.objects for update to authenticated
using (bucket_id = 'product-images' and (select private.is_admin()))
with check (bucket_id = 'product-images' and (select private.is_admin()));
create policy product_images_admin_delete on storage.objects for delete to authenticated
using (bucket_id = 'product-images' and (select private.is_admin()));

do $$
declare table_name text;
begin
  foreach table_name in array array[
    'profiles','categories','products','favorites','cart_items','orders',
    'order_items','inventory_logs'
  ] loop
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public' and pg_publication_tables.tablename = table_name
    ) then
      execute format('alter publication supabase_realtime add table public.%I', table_name);
    end if;
  end loop;
end; $$;

-- Public clients can only read the active catalog. RLS remains the row filter.
revoke all on all tables in schema public from anon;
grant select on public.categories, public.products to anon;
alter default privileges for role postgres in schema public
  revoke all on tables from anon;
alter default privileges for role postgres in schema public
  revoke execute on functions from public;

-- Only authenticated users need this helper for admin-aware RLS policies.
revoke all on function private.is_admin() from public, anon;
grant execute on function private.is_admin() to authenticated;
revoke all on function public.handle_new_user() from public, anon, authenticated;
revoke all on function public.prevent_profile_role_change() from public, anon, authenticated;

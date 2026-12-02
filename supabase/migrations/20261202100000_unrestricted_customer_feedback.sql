create table public.customer_product_reviews (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  product_id uuid not null references public.products(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  title text not null default '' check (length(title) <= 120),
  body text not null default '' check (length(body) between 2 and 2000),
  created_at timestamptz not null default now(),
  unique (user_id, product_id)
);
create index customer_product_reviews_product_created_idx
  on public.customer_product_reviews(product_id, created_at desc);
alter table public.customer_product_reviews enable row level security;
create policy customer_product_reviews_owner_read
  on public.customer_product_reviews for select to authenticated
  using (user_id = (select auth.uid()) or (select private.is_admin()));
grant select on public.customer_product_reviews to authenticated;

create or replace function private.recalculate_product_rating(p_product_id uuid)
returns void language sql security definer set search_path = public
as $$
  with active_reviews as (
    select r.user_id, r.product_id, r.rating
    from public.product_reviews r
    where r.product_id = p_product_id
      and not exists (
        select 1 from public.customer_product_reviews newer
        where newer.user_id = r.user_id and newer.product_id = r.product_id
      )
    union all
    select r.user_id, r.product_id, r.rating
    from public.customer_product_reviews r
    where r.product_id = p_product_id
  ), averages as (
    select coalesce(round(avg(rating)::numeric, 2), 0) as rating
    from active_reviews
  )
  update public.products p
  set rating = averages.rating, updated_at = now()
  from averages
  where p.id = p_product_id;
$$;
revoke all on function private.recalculate_product_rating(uuid)
  from public, anon, authenticated;

create or replace function private.refresh_product_rating()
returns trigger language plpgsql security definer set search_path = public
as $$
declare v_product_id uuid := coalesce(new.product_id, old.product_id);
begin
  perform private.recalculate_product_rating(v_product_id);
  return coalesce(new, old);
end;
$$;
revoke all on function private.refresh_product_rating()
  from public, anon, authenticated;

drop trigger if exists refresh_product_rating_after_review on public.product_reviews;
create trigger refresh_product_rating_after_review
  after insert or update or delete on public.product_reviews
  for each row execute function private.refresh_product_rating();
create trigger refresh_product_rating_after_customer_review
  after insert or update or delete on public.customer_product_reviews
  for each row execute function private.refresh_product_rating();

create or replace function public.submit_product_review(
  p_order_item_id uuid,
  p_rating integer,
  p_title text default '',
  p_body text default ''
)
returns uuid language plpgsql security definer set search_path = public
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
  perform private.recalculate_product_rating(v_product_id);
  return v_review_id;
end;
$$;
revoke all on function public.submit_product_review(uuid, integer, text, text) from public, anon;
grant execute on function public.submit_product_review(uuid, integer, text, text) to authenticated;

create or replace function public.upsert_product_feedback(
  p_product_id uuid,
  p_rating integer,
  p_title text default '',
  p_body text default ''
)
returns uuid language plpgsql security definer set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_review_id uuid;
  v_title text := trim(coalesce(p_title, ''));
  v_body text := trim(coalesce(p_body, ''));
begin
  if v_uid is null then raise exception 'Sign in to rate a product'; end if;
  if p_rating < 1 or p_rating > 5 then raise exception 'Rating must be between 1 and 5'; end if;
  if length(v_title) > 120 then raise exception 'Review title is too long'; end if;
  if length(v_body) < 2 or length(v_body) > 2000 then raise exception 'Comment must be between 2 and 2000 characters'; end if;
  if not exists (select 1 from public.products where id = p_product_id and is_active) then
    raise exception 'Product is unavailable';
  end if;
  insert into public.customer_product_reviews(user_id, product_id, rating, title, body)
  values (v_uid, p_product_id, p_rating, v_title, v_body)
  on conflict (user_id, product_id) do update
    set rating = excluded.rating,
        title = excluded.title,
        body = excluded.body,
        created_at = now()
  returning id into v_review_id;
  perform private.recalculate_product_rating(p_product_id);
  return v_review_id;
end;
$$;
revoke all on function public.upsert_product_feedback(uuid, integer, text, text) from public, anon;
grant execute on function public.upsert_product_feedback(uuid, integer, text, text) to authenticated;

drop function public.get_public_product_reviews(uuid);
create function public.get_public_product_reviews(p_product_id uuid)
returns table (
  rating integer,
  title text,
  body text,
  created_at timestamptz,
  customer_count bigint,
  review_count bigint,
  one_star_count bigint,
  two_star_count bigint,
  three_star_count bigint,
  four_star_count bigint,
  five_star_count bigint
)
language sql stable security definer set search_path = public
as $$
  with active_reviews as (
    select r.user_id, r.product_id, r.rating, r.title, r.body, r.created_at
    from public.product_reviews r
    where r.product_id = p_product_id
      and not exists (
        select 1 from public.customer_product_reviews newer
        where newer.user_id = r.user_id and newer.product_id = r.product_id
      )
    union all
    select r.user_id, r.product_id, r.rating, r.title, r.body, r.created_at
    from public.customer_product_reviews r
    where r.product_id = p_product_id
  ), metrics as (
    select count(distinct user_id) as customer_count,
           count(*) as review_count,
           count(*) filter (where rating = 1) as one_star_count,
           count(*) filter (where rating = 2) as two_star_count,
           count(*) filter (where rating = 3) as three_star_count,
           count(*) filter (where rating = 4) as four_star_count,
           count(*) filter (where rating = 5) as five_star_count
    from active_reviews
  )
  select r.rating, r.title, r.body, r.created_at,
         m.customer_count, m.review_count,
         m.one_star_count, m.two_star_count, m.three_star_count,
         m.four_star_count, m.five_star_count
  from active_reviews r cross join metrics m
  order by r.created_at desc
  limit 50;
$$;
revoke all on function public.get_public_product_reviews(uuid) from public, anon;
grant execute on function public.get_public_product_reviews(uuid) to anon, authenticated;

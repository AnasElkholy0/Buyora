create or replace function public.get_public_product_reviews(p_product_id uuid)
returns table (
  rating integer,
  title text,
  body text,
  created_at timestamptz,
  customer_count bigint,
  review_count bigint
)
language sql
stable
security definer
set search_path = public
as $$
  select r.rating, r.title, r.body, r.created_at,
         (select count(distinct customer.user_id)
          from public.product_reviews customer
          where customer.product_id = p_product_id) as customer_count,
         (select count(*)
          from public.product_reviews review_count
          where review_count.product_id = p_product_id) as review_count
  from public.product_reviews r
  where r.product_id = p_product_id
  order by r.created_at desc
  limit 50;
$$;

revoke all on function public.get_public_product_reviews(uuid) from public, anon;
grant execute on function public.get_public_product_reviews(uuid) to anon, authenticated;

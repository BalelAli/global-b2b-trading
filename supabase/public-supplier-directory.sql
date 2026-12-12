-- Public, read-only supplier/product directory RPC.
-- Exposes only approved public listing fields; no contact details or account identifiers.
create or replace function public.get_public_supplier_directory(
  p_search text default null,
  p_country text default null,
  p_category text default null,
  p_limit integer default 60,
  p_offset integer default 0
)
returns table (
  company_name text,
  seller_country text,
  is_verified boolean,
  product_name text,
  category text,
  description text,
  min_order_qty integer,
  price numeric,
  currency text,
  product_country text,
  created_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $function$
  select
    nullif(btrim(prf.company_name), ''),
    prf.country,
    prf.is_verified,
    pr.name,
    pr.category,
    pr.description,
    pr.min_order_qty,
    pr.price,
    pr.currency,
    pr.country,
    pr.created_at
  from public.products as pr
  join public.profiles as prf on prf.id = pr.seller_id
  where pr.status = 'active'
    and prf.role = 'seller'
    and prf.account_status = 'active'
    and (nullif(btrim(p_search), '') is null
      or pr.name ilike '%' || btrim(p_search) || '%'
      or pr.category ilike '%' || btrim(p_search) || '%'
      or pr.description ilike '%' || btrim(p_search) || '%'
      or prf.company_name ilike '%' || btrim(p_search) || '%')
    and (nullif(btrim(p_country), '') is null or prf.country ilike btrim(p_country))
    and (nullif(btrim(p_category), '') is null or pr.category ilike btrim(p_category))
  order by pr.created_at desc
  limit least(greatest(coalesce(p_limit, 60), 1), 100)
  offset greatest(coalesce(p_offset, 0), 0);
$function$;

revoke all on function public.get_public_supplier_directory(text,text,text,integer,integer) from public;
grant execute on function public.get_public_supplier_directory(text,text,text,integer,integer) to anon, authenticated;

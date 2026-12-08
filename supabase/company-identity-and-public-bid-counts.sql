-- Global B2B Trading: show company identity and public aggregate bid counts only.
-- Run once in Supabase SQL Editor after the existing marketplace migrations.
-- Exposes company name/country on public-facing posts, never personal names or emails.
-- Individual bid prices, bidder identities and private messages remain protected.

-- Public buyer feed: add the buyer's company name and country without exposing buyer_id.
create or replace view public.seller_buyer_requirement_feed
with (security_barrier = true)
as
select
  br.id,
  br.title,
  br.category,
  br.description,
  br.quantity,
  br.target_price,
  br.currency,
  br.destination_country,
  br.created_at,
  coalesce(nullif(btrim(p.company_name), ''), 'Company not provided') as company_name,
  p.country
from public.buyer_requirements as br
left join public.profiles as p on p.id = br.buyer_id
where br.status = 'open'
  and public.can_view_open_buyer_requirement_feed();

revoke all on public.seller_buyer_requirement_feed from public;
revoke all on public.seller_buyer_requirement_feed from anon;
grant select on public.seller_buyer_requirement_feed to authenticated;

-- Public seller identity helper: returns only company name and country for sellers
-- who have an active product listing. It never returns full_name, email or phone.
create or replace function public.get_public_seller_companies(p_seller_ids uuid[])
returns table (seller_id uuid, company_name text, country text)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, nullif(btrim(p.company_name), ''), p.country
  from public.profiles as p
  where p.id = any(coalesce(p_seller_ids, array[]::uuid[]))
    and p.role = 'seller'
    and public.is_current_user_active()
    and exists (
      select 1
      from public.products as pr
      where pr.seller_id = p.id
        and pr.status = 'active'
    );
$$;

revoke all on function public.get_public_seller_companies(uuid[]) from public, anon;
grant execute on function public.get_public_seller_companies(uuid[]) to authenticated;

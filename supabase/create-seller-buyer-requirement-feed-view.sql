-- Global B2B Trading: stable, privacy-safe read path for the Seller Portal Buyer Feed.
-- Run this after the earlier fix-buyer-requirement-feed-permissions.sql.
-- Sellers can read commercial fields only; buyer_id and private contact data are not exposed.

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
  p.company_name,
  p.country
from public.buyer_requirements as br
left join public.profiles as p
  on p.id = br.buyer_id
where br.status = 'open'
  and public.can_view_open_buyer_requirement_feed();

revoke all on public.seller_buyer_requirement_feed from public;
revoke all on public.seller_buyer_requirement_feed from anon;
grant select on public.seller_buyer_requirement_feed to authenticated;

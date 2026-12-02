-- Allow active Seller accounts and Admins to read OPEN buyer requirements for the marketplace feed.
-- Preserve buyer privacy: sellers cannot select buyer_id or any unlisted columns.
-- Safe to re-run. Private bids and messages are not changed.

create or replace function public.can_view_open_buyer_requirement_feed()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.role in ('seller', 'admin')
      and coalesce(p.account_status, 'active') <> 'suspended'
  );
$$;

revoke all on function public.can_view_open_buyer_requirement_feed() from public;
grant execute on function public.can_view_open_buyer_requirement_feed() to authenticated;

-- Revoke any broad table-level grant before granting only public commercial fields.
revoke select on table public.buyer_requirements from authenticated;
grant select (
  id, title, category, description, quantity, target_price, currency,
  destination_country, status, created_at
) on table public.buyer_requirements to authenticated;

drop policy if exists "Sellers and admins can view open buyer requirement feed"
  on public.buyer_requirements;

create policy "Sellers and admins can view open buyer requirement feed"
on public.buyer_requirements
for select
to authenticated
using (
  status = 'open'
  and public.can_view_open_buyer_requirement_feed()
);

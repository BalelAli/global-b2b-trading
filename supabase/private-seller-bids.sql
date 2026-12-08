-- Global B2B Trading: enforce private seller-to-seller bidding.
-- Run once in Supabase SQL Editor. Safe to re-run; does not change bid data.
--
-- Sellers may read only their own bids.
-- A buyer may read every bid on their own requirement.
-- The trusted admin may read all bids.
-- The public feed must use aggregate counts only, never this table.

do $$
declare
  pol record;
begin
  -- Remove every existing SELECT/ALL policy so an older permissive policy
  -- cannot accidentally expose competing sellers' prices or identities.
  for pol in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename = 'requirement_bids'
      and cmd in ('SELECT', 'ALL')
  loop
    execute format('drop policy %I on %I.%I', pol.policyname, pol.schemaname, pol.tablename);
  end loop;
end;
$$;

create policy "Private requirement bids: owner seller or admin"
on public.requirement_bids
for select
to authenticated
using (
  public.is_current_user_active()
  and (
    -- A seller sees only the bid submitted from their own account.
    seller_id = auth.uid()

    -- The buyer who posted this requirement sees all offers for it.
    or public.is_owner_of_requirement(requirement_id)

    -- Trusted marketplace administrator retains oversight.
    or (
      lower(coalesce(auth.jwt() ->> 'email', '')) = 'balelali953@gmail.com'
      and exists (
        select 1
        from public.profiles p
        where p.id = auth.uid()
          and p.role = 'admin'
      )
    )
  )
);

grant select on public.requirement_bids to authenticated;

-- Align the seller membership insert policy with the prices displayed in the
-- homepage and seller dashboard: USD 9 monthly / USD 99 yearly.
-- Safe to re-run. Does not modify existing membership records or approvals.
-- Run after dashboard.sql and after any migration that recreates this policy.

drop policy if exists "Sellers can submit their own membership payment"
  on public.seller_memberships;

create policy "Sellers can submit their own membership payment"
on public.seller_memberships
for insert
to authenticated
with check (
  public.is_current_user_active()
  and seller_id = auth.uid()
  and public.is_current_user_seller()
  and status = 'pending'
  and starts_at is null
  and expires_at is null
  and (
    (plan = 'monthly' and amount = 9.00)
    or (plan = 'yearly' and amount = 99.00)
  )
);

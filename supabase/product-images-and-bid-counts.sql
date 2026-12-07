-- Global B2B Trading: product images and private bid-count summaries.
-- Run this migration once in Supabase SQL Editor after the existing marketplace migrations.
-- It does not change or delete existing products, RFQs, bids, or messages.

alter table public.products
  add column if not exists image_paths text[] not null default '{}'::text[];

-- Product listing images are public because active product listings are public.
-- Uploads are restricted to the authenticated seller's own folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'product-images',
  'product-images',
  true,
  5242880,
  array['image/jpeg','image/png','image/webp']
)
on conflict (id) do update
set public = true,
    file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "Public can view product listing images" on storage.objects;
create policy "Public can view product listing images"
on storage.objects for select
to anon, authenticated
using (bucket_id = 'product-images');

drop policy if exists "Active sellers can upload product listing images" on storage.objects;
create policy "Active sellers can upload product listing images"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = auth.uid()::text
  and public.is_current_user_active()
  and public.is_current_user_seller()
);

drop policy if exists "Active sellers can update their product listing images" on storage.objects;
create policy "Active sellers can update their product listing images"
on storage.objects for update
to authenticated
using (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = auth.uid()::text
  and public.is_current_user_active()
  and public.is_current_user_seller()
)
with check (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = auth.uid()::text
  and public.is_current_user_active()
  and public.is_current_user_seller()
);

drop policy if exists "Active sellers can delete their product listing images" on storage.objects;
create policy "Active sellers can delete their product listing images"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'product-images'
  and (storage.foldername(name))[1] = auth.uid()::text
  and public.is_current_user_active()
  and public.is_current_user_seller()
);

-- Exposes aggregate counts only; no bidder identities, amounts, or messages.
create or replace function public.get_product_rfq_counts(p_product_ids uuid[])
returns table (product_id uuid, bid_count bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id, count(r.id)::bigint
  from public.products p
  left join public.rfqs r on r.product_id = p.id
  where p.id = any(coalesce(p_product_ids, array[]::uuid[]))
    and (p.status = 'active' or p.seller_id = auth.uid())
  group by p.id;
$$;

revoke all on function public.get_product_rfq_counts(uuid[]) from public, anon;
grant execute on function public.get_product_rfq_counts(uuid[]) to authenticated;

create or replace function public.get_requirement_bid_counts(p_requirement_ids uuid[])
returns table (requirement_id uuid, bid_count bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select br.id, count(b.id)::bigint
  from public.buyer_requirements br
  left join public.requirement_bids b on b.requirement_id = br.id
  where br.id = any(coalesce(p_requirement_ids, array[]::uuid[]))
    and (
      br.buyer_id = auth.uid()
      or (br.status = 'open' and public.is_current_user_seller())
    )
  group by br.id;
$$;

revoke all on function public.get_requirement_bid_counts(uuid[]) from public, anon;
grant execute on function public.get_requirement_bid_counts(uuid[]) to authenticated;

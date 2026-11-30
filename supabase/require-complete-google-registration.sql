-- Global B2B Trading: require complete buyer/seller details for Google registration.
-- Apply once in Supabase SQL Editor AFTER complete-google-profile.sql and admin-users.sql.
-- Safe to re-run. Existing complete accounts and marketplace records are preserved.
--
-- Google OAuth identities are not given a marketplace profile automatically.
-- The user must complete the public registration form and then call the restricted
-- complete_my_oauth_profile() RPC. Email/password registration continues to use
-- the required signup metadata already submitted by index.html.

create or replace function public.create_profile_for_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_provider text := lower(coalesce(new.raw_app_meta_data ->> 'provider', ''));
  v_role text := new.raw_user_meta_data ->> 'role';
  v_full_name text := trim(coalesce(new.raw_user_meta_data ->> 'full_name', ''));
  v_company_name text := trim(coalesce(new.raw_user_meta_data ->> 'company_name', ''));
  v_country text := trim(coalesce(new.raw_user_meta_data ->> 'country', ''));
begin
  -- Google Auth may create an identity before the user returns from OAuth.
  -- Do not create a buyer/seller marketplace profile until the form is completed.
  if v_provider = 'google' then
    return new;
  end if;

  if v_role not in ('buyer', 'seller')
     or length(v_full_name) not between 1 and 80
     or length(v_company_name) not between 1 and 120
     or length(v_country) not between 1 and 80 then
    raise exception 'Complete account type, full name, company name and country before creating a marketplace account';
  end if;

  insert into public.profiles (id, role, full_name, company_name, country)
  values (new.id, v_role, v_full_name, v_company_name, v_country);

  return new;
end;
$$;

create or replace function public.complete_my_oauth_profile(
  p_role text,
  p_full_name text,
  p_company_name text,
  p_country text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid := auth.uid();
  v_existing_role text;
  v_existing_status text;
begin
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  if lower(coalesce(auth.jwt() ->> 'email', '')) = 'balelali953@gmail.com' then
    raise exception 'The administrator profile cannot be changed through Google role selection';
  end if;

  if p_role is null or p_role not in ('buyer', 'seller') then
    raise exception 'Choose either a buyer or seller account';
  end if;

  if length(trim(coalesce(p_full_name, ''))) not between 1 and 80
     or length(trim(coalesce(p_company_name, ''))) not between 1 and 120
     or length(trim(coalesce(p_country, ''))) not between 1 and 80 then
    raise exception 'Enter a valid name, company name and country';
  end if;

  select p.role, coalesce(p.account_status, 'active')
    into v_existing_role, v_existing_status
  from public.profiles p
  where p.id = v_user_id
  for update;

  if not found then
    insert into public.profiles (id, role, full_name, company_name, country)
    values (v_user_id, p_role, trim(p_full_name), trim(p_company_name), trim(p_country));
    return;
  end if;

  if v_existing_role not in ('buyer', 'seller') or v_existing_status <> 'active' then
    raise exception 'This account is not eligible for buyer or seller registration';
  end if;

  -- Never overwrite a previously completed buyer/seller profile on Google login.
  if exists (
    select 1 from public.profiles p
    where p.id = v_user_id
      and length(trim(coalesce(p.full_name, ''))) > 0
      and length(trim(coalesce(p.company_name, ''))) > 0
      and length(trim(coalesce(p.country, ''))) > 0
  ) then
    return;
  end if;

  -- An incomplete legacy profile can only be completed before marketplace activity.
  if exists (select 1 from public.products where seller_id = v_user_id)
     or exists (select 1 from public.rfqs where buyer_id = v_user_id)
     or exists (select 1 from public.buyer_requirements where buyer_id = v_user_id)
     or exists (select 1 from public.requirement_bids where seller_id = v_user_id)
     or exists (select 1 from public.seller_memberships where seller_id = v_user_id) then
    raise exception 'This account already has marketplace activity. Its existing role and business details were kept.';
  end if;

  update public.profiles
     set role = p_role,
         full_name = trim(p_full_name),
         company_name = trim(p_company_name),
         country = trim(p_country)
   where id = v_user_id
     and role in ('buyer', 'seller')
     and coalesce(account_status, 'active') = 'active';

  if not found then
    raise exception 'Profile could not be completed';
  end if;
end;
$$;

revoke all on function public.create_profile_for_new_user() from public;
revoke all on function public.complete_my_oauth_profile(text, text, text, text) from public;
grant execute on function public.complete_my_oauth_profile(text, text, text, text) to authenticated;

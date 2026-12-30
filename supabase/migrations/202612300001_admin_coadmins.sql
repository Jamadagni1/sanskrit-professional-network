-- Admin and co-admin access. Run this migration in Supabase SQL Editor.
-- IMPORTANT: after running it, bootstrap the first admin using the SQL below.

create table if not exists public.app_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  granted_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now()
);

alter table public.app_admins enable row level security;
revoke all on public.app_admins from anon, authenticated;

create or replace function public.is_app_admin()
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (select 1 from public.app_admins a where a.user_id = auth.uid());
$$;
revoke all on function public.is_app_admin() from public;
grant execute on function public.is_app_admin() to authenticated;

create or replace function public.grant_app_admin_by_email(p_email text)
returns text
language plpgsql security definer
set search_path = ''
as $$
declare target_id uuid;
begin
  if not exists (select 1 from public.app_admins where user_id = auth.uid()) then
    raise exception 'Only an existing admin can grant admin access';
  end if;
  select id into target_id from auth.users where lower(email) = lower(trim(p_email)) limit 1;
  if target_id is null then raise exception 'No registered account found for this email'; end if;
  insert into public.app_admins(user_id, granted_by) values (target_id, auth.uid()) on conflict (user_id) do nothing;
  return 'Admin access granted to ' || lower(trim(p_email));
end;
$$;

create or replace function public.revoke_app_admin_by_email(p_email text)
returns text
language plpgsql security definer
set search_path = ''
as $$
declare target_id uuid;
begin
  if not exists (select 1 from public.app_admins where user_id = auth.uid()) then
    raise exception 'Only an existing admin can revoke admin access';
  end if;
  select id into target_id from auth.users where lower(email) = lower(trim(p_email)) limit 1;
  if target_id is null then raise exception 'No registered account found for this email'; end if;
  if target_id = auth.uid() then raise exception 'You cannot remove your own admin access'; end if;
  delete from public.app_admins where user_id = target_id;
  return 'Admin access removed from ' || lower(trim(p_email));
end;
$$;

revoke all on function public.grant_app_admin_by_email(text) from public;
revoke all on function public.revoke_app_admin_by_email(text) from public;
grant execute on function public.grant_app_admin_by_email(text) to authenticated;
grant execute on function public.revoke_app_admin_by_email(text) to authenticated;

-- FIRST ADMIN BOOTSTRAP: replace the email and run this once after the account
-- has registered in the app. Never put an email placeholder in production.
-- insert into public.app_admins(user_id)
-- select id from auth.users where lower(email) = lower('YOUR_ADMIN_GMAIL@gmail.com')
-- on conflict (user_id) do nothing;

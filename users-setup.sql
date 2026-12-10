-- Khan's Back Office: user roles (run once in the Supabase SQL editor)

-- 1. One profile row per login, holding the role ('admin' or 'staff')
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  name text,
  role text not null default 'staff' check (role in ('admin','staff')),
  created_at timestamptz not null default now()
);
alter table public.profiles enable row level security;

-- 2. Helper: is the signed-in user an admin?
create or replace function public.is_admin()
returns boolean
language sql stable security definer
set search_path = public
as $$ select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin') $$;

revoke execute on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;

-- 3. Everyone can read their own profile; admins can read all.
--    There are deliberately NO insert/update/delete policies: roles can only be
--    changed through the admin-users function, which checks the caller is an admin.
drop policy if exists "read own profile or all if admin" on public.profiles;
create policy "read own profile or all if admin" on public.profiles
  for select to authenticated
  using (id = auth.uid() or public.is_admin());

-- 4. Any new login automatically gets a 'staff' profile
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, name)
  values (new.id, new.email, coalesce(new.raw_user_meta_data->>'name', ''))
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- 5. Everyone who can log in today becomes an admin, so nobody is locked out.
--    (Change anyone to 'staff' afterwards from the Users tab.)
insert into public.profiles (id, email, role)
select id, email, 'admin' from auth.users
on conflict (id) do nothing;

-- OPTIONAL: enforce admin-only actions in the database, not just in the page.
-- Existing policies are OR'd together, so first drop any broader policy on these
-- tables (Authentication > Policies shows their names), then:
--
-- create policy "admins update settings" on public.settings
--   for update to authenticated using (public.is_admin());
-- create policy "admins delete cars" on public.cars
--   for delete to authenticated using (public.is_admin());

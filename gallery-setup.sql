-- Khan's Cars: multi-photo gallery (run once in the Supabase SQL editor)

-- 1. One row per photo. car_id automatically matches the type of cars.id.
do $$
declare t text;
begin
  select format_type(a.atttypid, a.atttypmod) into t
  from pg_attribute a where a.attrelid = 'public.cars'::regclass and a.attname = 'id';
  execute format($f$
    create table if not exists public.car_photos (
      id bigint generated always as identity primary key,
      car_id %s not null references public.cars(id) on delete cascade,
      url text not null check (url like 'https://%%'),
      position int not null default 0,
      created_at timestamptz not null default now()
    )$f$, t);
end $$;

create index if not exists car_photos_car_idx on public.car_photos (car_id, position);

-- 2. Anyone can view photos (they are shown on the public page);
--    only signed-in staff can add, reorder or remove them.
alter table public.car_photos enable row level security;

drop policy if exists "anyone can view car photos" on public.car_photos;
create policy "anyone can view car photos" on public.car_photos
  for select to anon, authenticated using (true);

drop policy if exists "staff manage car photos" on public.car_photos;
create policy "staff manage car photos" on public.car_photos
  for all to authenticated using (true) with check (true);

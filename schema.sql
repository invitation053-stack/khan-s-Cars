-- Khan's Cars: run this once in Supabase > SQL Editor
create table settings(id int primary key default 1 check(id=1),phone text default '',cur text default 'E',tax_rate numeric default 0,tax_name text default 'VAT',tagline text default 'Quality used cars you can trust');
insert into settings(id) values(1);
create table cars(id uuid primary key default gen_random_uuid(),make text not null,model text not null,year int,km int,ask numeric default 0,disc numeric default 0,cost numeric default 0,rep numeric default 0,
 status text not null default 'Bought' check(status in('Bought','Preparing','Listed','Reserved','Sold','Returned')),photo_url text,added date default current_date,sold_on date,sold_price numeric,refund numeric,return_reason text,created_at timestamptz default now());
create table issues(id uuid primary key default gen_random_uuid(),car_id uuid references cars(id) on delete cascade,descr text not null,found date default current_date,fixed date,cost numeric default 0);
create table leads(id uuid primary key default gen_random_uuid(),name text not null,phone text,car text,note text,status text default 'New',created_at timestamptz default now());
alter table settings enable row level security;alter table cars enable row level security;alter table issues enable row level security;alter table leads enable row level security;
-- staff = any signed-in user (turn OFF public sign-ups and create staff users yourself)
create policy "all read settings" on settings for select using(true);
create policy "staff settings" on settings for update to authenticated using(true) with check(true);
create policy "staff cars" on cars for all to authenticated using(true) with check(true);
create policy "staff issues" on issues for all to authenticated using(true) with check(true);
create policy "staff leads" on leads for all to authenticated using(true) with check(true);
create policy "customers send enquiries" on leads for insert to anon with check(status='New' and length(name)<100 and length(coalesce(note,''))<1000);
-- what customers can see: no costs, no sold prices
create view public_cars as select id,make,model,year,km,ask,disc,status,photo_url,added,sold_on from cars where status in('Listed','Reserved','Sold');
grant select on public_cars to anon,authenticated;
grant select on settings to anon;grant insert on leads to anon;
insert into storage.buckets(id,name,public) values('cars','cars',true);
create policy "staff upload photos" on storage.objects for all to authenticated using(bucket_id='cars') with check(bucket_id='cars');

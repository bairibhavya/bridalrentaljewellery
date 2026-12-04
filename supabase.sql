-- Run once in a NEW Supabase project. Never run in the existing AGS database.
create extension if not exists btree_gist;
create table public.rental_owners(user_id uuid primary key references auth.users(id) on delete cascade);
create table public.jewellery(
 id text primary key check(id ~ '^[A-Z0-9-]{1,40}$'), name text not null, category text not null,
 price integer not null check(price>=0), deposit integer not null check(deposit>=0),
 image text not null default '', description text not null default '', active boolean not null default true
);
create table public.rentals(
 id uuid primary key default gen_random_uuid(), product_id text not null references public.jewellery(id),
 name text not null, phone text not null, start date not null, "end" date not null,
 rent integer not null check(rent>=0), deposit integer not null check(deposit>=0),
 status text not null default 'pending' check(status in ('pending','confirmed','picked_up','returned','cancelled')),
 created_at timestamptz not null default now(),check("end">=start)
);
alter table public.rentals add constraint rental_dates_no_overlap exclude using gist
 (product_id with =, daterange(start,"end",'[]') with &&) where(status in ('confirmed','picked_up'));
create unique index one_checkout_per_item on public.rentals(product_id) where status='picked_up';
alter table public.rental_owners enable row level security;
alter table public.jewellery enable row level security;
alter table public.rentals enable row level security;
create function public.is_owner() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.rental_owners where user_id=auth.uid())
$$;
revoke all on function public.is_owner() from public;
grant execute on function public.is_owner() to authenticated;
create policy owner_read_inventory on public.jewellery for select to authenticated using(public.is_owner());
create policy owner_add_inventory on public.jewellery for insert to authenticated with check(public.is_owner());
create policy owner_update_inventory on public.jewellery for update to authenticated using(public.is_owner()) with check(public.is_owner());
create policy owner_read_rentals on public.rentals for select to authenticated using(public.is_owner());
revoke all on public.rentals,public.jewellery,public.rental_owners from anon,authenticated;
grant select,insert,update on public.jewellery to authenticated;
grant select on public.rentals to authenticated;
-- Aggregate public view: no customer information is returned.
create function public.jewellery_catalogue(p_start date,p_end date)
returns table(id text,name text,category text,price integer,deposit integer,image text,description text,active boolean,availability text)
language sql stable security definer set search_path='' as $$
 select j.id,j.name,j.category,j.price,j.deposit,j.image,j.description,j.active,
 case when p_start is null or p_end is null or p_end<p_start then 'Select dates'
 when exists(select 1 from public.rentals r where r.product_id=j.id and r.status='picked_up' and r."end"<(now() at time zone 'Asia/Kolkata')::date) then 'Overdue'
 when exists(select 1 from public.rentals r where r.product_id=j.id and r.status='picked_up') then 'Rented out'
 when exists(select 1 from public.rentals r where r.product_id=j.id and r.status='confirmed' and r.start<=p_end and r."end">=p_start) then 'Booked'
 else 'Available' end
 from public.jewellery j where j.active order by j.id
$$;
revoke all on function public.jewellery_catalogue(date,date) from public;
grant execute on function public.jewellery_catalogue(date,date) to anon,authenticated;
-- Public request: server validates dates, quote, and available item. Pending requests do not reserve inventory.
create function public.request_rental(p_id text,p_start date,p_end date,p_name text,p_phone text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare item public.jewellery%rowtype; new_id uuid; normalized_phone text;
begin
 normalized_phone:=regexp_replace(coalesce(p_phone,''),'[^0-9]','','g');
 if length(trim(coalesce(p_name,''))) not between 2 and 80 or length(normalized_phone) not between 10 and 15 then raise exception 'Enter a valid name and phone'; end if;
 if p_start is null or p_end is null or p_start<(now() at time zone 'Asia/Kolkata')::date or p_end<p_start or p_end-p_start>30 then raise exception 'Invalid rental dates (maximum 31 days)'; end if;
 perform pg_advisory_xact_lock(hashtext(normalized_phone));
 if (select count(*) from public.rentals r where r.phone=normalized_phone and r.created_at>now()-interval '15 minutes')>=5 then raise exception 'Please wait before submitting another request';end if;
 select * into item from public.jewellery where id=p_id and active for update;
 if not found then raise exception 'Item not available'; end if;
 if exists(select 1 from public.rentals r where product_id=p_id and (r.status='picked_up' or (r.status='confirmed' and r.start<=p_end and r."end">=p_start))) then raise exception 'Item not available for these dates'; end if;
 insert into public.rentals(product_id,name,phone,start,"end",rent,deposit) values(p_id,trim(p_name),normalized_phone,p_start,p_end,item.price*(p_end-p_start+1),item.deposit) returning id into new_id;
 return jsonb_build_object('id',new_id,'status','pending');
end$$;
revoke all on function public.request_rental(text,date,date,text,text) from public;
grant execute on function public.request_rental(text,date,date,text,text) to anon,authenticated;
-- Authoritative state changes are owner-only and serialized per physical item.
create function public.change_rental(p_id uuid,p_status text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare b public.rentals%rowtype; item public.jewellery%rowtype;
begin
 if not public.is_owner() then raise exception 'Owner access required';end if;
 select * into b from public.rentals where id=p_id;
 if not found then raise exception 'Booking not found';end if;
 select * into item from public.jewellery where id=b.product_id for update;
 select * into b from public.rentals where id=p_id for update;
 if not ((b.status='pending' and p_status in ('confirmed','cancelled')) or (b.status='confirmed' and p_status in ('picked_up','cancelled','returned')) or (b.status='picked_up' and p_status='returned')) then raise exception 'Invalid transition';end if;
 if p_status='confirmed' then
 if not item.active or b."end"<(now() at time zone 'Asia/Kolkata')::date or exists(select 1 from public.rentals r where r.id<>b.id and r.product_id=b.product_id and (r.status='picked_up' or (r.status='confirmed' and r.start<=b."end" and r."end">=b.start))) then raise exception 'Item not available for these dates';end if;
 end if;
 if p_status='picked_up' and (not item.active or b.start>(now() at time zone 'Asia/Kolkata')::date or b."end"<(now() at time zone 'Asia/Kolkata')::date or exists(select 1 from public.rentals r where r.id<>b.id and r.product_id=b.product_id and r.status='picked_up')) then raise exception 'Item cannot be checked out';end if;
 update public.rentals set status=p_status where id=p_id;
 return jsonb_build_object('id',p_id,'status',p_status);
end$$;
revoke all on function public.change_rental(uuid,text) from public;
grant execute on function public.change_rental(uuid,text) to authenticated;
insert into public.jewellery(id,name,category,price,deposit,image,description) values
 ('VAI-001','Lakshmi Temple Haram','Temple',1800,3000,'/images/temple.webp','Traditional antique gold finish with elaborate Lakshmi motifs.'),
 ('VAI-002','Emerald Kundan Choker','Kundan & Polki',1200,2500,'/images/kundan.webp','A regal emerald and pearl choker with matching earrings.'),
 ('VAI-003','Royal Bridal Vaddanam','Vaddanam',2200,4000,'/images/vaddanam.webp','An ornate traditional waist belt.'),
 ('VAI-004','Pearl Temple Jhumkas','Jhumkas',450,1000,'/images/jhumkas.webp','Antique gold jhumkas with pearl drops.'),
 ('VAI-005','Ruby Polki Bridal Set','Bridal sets',2600,5000,'/images/polki.webp','Statement necklace with coordinated accessories.');

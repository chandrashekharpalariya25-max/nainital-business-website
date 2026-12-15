-- Run in a new Supabase project after owner approval. Never expose service-role keys.
create table public.staff (user_id uuid primary key references auth.users(id), role text not null check(role in ('owner','manager')));
create table public.menu_items (id bigint generated always as identity primary key, name text not null, category text not null, price_paise integer not null check(price_paise>=0), available boolean not null default false);
create table public.reservations (id uuid primary key default gen_random_uuid(), created_at timestamptz default now(), customer_id uuid not null references auth.users(id), name text not null, phone text not null, visit_at timestamptz not null, guests integer not null check(guests between 1 and 20), status text not null default 'pending' check(status in ('pending','confirmed','declined','completed')));
create table public.orders (id uuid primary key default gen_random_uuid(), customer_id uuid not null references auth.users(id), created_at timestamptz default now(), status text not null default 'pending' check(status in ('pending','accepted','preparing','ready','completed','cancelled')), total_paise bigint not null default 0);
create table public.order_items (order_id uuid references public.orders(id), menu_id bigint references public.menu_items(id), quantity integer not null check(quantity between 1 and 20), unit_price_paise integer not null, primary key(order_id,menu_id));
alter table public.staff enable row level security;
alter table public.menu_items enable row level security;
alter table public.reservations enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
create function public.is_staff() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.staff where user_id=auth.uid()) $$;
create policy staff_self on public.staff for select to authenticated using(user_id=auth.uid());
create policy menu_read on public.menu_items for select using(available or public.is_staff());
create policy menu_manage on public.menu_items for all to authenticated using(public.is_staff()) with check(public.is_staff());
create policy reservation_read on public.reservations for select to authenticated using(customer_id=auth.uid() or public.is_staff());
create policy reservation_create on public.reservations for insert to authenticated with check(customer_id=auth.uid() and status='pending' and visit_at>now());
create policy reservation_manage on public.reservations for update to authenticated using(public.is_staff()) with check(public.is_staff());
create policy order_read on public.orders for select to authenticated using(customer_id=auth.uid() or public.is_staff());
create policy order_manage on public.orders for update to authenticated using(public.is_staff()) with check(public.is_staff());
create policy items_read on public.order_items for select to authenticated using(exists(select 1 from public.orders o where o.id=order_id and (o.customer_id=auth.uid() or public.is_staff())));
create function public.place_order(items jsonb) returns uuid language plpgsql security definer set search_path='' as $$
declare oid uuid; item jsonb; m public.menu_items%rowtype; q integer; total bigint:=0;
begin
if auth.uid() is null then raise exception 'Sign in required'; end if;
if jsonb_typeof(items) is distinct from 'array' then raise exception 'Invalid cart'; end if;
if jsonb_array_length(items) not between 1 and 30 then raise exception 'Invalid cart'; end if;
insert into public.orders(customer_id) values(auth.uid()) returning id into oid;
for item in select * from jsonb_array_elements(items) loop
q:=(item->>'quantity')::integer;
if q is null or q not between 1 and 20 then raise exception 'Invalid quantity'; end if;
select * into m from public.menu_items where id=(item->>'id')::bigint and available;
if not found then raise exception 'Unavailable item'; end if;
insert into public.order_items values(oid,m.id,q,m.price_paise);
total:=total+q::bigint*m.price_paise;
end loop;
update public.orders set total_paise=total where id=oid;
return oid;
end $$;
revoke all on function public.place_order(jsonb) from public;
grant execute on function public.place_order(jsonb) to authenticated;

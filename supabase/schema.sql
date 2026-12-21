create extension if not exists pgcrypto;

create table if not exists public.ticket_bookings (
  id uuid primary key default gen_random_uuid(),
  customer_name text not null check (char_length(trim(customer_name)) between 2 and 120),
  email text not null check (char_length(email) between 3 and 254),
  phone text not null check (char_length(phone) between 5 and 40),
  quantity integer not null check (quantity between 1 and 10),
  ticket_price integer not null check (ticket_price = 3000),
  total_amount integer generated always as (quantity * ticket_price) stored,
  status text not null default 'pending' check (status in ('pending', 'paid', 'cancelled')),
  created_at timestamptz not null default now()
);

create table if not exists public.ticket_staff (
  user_id uuid primary key references auth.users (id) on delete cascade
);

alter table public.ticket_bookings enable row level security;
alter table public.ticket_staff enable row level security;

revoke all on table public.ticket_bookings from anon, authenticated;
revoke all on table public.ticket_staff from anon, authenticated;
grant insert on table public.ticket_bookings to anon;
grant select on table public.ticket_bookings to authenticated;
grant update (status) on table public.ticket_bookings to authenticated;

create or replace function public.is_ticket_staff()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.ticket_staff
    where user_id = auth.uid()
  );
$$;

revoke all on function public.is_ticket_staff() from public, anon, authenticated;
grant execute on function public.is_ticket_staff() to authenticated;

drop policy if exists "Guests can create pending ticket orders" on public.ticket_bookings;
create policy "Guests can create pending ticket orders"
  on public.ticket_bookings
  for insert
  to anon
  with check (status = 'pending');

drop policy if exists "Staff can view ticket orders" on public.ticket_bookings;
create policy "Staff can view ticket orders"
  on public.ticket_bookings
  for select
  to authenticated
  using (public.is_ticket_staff());

drop policy if exists "Staff can update ticket order status" on public.ticket_bookings;
create policy "Staff can update ticket order status"
  on public.ticket_bookings
  for update
  to authenticated
  using (public.is_ticket_staff())
  with check (public.is_ticket_staff());

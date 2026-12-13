-- Str8 To Poland — starter schema for Supabase
-- Run in Supabase SQL Editor only after creating a project.
-- IMPORTANT: never put the service_role key in browser code.
create extension if not exists pgcrypto;

create type public.account_role as enum ('buyer','seller','admin');
create type public.product_status as enum ('active','suspended','out');
create type public.order_status as enum ('pending','paid','preparing','shipped','delivered','cancelled');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  display_name text,
  role public.account_role not null default 'buyer',
  seller_verified boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.products (
  id uuid primary key default gen_random_uuid(),
  seller_id uuid not null references public.profiles(id),
  name text not null check (char_length(name) between 2 and 90),
  category text not null,
  variant text,
  description text,
  price numeric(10,2) not null check (price > 0),
  sale_price numeric(10,2) check (sale_price > 0 and sale_price < price),
  image_path text,
  status public.product_status not null default 'active',
  created_at timestamptz not null default now()
);
create table public.orders (
  id uuid primary key default gen_random_uuid(),
  buyer_id uuid not null references public.profiles(id),
  shipment_number text unique,
  shipment_status public.order_status not null default 'pending',
  recipient_name text not null,
  delivery_address jsonb not null,
  carrier text not null default 'InPost' check (carrier='InPost'),
  shipping_fee numeric(8,2) not null default 13.00 check (shipping_fee=13.00),
  total numeric(10,2) not null,
  created_at timestamptz not null default now()
);
create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid not null references public.products(id),
  seller_id uuid not null references public.profiles(id),
  quantity integer not null default 1 check (quantity > 0),
  unit_price numeric(10,2) not null
);
create table public.reports (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id),
  report_type text not null,
  body text not null check (char_length(body) >= 10),
  status text not null default 'open' check (status in ('open','in_progress','resolved')),
  created_at timestamptz not null default now()
);
create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id),
  product_id uuid references public.products(id),
  seller_id uuid references public.profiles(id),
  order_id uuid not null references public.orders(id),
  rating integer not null check (rating between 1 and 5),
  body text,
  created_at timestamptz not null default now(),
  check (product_id is not null or seller_id is not null)
);
create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  report_id uuid references public.reports(id),
  buyer_id uuid not null references public.profiles(id),
  seller_id uuid references public.profiles(id),
  created_at timestamptz not null default now()
);
create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id),
  body text not null check (char_length(body) between 1 and 4000),
  created_at timestamptz not null default now()
);
create table public.platform_settings (
  id boolean primary key default true check (id),
  maintenance_mode boolean not null default false,
  updated_at timestamptz not null default now()
);
insert into public.platform_settings(id) values(true) on conflict do nothing;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin') $$;
create or replace function public.is_verified_seller()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and (role='admin' or (role='seller' and seller_verified))) $$;

alter table public.profiles enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.reports enable row level security;
alter table public.reviews enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.platform_settings enable row level security;

-- Profiles: users can read public seller profiles; users cannot change their role.
create policy "profiles readable" on public.profiles for select to authenticated using (true);
create policy "profile self update safe fields" on public.profiles for update to authenticated
using (id=auth.uid()) with check (id=auth.uid() and role=(select role from public.profiles p where p.id=auth.uid()));
create policy "profile admin manage" on public.profiles for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Products: active products public; sellers manage only their own listings; admins manage all.
create policy "active products public" on public.products for select using (status='active' or auth.uid()=seller_id or public.is_admin());
create policy "seller insert products" on public.products for insert to authenticated with check (seller_id=auth.uid() and public.is_verified_seller());
create policy "seller update own products" on public.products for update to authenticated using (seller_id=auth.uid() and public.is_verified_seller()) with check (seller_id=auth.uid() and public.is_verified_seller());
create policy "admin product control" on public.products for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Orders and items: only buyer, involved seller or admin can read.
create policy "order parties read" on public.orders for select to authenticated using (buyer_id=auth.uid() or public.is_admin());
create policy "buyer create order" on public.orders for insert to authenticated with check (buyer_id=auth.uid());
create policy "admin manage orders" on public.orders for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy "order item parties read" on public.order_items for select to authenticated using (exists(select 1 from public.orders o where o.id=order_id and (o.buyer_id=auth.uid() or public.is_admin())) or seller_id=auth.uid());
create policy "admin manage items" on public.order_items for all to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "user own reports" on public.reports for insert to authenticated with check (user_id=auth.uid());
create policy "report parties read" on public.reports for select to authenticated using (user_id=auth.uid() or public.is_admin());
create policy "admin update reports" on public.reports for update to authenticated using (public.is_admin()) with check (public.is_admin());

create policy "reviews public read" on public.reviews for select using (true);
create policy "buyer review" on public.reviews for insert to authenticated with check (author_id=auth.uid() and exists(select 1 from public.orders o where o.id=order_id and o.buyer_id=auth.uid() and o.shipment_status='delivered'));

create policy "conversation parties read" on public.conversations for select to authenticated using (buyer_id=auth.uid() or seller_id=auth.uid() or public.is_admin());
create policy "admin create conversations" on public.conversations for insert to authenticated with check (public.is_admin());
create policy "message parties read" on public.messages for select to authenticated using (exists(select 1 from public.conversations c where c.id=conversation_id and (c.buyer_id=auth.uid() or c.seller_id=auth.uid() or public.is_admin())));
create policy "message parties send" on public.messages for insert to authenticated with check (sender_id=auth.uid() and exists(select 1 from public.conversations c where c.id=conversation_id and (c.buyer_id=auth.uid() or c.seller_id=auth.uid() or public.is_admin())));

create policy "settings public read" on public.platform_settings for select using (true);
create policy "admin settings control" on public.platform_settings for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Create profile rows on signup. Role always defaults to buyer.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public
as $$
begin
  insert into public.profiles(id,email,display_name)
  values(new.id, new.email, coalesce(new.raw_user_meta_data->>'full_name',''));
  return new;
end;
$$;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

-- IMPORTANT ADMIN SETUP:
-- 1) Sign up through Supabase Auth using minecraftdezment@gmail.com.
-- 2) Find that user's UUID in Authentication > Users.
-- 3) Run this command with the actual UUID (replace the placeholder):
-- update public.profiles set role='admin', seller_verified=true where id='PASTE-USER-UUID-HERE';
-- Never grant admin based only on a client-supplied email address.

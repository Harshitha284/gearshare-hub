-- GearShare Supabase Backend Schema (PostgreSQL + RLS)
-- Run in Supabase SQL Editor to provision profiles, gear_listings, and rental_contracts.

create extension if not exists "pgcrypto";

-- 1. User Profiles (with Govt ID verification & residential privacy split)
create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  full_name text not null,
  handle text unique,
  phone_number text not null,
  payout_upi_id text,
  verified_govt_id boolean not null default false,
  verified_residential_address boolean not null default false,
  residential_locality text not null,
  full_street_address text not null,
  rating numeric(2,1) not null default 5.0,
  completed_handovers integer not null default 0,
  response_time text default '~20 mins',
  created_at timestamptz not null default now()
);

-- 2. Gear Listings
create table if not exists public.gear_listings (
  id uuid primary key default gen_random_uuid(),
  lender_id uuid not null references public.profiles (id) on delete cascade,
  category text not null check (category in ('camera', 'camping', 'boardgames', 'audio', 'bharatanatyam', 'dance', 'electronics', 'furniture')),
  listing_mode text not null default 'rentOnly' check (listing_mode in ('rentOnly', 'sellOnly', 'rentOrSell')),
  sale_price numeric(10,2),
  title text not null,
  subtitle text,
  description text,
  condition text default 'Mint',
  serial_number text not null,
  spec_tags text[] not null default '{}',
  attributes jsonb not null default '{}'::jsonb,
  included_items text[] not null default '{}',
  daily_rate integer not null check (daily_rate > 0),
  security_deposit integer not null check (security_deposit >= 0),
  locality text not null,
  full_address text not null,
  landmark text,
  latitude double precision not null,
  longitude double precision not null,
  hub_id text not null default 'blr-south',
  images text[] not null default '{}',
  swap_open boolean not null default false,
  swap_wishlist text,
  owner_note text,
  created_at timestamptz not null default now()
);

-- 3. Rental Contracts (Escrow & 4-Point Handover Logs)
create table if not exists public.rental_contracts (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.gear_listings (id) on delete cascade,
  borrower_id uuid not null references public.profiles (id) on delete cascade,
  mode text not null default 'rent' check (mode in ('rent', 'swap', 'buy')),
  start_date date not null,
  duration_days integer not null check (duration_days >= 1),
  total_fee integer not null,
  security_deposit integer not null,
  deposit_status text not null default 'Pending' check (deposit_status in ('Pending', 'Held', 'Released', 'Disputed')),
  razorpay_order_id text,
  razorpay_payment_id text,
  razorpay_mandate_id text,
  razorpay_transfer_id text,
  swap_offer_note text,
  handover_photo_urls text[] not null default '{}',
  handover_metadata jsonb not null default '{}'::jsonb,
  authorized_at timestamptz,
  created_at timestamptz not null default now()
);

-- Storage bucket for gear photos & 4-point handover dispute captures
insert into storage.buckets (id, name, public)
values ('gearshare-media', 'gearshare-media', true)
on conflict (id) do nothing;

-- Row-Level Security Policies
alter table public.profiles enable row level security;
alter table public.gear_listings enable row level security;
alter table public.rental_contracts enable row level security;

create policy "Public listings are readable by all"
  on public.gear_listings for select using (true);

create policy "Lenders can insert their own gear"
  on public.gear_listings for insert with check (auth.uid() = lender_id);

create policy "Borrowers and lenders see their contracts"
  on public.rental_contracts for select
  using (
    auth.uid() = borrower_id
    or auth.uid() in (select lender_id from public.gear_listings where id = item_id)
  );

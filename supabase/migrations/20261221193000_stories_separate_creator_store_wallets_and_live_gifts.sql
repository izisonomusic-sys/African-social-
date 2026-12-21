-- Separate creator earnings from seller revenue; no client-side balance mutation.
alter table public.products add column if not exists product_type text not null default 'physical'
  check (product_type in ('physical','digital','service','course'));
alter table public.products add column if not exists delivery_url text;
alter table public.products add column if not exists digital_delivery_note text;
alter table public.messages add column if not exists read_at timestamptz;

create table if not exists public.stories (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 media_url text not null,
 media_type text not null default 'image' check (media_type in ('image','video')),
 caption text not null default '',
 created_at timestamptz not null default now(),
 expires_at timestamptz not null default (now() + interval '24 hours')
);
create index if not exists stories_user_expiry_idx on public.stories(user_id, expires_at desc);
alter table public.stories enable row level security;
create policy "stories visible while active" on public.stories for select to authenticated
 using (expires_at > now());
create policy "users publish own stories" on public.stories for insert to authenticated
 with check (user_id = (select auth.uid()));
create policy "users delete own stories" on public.stories for delete to authenticated
 using (user_id = (select auth.uid()));

create table if not exists public.creator_wallet_accounts (
 creator_id uuid primary key references public.profiles(id) on delete cascade,
 currency text not null default 'XOF',
 available_balance bigint not null default 0 check (available_balance >= 0),
 pending_balance bigint not null default 0 check (pending_balance >= 0),
 updated_at timestamptz not null default now()
);
alter table public.creator_wallet_accounts enable row level security;
create policy "creator reads own wallet" on public.creator_wallet_accounts for select to authenticated
 using (creator_id = (select auth.uid()));

create table if not exists public.creator_wallet_transactions (
 id uuid primary key default gen_random_uuid(),
 creator_id uuid not null references public.profiles(id) on delete cascade,
 source text not null check (source in ('video_gift','live_gift','video_monetization','adjustment','withdrawal')),
 amount bigint not null check (amount <> 0),
 currency text not null default 'XOF',
 reference_id uuid,
 status text not null default 'pending' check (status in ('pending','available','reversed','paid')),
 description text not null default '',
 created_at timestamptz not null default now()
);
create index if not exists creator_wallet_transactions_owner_idx on public.creator_wallet_transactions(creator_id,created_at desc);
alter table public.creator_wallet_transactions enable row level security;
create policy "creator reads own transactions" on public.creator_wallet_transactions for select to authenticated
 using (creator_id = (select auth.uid()));

create table if not exists public.store_wallet_accounts (
 store_id uuid primary key references public.creator_stores(id) on delete cascade,
 seller_id uuid not null references public.profiles(id) on delete cascade,
 currency text not null default 'XOF',
 available_balance bigint not null default 0 check (available_balance >= 0),
 pending_balance bigint not null default 0 check (pending_balance >= 0),
 updated_at timestamptz not null default now()
);
create index if not exists store_wallet_seller_idx on public.store_wallet_accounts(seller_id);
alter table public.store_wallet_accounts enable row level security;
create policy "seller reads own store wallets" on public.store_wallet_accounts for select to authenticated
 using (seller_id = (select auth.uid()));

create table if not exists public.store_wallet_transactions (
 id uuid primary key default gen_random_uuid(),
 store_id uuid not null references public.creator_stores(id) on delete cascade,
 seller_id uuid not null references public.profiles(id) on delete cascade,
 order_id uuid references public.orders(id) on delete set null,
 source text not null check (source in ('sale','refund','fee','withdrawal','adjustment')),
 amount bigint not null check (amount <> 0),
 currency text not null default 'XOF',
 status text not null default 'pending' check (status in ('pending','available','reversed','paid')),
 description text not null default '',
 created_at timestamptz not null default now()
);
create index if not exists store_wallet_transactions_owner_idx on public.store_wallet_transactions(seller_id,created_at desc);
alter table public.store_wallet_transactions enable row level security;
create policy "seller reads own store transactions" on public.store_wallet_transactions for select to authenticated
 using (seller_id = (select auth.uid()));

create table if not exists public.store_payout_requests (
 id uuid primary key default gen_random_uuid(),
 store_id uuid not null references public.creator_stores(id) on delete cascade,
 seller_id uuid not null references public.profiles(id) on delete cascade,
 amount bigint not null check (amount > 0),
 currency text not null default 'XOF',
 destination_label text not null,
 destination_account text not null,
 status text not null default 'requested' check (status in ('requested','reviewing','approved','paid','rejected','cancelled')),
 created_at timestamptz not null default now(),
 reviewed_at timestamptz
);
create index if not exists store_payout_requests_seller_idx on public.store_payout_requests(seller_id,created_at desc);
alter table public.store_payout_requests enable row level security;
create policy "seller reads own payout requests" on public.store_payout_requests for select to authenticated
 using (seller_id = (select auth.uid()));
create policy "seller requests own payout" on public.store_payout_requests for insert to authenticated
 with check (seller_id = (select auth.uid()) and exists (
  select 1 from public.creator_stores s where s.id = store_id and s.seller_id = (select auth.uid())
 ));

create table if not exists public.live_gift_transactions (
 id uuid primary key default gen_random_uuid(),
 live_stream_id uuid not null references public.live_streams(id) on delete cascade,
 sender_id uuid not null references public.profiles(id) on delete cascade,
 creator_id uuid not null references public.profiles(id) on delete cascade,
 gift_id uuid not null references public.gifts(id),
 quantity integer not null default 1 check (quantity between 1 and 1000),
 total_coins bigint not null check (total_coins > 0),
 creator_earning_xof bigint not null default 0 check (creator_earning_xof >= 0),
 status text not null default 'pending' check (status in ('pending','confirmed','reversed')),
 created_at timestamptz not null default now()
);
create index if not exists live_gifts_creator_idx on public.live_gift_transactions(creator_id,created_at desc);
create index if not exists live_gifts_stream_idx on public.live_gift_transactions(live_stream_id,created_at desc);
alter table public.live_gift_transactions enable row level security;
create policy "participants read live gifts" on public.live_gift_transactions for select to authenticated
 using (sender_id = (select auth.uid()) or creator_id = (select auth.uid()));
-- Gift purchases and all wallet credits are written only by trusted server-side functions/webhooks.

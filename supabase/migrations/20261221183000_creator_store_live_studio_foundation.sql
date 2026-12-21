
-- Creator commerce, studio analytics and LIVE foundation (provider-neutral; no payment/video secrets).
create table if not exists public.creator_stores (
 id uuid primary key default gen_random_uuid(),
 seller_id uuid not null unique references public.profiles(id) on delete cascade,
 store_name text not null check(char_length(store_name) between 2 and 80),
 owner_name text not null,
 phone text not null,
 email text not null,
 country text not null,
 city text not null,
 address text not null,
 description text not null default '',
 status text not null default 'pending' check(status in ('pending','active','suspended')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table public.products add column if not exists store_id uuid references public.creator_stores(id) on delete set null;
alter table public.products add column if not exists category text not null default 'Autres';
alter table public.products add column if not exists updated_at timestamptz not null default now();
alter table public.orders add column if not exists order_number text;
alter table public.orders add column if not exists updated_at timestamptz not null default now();
create table if not exists public.order_shipments (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null unique references public.orders(id) on delete cascade,
 seller_id uuid not null references public.profiles(id) on delete cascade,
 carrier text not null default '',
 tracking_number text not null default '',
 status text not null default 'preparing' check(status in ('preparing','shipped','in_transit','delivered','delivery_failed','returned')),
 shipped_at timestamptz,
 delivered_at timestamptz,
 notes text not null default '',
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.live_streams (
 id uuid primary key default gen_random_uuid(),
 creator_id uuid not null references public.profiles(id) on delete cascade,
 title text not null check(char_length(title) between 3 and 120),
 description text not null default '',
 cover_url text,
 status text not null default 'scheduled' check(status in ('scheduled','live','ended','cancelled')),
 provider text not null default 'cloudflare_stream',
 provider_live_input_id text,
 playback_url text,
 started_at timestamptz,
 ended_at timestamptz,
 viewer_peak integer not null default 0 check(viewer_peak>=0),
 created_at timestamptz not null default now()
);
create table if not exists public.live_chat_messages (
 id uuid primary key default gen_random_uuid(),
 live_id uuid not null references public.live_streams(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 body text not null check(char_length(body) between 1 and 500),
 created_at timestamptz not null default now()
);
create table if not exists public.live_moderators (
 live_id uuid not null references public.live_streams(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 added_by uuid not null references public.profiles(id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key(live_id,user_id)
);
create table if not exists public.creator_daily_analytics (
 creator_id uuid not null references public.profiles(id) on delete cascade,
 metric_date date not null,
 video_views bigint not null default 0 check(video_views>=0),
 likes bigint not null default 0 check(likes>=0),
 new_followers bigint not null default 0 check(new_followers>=0),
 profile_visits bigint not null default 0 check(profile_visits>=0),
 videos_published integer not null default 0 check(videos_published>=0),
 primary key(creator_id,metric_date)
);
create table if not exists public.creator_monetization_settings (
 creator_id uuid primary key references public.profiles(id) on delete cascade,
 video_views_enabled boolean not null default false,
 live_gifts_enabled boolean not null default false,
 video_gifts_enabled boolean not null default false,
 eligibility_status text not null default 'not_eligible' check(eligibility_status in ('not_eligible','under_review','eligible','suspended')),
 updated_at timestamptz not null default now()
);
create index if not exists live_streams_status_created_idx on public.live_streams(status,created_at desc);
create index if not exists live_chat_messages_live_created_idx on public.live_chat_messages(live_id,created_at);
create index if not exists creator_analytics_date_idx on public.creator_daily_analytics(creator_id,metric_date desc);
create index if not exists order_shipments_seller_status_idx on public.order_shipments(seller_id,status,created_at desc);
alter table public.creator_stores enable row level security;
alter table public.order_shipments enable row level security;
alter table public.live_streams enable row level security;
alter table public.live_chat_messages enable row level security;
alter table public.live_moderators enable row level security;
alter table public.creator_daily_analytics enable row level security;
alter table public.creator_monetization_settings enable row level security;
grant select,insert,update on public.creator_stores to authenticated;
grant select,insert,update on public.order_shipments to authenticated;
grant select,insert,update on public.live_streams to authenticated;
grant select,insert on public.live_chat_messages to authenticated;
grant select,insert,delete on public.live_moderators to authenticated;
grant select,insert,update on public.creator_daily_analytics to authenticated;
grant select,insert,update on public.creator_monetization_settings to authenticated;
create policy "seller manages own store" on public.creator_stores for all to authenticated using(seller_id=(select auth.uid())) with check(seller_id=(select auth.uid()));
create policy "seller manages shipments" on public.order_shipments for all to authenticated using(seller_id=(select auth.uid())) with check(seller_id=(select auth.uid()));
create policy "live streams public readable" on public.live_streams for select to anon,authenticated using(status='live' or creator_id=(select auth.uid()));
create policy "creator creates own live" on public.live_streams for insert to authenticated with check(creator_id=(select auth.uid()));
create policy "creator updates own live" on public.live_streams for update to authenticated using(creator_id=(select auth.uid())) with check(creator_id=(select auth.uid()));
create policy "live chat readable to authenticated" on public.live_chat_messages for select to authenticated using(exists(select 1 from public.live_streams l where l.id=live_id and l.status='live'));
create policy "users send live chat as themselves" on public.live_chat_messages for insert to authenticated with check(user_id=(select auth.uid()) and exists(select 1 from public.live_streams l where l.id=live_id and l.status='live'));
create policy "live moderators visible to participants" on public.live_moderators for select to authenticated using(user_id=(select auth.uid()) or exists(select 1 from public.live_streams l where l.id=live_id and l.creator_id=(select auth.uid())));
create policy "creator appoints live moderators" on public.live_moderators for insert to authenticated with check(added_by=(select auth.uid()) and exists(select 1 from public.live_streams l where l.id=live_id and l.creator_id=(select auth.uid())));
create policy "creator removes live moderators" on public.live_moderators for delete to authenticated using(exists(select 1 from public.live_streams l where l.id=live_id and l.creator_id=(select auth.uid())));
create policy "creator reads own analytics" on public.creator_daily_analytics for select to authenticated using(creator_id=(select auth.uid()));
create policy "creator reads own monetization settings" on public.creator_monetization_settings for select to authenticated using(creator_id=(select auth.uid()));
create policy "creator creates own monetization settings" on public.creator_monetization_settings for insert to authenticated with check(creator_id=(select auth.uid()));
create policy "creator updates own monetization settings" on public.creator_monetization_settings for update to authenticated using(creator_id=(select auth.uid())) with check(creator_id=(select auth.uid()));

create table if not exists public.brand_campaigns (
 id uuid primary key default gen_random_uuid(),
 brand_id uuid not null references public.profiles(id) on delete cascade,
 brand_name text not null check (char_length(brand_name) between 2 and 100),
 title text not null check (char_length(title) between 5 and 140),
 brief text not null check (char_length(brief) between 20 and 5000),
 category text not null default 'Général',
 countries text[] not null default '{}',
 creator_categories text[] not null default '{}',
 min_followers integer not null default 0 check (min_followers >= 0),
 budget_xof bigint not null check (budget_xof >= 0),
 deliverables text not null default 'Vidéo courte',
 status text not null default 'open' check (status in ('draft','open','paused','completed','cancelled')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.brand_campaign_applications (
 id uuid primary key default gen_random_uuid(),
 campaign_id uuid not null references public.brand_campaigns(id) on delete cascade,
 creator_id uuid not null references public.profiles(id) on delete cascade,
 proposal text not null check (char_length(proposal) between 10 and 2000),
 quoted_amount_xof bigint not null default 0 check (quoted_amount_xof >= 0),
 status text not null default 'pending' check (status in ('pending','accepted','rejected','completed','withdrawn')),
 created_at timestamptz not null default now(),
 unique(campaign_id,creator_id)
);
create table if not exists public.music_campaigns (
 id uuid primary key default gen_random_uuid(),
 artist_id uuid not null references public.profiles(id) on delete cascade,
 artist_name text not null check (char_length(artist_name) between 2 and 100),
 track_title text not null check (char_length(track_title) between 2 and 160),
 track_url text not null,
 description text not null default '',
 countries text[] not null default '{}',
 artist_budget_xof bigint not null check (artist_budget_xof >= 0),
 platform_contribution_xof bigint not null default 0 check (platform_contribution_xof >= 0),
 reward_per_creator_xof bigint not null check (reward_per_creator_xof > 0),
 max_rewards integer not null default 10 check (max_rewards between 1 and 10000),
 target_views integer not null default 10000 check (target_views >= 10000),
 window_hours integer not null default 24 check (window_hours = 24),
 status text not null default 'open' check (status in ('draft','open','paused','completed','cancelled')),
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
create table if not exists public.music_campaign_entries (
 id uuid primary key default gen_random_uuid(),
 campaign_id uuid not null references public.music_campaigns(id) on delete cascade,
 creator_id uuid not null references public.profiles(id) on delete cascade,
 video_id uuid not null references public.videos(id) on delete cascade,
 submitted_at timestamptz not null default now(),
 views_at_submission bigint not null default 0 check (views_at_submission >= 0),
 qualifying_views bigint not null default 0 check (qualifying_views >= 0),
 verified_at timestamptz,
 reward_xof bigint not null default 0 check (reward_xof >= 0),
 status text not null default 'submitted' check (status in ('submitted','under_review','qualified','rejected','paid')),
 review_note text,
 created_at timestamptz not null default now(),
 unique(campaign_id,creator_id),
 unique(campaign_id,video_id)
);
alter table public.brand_campaigns enable row level security;
alter table public.brand_campaign_applications enable row level security;
alter table public.music_campaigns enable row level security;
alter table public.music_campaign_entries enable row level security;
create policy "brand campaigns visible to public and owner" on public.brand_campaigns for select to anon, authenticated using (status='open' or brand_id=(select auth.uid()));
create policy "brands create own campaigns" on public.brand_campaigns for insert to authenticated with check (brand_id=(select auth.uid()));
create policy "brands update own campaigns" on public.brand_campaigns for update to authenticated using (brand_id=(select auth.uid())) with check (brand_id=(select auth.uid()));
create policy "campaign applications visible to participants" on public.brand_campaign_applications for select to authenticated using (creator_id=(select auth.uid()) or exists(select 1 from public.brand_campaigns c where c.id=campaign_id and c.brand_id=(select auth.uid())));
create policy "creators apply to open campaigns" on public.brand_campaign_applications for insert to authenticated with check (creator_id=(select auth.uid()) and exists(select 1 from public.brand_campaigns c where c.id=campaign_id and c.status='open'));
create policy "music campaigns visible to public and artist" on public.music_campaigns for select to anon, authenticated using (status='open' or artist_id=(select auth.uid()));
create policy "artists create own music campaigns" on public.music_campaigns for insert to authenticated with check (artist_id=(select auth.uid()));
create policy "artists update own music campaigns" on public.music_campaigns for update to authenticated using (artist_id=(select auth.uid())) with check (artist_id=(select auth.uid()));
create policy "music entries visible to participants" on public.music_campaign_entries for select to authenticated using (creator_id=(select auth.uid()) or exists(select 1 from public.music_campaigns c where c.id=campaign_id and c.artist_id=(select auth.uid())));
create policy "creators submit own videos to open music campaigns" on public.music_campaign_entries for insert to authenticated with check (creator_id=(select auth.uid()) and exists(select 1 from public.music_campaigns c where c.id=campaign_id and c.status='open') and exists(select 1 from public.videos v where v.id=video_id and v.user_id=(select auth.uid()) and v.status='published'));
grant select on public.brand_campaigns, public.music_campaigns to anon, authenticated;
grant insert, update on public.brand_campaigns to authenticated;
grant insert, update on public.music_campaigns to authenticated;
grant select, insert on public.brand_campaign_applications, public.music_campaign_entries to authenticated;
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('music-tracks','music-tracks',true,52428800,array['audio/mpeg','audio/mp3','audio/wav','audio/aac','audio/ogg','audio/mp4'])
on conflict (id) do nothing;
create policy "artists upload own music tracks" on storage.objects for insert to authenticated with check (bucket_id='music-tracks' and (storage.foldername(name))[1]=(select auth.uid())::text);
create policy "music tracks are publicly readable" on storage.objects for select to anon, authenticated using (bucket_id='music-tracks');

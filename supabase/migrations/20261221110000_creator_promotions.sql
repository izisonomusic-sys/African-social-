create table if not exists public.creator_promotions (
 id uuid primary key default gen_random_uuid(),
 creator_id uuid not null references public.profiles(id) on delete cascade,
 video_id uuid references public.videos(id) on delete set null,
 objective text not null default 'views' check(objective in ('views','followers','profile_visits')),
 budget_xof bigint not null check(budget_xof >= 500),
 duration_days integer not null check(duration_days between 1 and 30),
 status text not null default 'draft' check(status in ('draft','pending_payment','active','paused','completed','rejected')),
 created_at timestamptz not null default now()
);
alter table public.creator_promotions enable row level security;
grant select,insert,update,delete on public.creator_promotions to authenticated;
create policy "creator reads own promotions" on public.creator_promotions for select to authenticated using(creator_id=(select auth.uid()));
create policy "creator creates own promotions" on public.creator_promotions for insert to authenticated with check(creator_id=(select auth.uid()) and status='draft');
create policy "creator updates own draft promotions" on public.creator_promotions for update to authenticated using(creator_id=(select auth.uid()) and status in ('draft','paused')) with check(creator_id=(select auth.uid()));
create index if not exists creator_promotions_creator_idx on public.creator_promotions(creator_id,created_at desc);

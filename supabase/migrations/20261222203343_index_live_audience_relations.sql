create index if not exists live_viewers_user_idx on public.live_viewers(user_id);
create index if not exists live_reactions_user_idx on public.live_reactions(user_id);
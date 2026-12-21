create index if not exists creator_promotions_video_idx on public.creator_promotions(video_id);
create index if not exists live_chat_messages_user_idx on public.live_chat_messages(user_id);
create index if not exists live_moderators_added_by_idx on public.live_moderators(added_by);
create index if not exists live_moderators_user_idx on public.live_moderators(user_id);
create index if not exists live_streams_creator_idx on public.live_streams(creator_id,created_at desc);
create index if not exists products_store_idx on public.products(store_id);
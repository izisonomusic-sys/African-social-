-- Platform co-funding is managed by trusted server/admin tooling only.
revoke insert, update on public.music_campaigns from authenticated;
grant insert (artist_id,artist_name,track_title,track_url,description,countries,artist_budget_xof,reward_per_creator_xof,max_rewards,target_views,window_hours,status) on public.music_campaigns to authenticated;
grant update (artist_name,track_title,track_url,description,countries,artist_budget_xof,reward_per_creator_xof,max_rewards,target_views,window_hours,status) on public.music_campaigns to authenticated;

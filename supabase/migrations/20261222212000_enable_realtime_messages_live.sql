-- Enable Supabase Realtime for the social conversation and live-room surfaces.
-- This does not expose private messages: existing RLS policies remain authoritative.
do $$
declare t text;
begin
  foreach t in array array['messages','live_chat_messages','live_streams','stories'] loop
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = t
    ) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

alter table public.messages replica identity full;
alter table public.live_chat_messages replica identity full;
alter table public.live_streams replica identity full;

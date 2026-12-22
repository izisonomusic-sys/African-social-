create table if not exists public.conversation_groups (
 id uuid primary key default gen_random_uuid(),
 title text not null check (char_length(title) between 2 and 80),
 created_by uuid not null references public.profiles(id) on delete cascade,
 created_at timestamptz not null default now()
);
create table if not exists public.conversation_group_members (
 group_id uuid not null references public.conversation_groups(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 added_by uuid not null references public.profiles(id) on delete cascade,
 created_at timestamptz not null default now(),
 primary key (group_id,user_id)
);
create table if not exists public.group_messages (
 id uuid primary key default gen_random_uuid(),
 group_id uuid not null references public.conversation_groups(id) on delete cascade,
 sender_id uuid not null references public.profiles(id) on delete cascade,
 body text not null check (char_length(body) between 1 and 2000),
 created_at timestamptz not null default now()
);
create index if not exists conversation_group_members_user_idx on public.conversation_group_members(user_id,group_id);
create index if not exists group_messages_group_created_idx on public.group_messages(group_id,created_at desc);
alter table public.conversation_groups enable row level security;
alter table public.conversation_group_members enable row level security;
alter table public.group_messages enable row level security;
grant select,insert,update,delete on public.conversation_groups to authenticated;
grant select,insert,delete on public.conversation_group_members to authenticated;
grant select,insert on public.group_messages to authenticated;
create policy "members read their groups" on public.conversation_groups for select to authenticated using (created_by=(select auth.uid()) or exists (select 1 from public.conversation_group_members m where m.group_id=id and m.user_id=(select auth.uid())));
create policy "users create groups" on public.conversation_groups for insert to authenticated with check (created_by=(select auth.uid()));
create policy "creators update groups" on public.conversation_groups for update to authenticated using (created_by=(select auth.uid())) with check (created_by=(select auth.uid()));
create policy "creators delete groups" on public.conversation_groups for delete to authenticated using (created_by=(select auth.uid()));
create policy "members read group membership" on public.conversation_group_members for select to authenticated using (user_id=(select auth.uid()) or added_by=(select auth.uid()));
create policy "group creators add members" on public.conversation_group_members for insert to authenticated with check (added_by=(select auth.uid()) and exists (select 1 from public.conversation_groups g where g.id=group_id and g.created_by=(select auth.uid())));
create policy "members leave or creator removes members" on public.conversation_group_members for delete to authenticated using (user_id=(select auth.uid()) or exists (select 1 from public.conversation_groups g where g.id=group_id and g.created_by=(select auth.uid())));
create policy "group members read messages" on public.group_messages for select to authenticated using (exists (select 1 from public.conversation_group_members m where m.group_id=group_id and m.user_id=(select auth.uid())));
create policy "group members send messages" on public.group_messages for insert to authenticated with check (sender_id=(select auth.uid()) and exists (select 1 from public.conversation_group_members m where m.group_id=group_id and m.user_id=(select auth.uid())));
do $$ begin if not exists(select 1 from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='group_messages') then alter publication supabase_realtime add table public.group_messages; end if; end $$;
alter table public.group_messages replica identity full;
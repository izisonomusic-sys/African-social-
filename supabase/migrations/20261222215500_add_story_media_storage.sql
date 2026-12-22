insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('stories','stories',true,104857600,array['image/jpeg','image/png','image/webp','video/mp4','video/webm','video/quicktime'])
on conflict (id) do update set public=true,file_size_limit=excluded.file_size_limit,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists "owners upload own media" on storage.objects;
create policy "owners upload own media" on storage.objects for insert to authenticated with check (bucket_id=any(array['avatars','videos','products','stories']) and (storage.foldername(name))[1]=(select auth.uid())::text);
drop policy if exists "owners delete own media" on storage.objects;
create policy "owners delete own media" on storage.objects for delete to authenticated using (bucket_id=any(array['avatars','videos','products','stories']) and owner_id=((select auth.uid())::text));
drop policy if exists "owners update own media" on storage.objects;
create policy "owners update own media" on storage.objects for update to authenticated using (bucket_id=any(array['avatars','videos','products','stories']) and owner_id=((select auth.uid())::text)) with check (bucket_id=any(array['avatars','videos','products','stories']) and owner_id=((select auth.uid())::text));
drop policy if exists "public media read" on storage.objects;
create policy "public media read" on storage.objects for select to anon,authenticated using (bucket_id=any(array['avatars','videos','products','stories']));
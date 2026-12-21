alter table public.profiles add column if not exists birth_date date;
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path=''
as $$
begin
 insert into public.profiles(id,full_name,username,birth_date)
 values(new.id,coalesce(new.raw_user_meta_data->>'full_name',''),nullif(new.raw_user_meta_data->>'username',''),nullif(new.raw_user_meta_data->>'birth_date','')::date)
 on conflict(id) do update set
 full_name=excluded.full_name,
 username=coalesce(public.profiles.username,excluded.username),
 birth_date=coalesce(public.profiles.birth_date,excluded.birth_date);
 return new;
end;
$$;

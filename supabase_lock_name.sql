-- Run once in Supabase > SQL Editor.
-- The name given with "Request access" cannot be changed by the user afterwards.
-- To correct a spelling yourself, update auth.users here in the SQL Editor.
create or replace function public.keep_user_name() returns trigger
language plpgsql set search_path = ''
as $$ begin
  if current_user <> 'postgres' and coalesce(btrim(old.raw_user_meta_data->>'name'), '') <> '' then
    new.raw_user_meta_data := coalesce(new.raw_user_meta_data, '{}'::jsonb)
      || jsonb_build_object('name', old.raw_user_meta_data->>'name');
  end if;
  return new;
end $$;

drop trigger if exists keep_user_name on auth.users;
create trigger keep_user_name before update of raw_user_meta_data on auth.users
  for each row execute function public.keep_user_name();

-- should show 1 row
select tgname from pg_trigger where tgname = 'keep_user_name';

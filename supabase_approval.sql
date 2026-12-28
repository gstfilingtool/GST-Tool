-- Run once in Supabase > SQL Editor. Replace YOUR-EMAIL-HERE with the email you sign in with.
alter table public.app_users add column if not exists is_admin boolean not null default false;
update public.app_users set is_admin = true
  where user_id in (select id from auth.users where lower(email) = lower('YOUR-EMAIL-HERE'));

create table if not exists public.app_rejected (
  user_id uuid primary key references auth.users(id) on delete cascade
);
alter table public.app_rejected enable row level security;

create or replace function public.is_app_admin() returns boolean
language sql stable security definer set search_path = ''
as $$ select exists(select 1 from public.app_users where user_id = (select auth.uid()) and is_admin) $$;

create or replace function public.access_requests()
returns table (user_id uuid, email text, name text, status text, is_admin boolean)
language plpgsql stable security definer set search_path = ''
as $$ begin
  if not public.is_app_admin() then raise exception 'Admin only'; end if;
  return query
    select u.id, u.email::text, (u.raw_user_meta_data->>'name')::text,
      case when a.user_id is not null then 'approved'
           when r.user_id is not null then 'rejected' else 'pending' end,
      coalesce(a.is_admin, false)
    from auth.users u
    left join public.app_users a on a.user_id = u.id
    left join public.app_rejected r on r.user_id = u.id
    order by u.created_at;
end $$;

create or replace function public.set_access(target uuid, allow boolean) returns void
language plpgsql security definer set search_path = ''
as $$ begin
  if not public.is_app_admin() then raise exception 'Admin only'; end if;
  if allow then
    insert into public.app_users (user_id) values (target) on conflict do nothing;
    delete from public.app_rejected where user_id = target;
  else
    if exists (select 1 from public.app_users a where a.user_id = target and a.is_admin) then
      raise exception 'An admin cannot be removed here';
    end if;
    delete from public.app_users where user_id = target;
    insert into public.app_rejected (user_id) values (target) on conflict do nothing;
  end if;
end $$;

revoke execute on function public.is_app_admin(), public.access_requests(), public.set_access(uuid, boolean) from public, anon;
grant execute on function public.is_app_admin(), public.access_requests(), public.set_access(uuid, boolean) to authenticated;

select count(*) as admins from public.app_users where is_admin;

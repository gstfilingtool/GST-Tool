-- Run once in Supabase > SQL Editor (after supabase_approval.sql).
-- Main admin (is_admin): you. Approver (is_approver): may only approve or reject new requests.
-- Only the main admin can appoint or remove approvers, or remove an approved user.
alter table public.app_users add column if not exists is_approver boolean not null default false;
-- nobody may edit the user list directly; it changes only through the functions below
revoke insert, update, delete on public.app_users from anon, authenticated;

create or replace function public.is_app_approver() returns boolean
language sql stable security definer set search_path = ''
as $$ select exists(select 1 from public.app_users where user_id = (select auth.uid()) and (is_admin or is_approver)) $$;

drop function if exists public.access_requests();
create function public.access_requests()
returns table (user_id uuid, email text, name text, status text, is_admin boolean, is_approver boolean)
language plpgsql stable security definer set search_path = ''
as $$ begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  return query
    select u.id, u.email::text, (u.raw_user_meta_data->>'name')::text,
      case when a.user_id is not null then 'approved'
           when r.user_id is not null then 'rejected' else 'pending' end,
      coalesce(a.is_admin, false), coalesce(a.is_approver, false)
    from auth.users u
    left join public.app_users a on a.user_id = u.id
    left join public.app_rejected r on r.user_id = u.id
    order by u.created_at;
end $$;

create or replace function public.set_access(target uuid, allow boolean) returns void
language plpgsql security definer set search_path = ''
as $$ begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  if not public.is_app_admin() and (
       exists (select 1 from public.app_users a where a.user_id = target)
    or exists (select 1 from public.app_rejected r where r.user_id = target)) then
    raise exception 'Only the main admin can change this user';
  end if;
  if allow then
    insert into public.app_users (user_id) values (target) on conflict do nothing;
    delete from public.app_rejected where user_id = target;
  else
    if exists (select 1 from public.app_users a where a.user_id = target and a.is_admin) then
      raise exception 'The main admin cannot be removed';
    end if;
    delete from public.app_users where user_id = target;
    insert into public.app_rejected (user_id) values (target) on conflict do nothing;
  end if;
end $$;

create or replace function public.set_approver(target uuid, allow boolean) returns void
language plpgsql security definer set search_path = ''
as $$ begin
  if not public.is_app_admin() then raise exception 'Only the main admin can do this'; end if;
  update public.app_users set is_approver = allow where user_id = target and not is_admin;
  if not found then raise exception 'Approve this user first'; end if;
end $$;

revoke execute on function public.is_app_approver(), public.access_requests(), public.set_access(uuid, boolean), public.set_approver(uuid, boolean) from public, anon;
grant execute on function public.is_app_approver(), public.access_requests(), public.set_access(uuid, boolean), public.set_approver(uuid, boolean) to authenticated;

-- should show 1: you
select count(*) as main_admins from public.app_users where is_admin;

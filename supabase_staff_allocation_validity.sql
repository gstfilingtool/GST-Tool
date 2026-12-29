-- Staff-wide allocation validity.
-- Run once in Supabase SQL Editor after supabase_staff_allocation.sql
-- and supabase_staff_bulk_allocation.sql.
-- A NULL valid_until means the staff member has no expiry.

create table if not exists public.staff_allocation_terms (
  staff_user_id uuid primary key references auth.users(id) on delete cascade,
  valid_until date,
  updated_by uuid references auth.users(id),
  updated_at timestamptz not null default now()
);

alter table public.staff_allocation_terms enable row level security;
revoke all on public.staff_allocation_terms from public, anon, authenticated;

create or replace function public.staff_allocation_user_active(target_user uuid)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(
    (select t.valid_until is null or t.valid_until >= current_date
     from public.staff_allocation_terms t
     where t.staff_user_id = target_user),
    true
  )
$$;

create or replace function public.staff_set_user_validity(
  target_user uuid,
  target_valid_until date
)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  if target_user is null or not exists (
    select 1 from public.app_users a where a.user_id = target_user
  ) then raise exception 'Select an approved staff account'; end if;

  if target_valid_until is null then
    delete from public.staff_allocation_terms where staff_user_id = target_user;
  else
    insert into public.staff_allocation_terms
      (staff_user_id, valid_until, updated_by, updated_at)
    values (target_user, target_valid_until, (select auth.uid()), now())
    on conflict (staff_user_id) do update
      set valid_until = excluded.valid_until,
          updated_by = excluded.updated_by,
          updated_at = now();
  end if;
end
$$;

create or replace function public.staff_list_user_validity()
returns table (user_id uuid, valid_until date, updated_at timestamptz)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  return query
    select a.user_id, t.valid_until, t.updated_at
    from public.app_users a
    left join public.staff_allocation_terms t on t.staff_user_id = a.user_id
    order by a.user_id;
end
$$;

create or replace function public.staff_list_allocations()
returns table (
  allocation_id uuid, client_id text, client_name text, gstin text,
  financial_year text, return_month text, return_type text,
  assigned_user_id uuid, staff_email text, staff_name text, task_status text,
  assigned_at timestamptz, updated_at timestamptz
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not public.is_app_user() then raise exception 'Approved users only'; end if;
  return query
    select a.id, a.client_id,
      coalesce(c.value::jsonb->>'name','(client unavailable)'),
      c.value::jsonb->>'gstin',
      a.financial_year, a.return_month, a.return_type,
      a.assigned_user_id, u.email::text,
      coalesce(u.raw_user_meta_data->>'name',u.email)::text,
      a.task_status, a.assigned_at, a.updated_at
    from public.staff_allocations a
    join auth.users u on u.id = a.assigned_user_id
    left join public.records c on c.store='clients' and c.key=a.client_id
    where public.is_app_approver()
       or (a.assigned_user_id=(select auth.uid())
           and public.staff_allocation_user_active((select auth.uid())))
    order by a.financial_year desc, a.return_month,
      coalesce(c.value::jsonb->>'name',''), a.return_type;
end
$$;

create or replace function public.staff_can_access_client(target_client text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.is_app_user() and (
    public.is_app_approver()
    or (not public.staff_access_enforced())
    or (
      public.staff_allocation_user_active((select auth.uid()))
      and exists (
        select 1 from public.staff_allocations a
        where a.client_id = target_client
          and a.assigned_user_id = (select auth.uid())
      )
    )
  )
$$;

create or replace function public.staff_can_access_month(target_key text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.is_app_user() and (
    public.is_app_approver()
    or (not public.staff_access_enforced())
    or (
      public.staff_allocation_user_active((select auth.uid()))
      and exists (
        select 1 from public.staff_allocations a
        where a.client_id = split_part(target_key, '|', 1)
          and a.financial_year = split_part(target_key, '|', 2)
          and lower(a.return_month) = lower(split_part(target_key, '|', 3))
          and a.assigned_user_id = (select auth.uid())
      )
    )
  )
$$;

create or replace function public.staff_can_access_meta(target_key text)
returns boolean
language plpgsql stable security definer set search_path = ''
as $$
declare p text[] := string_to_array(target_key, '|');
begin
  if not public.is_app_user() then return false; end if;
  if public.is_app_approver() then return true; end if;
  if not public.staff_access_enforced() then return true; end if;
  if p[1] in ('settings','cmap') then return true; end if;
  if not public.staff_allocation_user_active((select auth.uid())) then return false; end if;
  if p[1] = 'f3b' and array_length(p,1) >= 4 then
    return public.staff_can_access_month(p[2] || '|' || p[3] || '|' || p[4]);
  end if;
  if p[1] in ('gz','g9') and array_length(p,1) >= 3 then
    return exists (
      select 1 from public.staff_allocations a
      where a.client_id = p[2] and a.financial_year = p[3]
        and a.assigned_user_id = (select auth.uid())
    );
  end if;
  if p[1] in ('uid','adj','rrl','crs','ctlIgnored') and array_length(p,1) >= 2 then
    return public.staff_can_access_client(p[2]);
  end if;
  return false;
end
$$;

revoke execute on function public.staff_allocation_user_active(uuid) from public, anon;
grant execute on function public.staff_allocation_user_active(uuid) to authenticated;
revoke execute on function public.staff_set_user_validity(uuid,date) from public, anon;
grant execute on function public.staff_set_user_validity(uuid,date) to authenticated;
revoke execute on function public.staff_list_user_validity() from public, anon;
grant execute on function public.staff_list_user_validity() to authenticated;

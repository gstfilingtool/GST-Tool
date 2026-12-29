-- Client-level primary responsibility and temporary month-specific substitutes.
-- Run after supabase_staff_allocation.sql and supabase_staff_bulk_allocation.sql.
-- This replaces the obsolete staff-wide validity setting from PR #11.

drop function if exists public.staff_set_user_validity(uuid,date);
drop function if exists public.staff_list_user_validity();
drop function if exists public.staff_allocation_user_active(uuid);
drop table if exists public.staff_allocation_terms cascade;

create table if not exists public.staff_client_responsibilities (
  client_id text primary key,
  primary_user_id uuid not null references auth.users(id) on delete cascade,
  responsible_until date,
  assigned_by uuid not null references auth.users(id),
  assigned_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.staff_monthly_substitutes (
  id uuid primary key default gen_random_uuid(),
  client_id text not null,
  financial_year text not null,
  return_month text not null,
  return_type text not null check (return_type in ('gstr1','gstr3b')),
  substitute_user_id uuid not null references auth.users(id) on delete cascade,
  assigned_by uuid not null references auth.users(id),
  assigned_at timestamptz not null default now(),
  unique(client_id, financial_year, return_month, return_type)
);
create index if not exists staff_monthly_substitutes_user_period_idx
  on public.staff_monthly_substitutes(substitute_user_id, financial_year, return_month);
alter table public.staff_client_responsibilities enable row level security;
alter table public.staff_monthly_substitutes enable row level security;
revoke all on public.staff_client_responsibilities, public.staff_monthly_substitutes from public, anon, authenticated;

create or replace function public.staff_set_client_responsibility(
  target_client text, target_user uuid, target_responsible_until date
) returns void language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  if not exists(select 1 from public.records where store='clients' and key=target_client) then raise exception 'Client not found'; end if;
  if target_user is null or not exists(select 1 from public.app_users where user_id=target_user) then raise exception 'Select an approved staff account'; end if;
  insert into public.staff_client_responsibilities(client_id,primary_user_id,responsible_until,assigned_by,assigned_at,updated_at)
  values(target_client,target_user,target_responsible_until,(select auth.uid()),now(),now())
  on conflict(client_id) do update set primary_user_id=excluded.primary_user_id,
    responsible_until=excluded.responsible_until,assigned_by=excluded.assigned_by,
    assigned_at=now(),updated_at=now();
  -- Keep existing task rows but make the new client owner their default assignee.
  update public.staff_allocations set assigned_user_id=target_user,assigned_by=(select auth.uid()),
    task_status=case when task_status='Filed' then task_status else 'Assigned' end,updated_at=now()
  where client_id=target_client;
end $$;

create or replace function public.staff_set_monthly_substitute(
  target_client text, target_fy text, target_month text, target_return text, target_user uuid
) returns void language plpgsql security definer set search_path = ''
as $$
declare rt text;
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  if target_return not in ('gstr1','gstr3b','both') then raise exception 'Invalid return type'; end if;
  if not exists(select 1 from public.staff_client_responsibilities where client_id=target_client) then raise exception 'Assign a primary staff member to this client first'; end if;
  if target_user is null or not exists(select 1 from public.app_users where user_id=target_user) then raise exception 'Select an approved substitute'; end if;
  foreach rt in array (case when target_return='both' then array['gstr1','gstr3b'] else array[target_return] end) loop
    insert into public.staff_monthly_substitutes(client_id,financial_year,return_month,return_type,substitute_user_id,assigned_by)
    values(target_client,target_fy,target_month,rt,target_user,(select auth.uid()))
    on conflict(client_id,financial_year,return_month,return_type) do update
      set substitute_user_id=excluded.substitute_user_id,assigned_by=excluded.assigned_by,assigned_at=now();
    -- Ensure a task exists for the selected return, then assign it to the substitute.
    insert into public.staff_allocations
      (client_id,financial_year,return_month,return_type,assigned_user_id,assigned_by,task_status,assigned_at,updated_at)
    values(target_client,target_fy,target_month,rt,target_user,(select auth.uid()),'Assigned',now(),now())
    on conflict(client_id,financial_year,return_month,return_type) do update
      set assigned_user_id=excluded.assigned_user_id,assigned_by=excluded.assigned_by,updated_at=now();
  end loop;
end $$;

create or replace function public.staff_list_client_responsibilities()
returns table(client_id text, primary_user_id uuid, responsible_until date)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  return query select r.client_id,r.primary_user_id,r.responsible_until
    from public.staff_client_responsibilities r order by r.client_id;
end $$;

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
    select a.id,a.client_id,coalesce(c.value::jsonb->>'name','(client unavailable)'),
      c.value::jsonb->>'gstin',a.financial_year,a.return_month,a.return_type,
      coalesce(s.substitute_user_id,r.primary_user_id,a.assigned_user_id),
      u.email::text,coalesce(u.raw_user_meta_data->>'name',u.email)::text,
      a.task_status,a.assigned_at,a.updated_at
    from public.staff_allocations a
    left join public.staff_client_responsibilities r on r.client_id=a.client_id
    left join public.staff_monthly_substitutes s on s.client_id=a.client_id
      and s.financial_year=a.financial_year and lower(s.return_month)=lower(a.return_month)
      and s.return_type=a.return_type
    join auth.users u on u.id=coalesce(s.substitute_user_id,r.primary_user_id,a.assigned_user_id)
    left join public.records c on c.store='clients' and c.key=a.client_id
    where public.is_app_approver()
      or (coalesce(s.substitute_user_id,r.primary_user_id,a.assigned_user_id)=(select auth.uid())
        and (r.client_id is null or r.responsible_until is null or r.responsible_until>=current_date
          or s.substitute_user_id=(select auth.uid())))
    order by a.financial_year desc,a.return_month,coalesce(c.value::jsonb->>'name',''),a.return_type;
end $$;

create or replace function public.staff_can_access_client(target_client text)
returns boolean language sql stable security definer set search_path = ''
as $$
 select public.is_app_user() and (
   public.is_app_approver() or not public.staff_access_enforced() or
   exists(select 1 from public.staff_client_responsibilities r where r.client_id=target_client
     and r.primary_user_id=(select auth.uid())
     and (r.responsible_until is null or r.responsible_until>=current_date))
   or exists(select 1 from public.staff_monthly_substitutes s where s.client_id=target_client
     and s.substitute_user_id=(select auth.uid()))
   or exists(select 1 from public.staff_allocations a where a.client_id=target_client
     and a.assigned_user_id=(select auth.uid()))
 ) $$;

create or replace function public.staff_can_access_month(target_key text)
returns boolean language sql stable security definer set search_path = ''
as $$
 select public.is_app_user() and (
  public.is_app_approver() or not public.staff_access_enforced() or
  exists(select 1 from public.staff_monthly_substitutes s
    where s.client_id=split_part(target_key,'|',1)
      and s.financial_year=split_part(target_key,'|',2)
      and lower(s.return_month)=lower(split_part(target_key,'|',3))
      and s.substitute_user_id=(select auth.uid()))
  or exists(select 1 from public.staff_client_responsibilities r
    where r.client_id=split_part(target_key,'|',1)
      and r.primary_user_id=(select auth.uid())
      and (r.responsible_until is null or r.responsible_until>=current_date))
  or exists(select 1 from public.staff_allocations a
    where a.client_id=split_part(target_key,'|',1)
      and a.financial_year=split_part(target_key,'|',2)
      and lower(a.return_month)=lower(split_part(target_key,'|',3))
      and a.assigned_user_id=(select auth.uid()))
 ) $$;

create or replace function public.staff_update_task_status(target_allocation uuid,target_status text)
returns void language plpgsql security definer set search_path = ''
as $$
declare task public.staff_allocations%rowtype; has_filed_pdf boolean; effective_user uuid;
begin
 if not public.is_app_user() then raise exception 'Approved users only'; end if;
 if target_status not in ('Assigned','In Progress','Awaiting Review','Filed') then raise exception 'Invalid task status'; end if;
 select a.* into task from public.staff_allocations a where a.id=target_allocation for update;
 if not found then raise exception 'Allocation not found'; end if;
 select coalesce(s.substitute_user_id,r.primary_user_id,task.assigned_user_id) into effective_user
 from (select 1) x
 left join public.staff_client_responsibilities r on r.client_id=task.client_id
 left join public.staff_monthly_substitutes s on s.client_id=task.client_id
  and s.financial_year=task.financial_year and lower(s.return_month)=lower(task.return_month)
  and s.return_type=task.return_type;
 if not public.is_app_approver() and effective_user<>(select auth.uid()) then raise exception 'This task is not assigned to you'; end if;
 if target_status='Filed' then
  select exists(select 1 from public.records m where m.store='months'
   and m.key=task.client_id||'|'||task.financial_year||'|'||task.return_month
   and m.value::jsonb->'filedDocs' ? task.return_type) into has_filed_pdf;
  if not has_filed_pdf then raise exception 'Upload the filed PDF before marking this task Filed'; end if;
 end if;
 update public.staff_allocations set task_status=target_status,updated_at=now() where id=target_allocation;
end $$;

create or replace function public.staff_can_access_meta(target_key text)
returns boolean language plpgsql stable security definer set search_path = ''
as $$
declare p text[]:=string_to_array(target_key,'|');
begin
 if not public.is_app_user() then return false; end if;
 if public.is_app_approver() then return true; end if;
 if not public.staff_access_enforced() then return true; end if;
 if p[1] in ('settings','cmap') then return true; end if;
 if p[1]='f3b' and array_length(p,1)>=4 then return public.staff_can_access_month(p[2]||'|'||p[3]||'|'||p[4]); end if;
 if p[1] in ('gz','g9') and array_length(p,1)>=3 then return public.staff_can_access_month(p[2]||'|'||p[3]||'|'||''); end if;
 if p[1] in ('uid','adj','rrl','crs','ctlIgnored') and array_length(p,1)>=2 then return public.staff_can_access_client(p[2]); end if;
 return false;
end $$;

revoke execute on function public.staff_set_client_responsibility(text,uuid,date),
 public.staff_set_monthly_substitute(text,text,text,text,uuid),
 public.staff_list_client_responsibilities() from public,anon;
grant execute on function public.staff_set_client_responsibility(text,uuid,date),
 public.staff_set_monthly_substitute(text,text,text,text,uuid),
 public.staff_list_client_responsibilities() to authenticated;

-- Ensure future task rows inherit the client owner or the applicable month substitute.
create or replace function public.staff_apply_effective_task_assignee()
returns trigger language plpgsql security definer set search_path = ''
as $$
declare effective_user uuid;
begin
 select coalesce(s.substitute_user_id,r.primary_user_id) into effective_user
 from (select 1) seed
 left join public.staff_client_responsibilities r on r.client_id=new.client_id
 left join public.staff_monthly_substitutes s on s.client_id=new.client_id
   and s.financial_year=new.financial_year
   and lower(s.return_month)=lower(new.return_month)
   and s.return_type=new.return_type;
 if effective_user is not null then new.assigned_user_id:=effective_user; end if;
 return new;
end $$;
drop trigger if exists staff_apply_effective_task_assignee on public.staff_allocations;
create trigger staff_apply_effective_task_assignee
 before insert or update of client_id,financial_year,return_month,return_type,assigned_user_id
 on public.staff_allocations
 for each row execute function public.staff_apply_effective_task_assignee();

-- Reassignment of the primary owner must not overwrite any month-specific substitute.
update public.staff_allocations a set assigned_user_id=coalesce(
 (select s.substitute_user_id from public.staff_monthly_substitutes s
  where s.client_id=a.client_id and s.financial_year=a.financial_year
    and lower(s.return_month)=lower(a.return_month) and s.return_type=a.return_type),
 (select r.primary_user_id from public.staff_client_responsibilities r where r.client_id=a.client_id),
 a.assigned_user_id)
where exists(select 1 from public.staff_client_responsibilities r where r.client_id=a.client_id);

create or replace function public.staff_can_access_meta(target_key text)
returns boolean language plpgsql stable security definer set search_path = ''
as $$
declare p text[]:=string_to_array(target_key,'|');
begin
 if not public.is_app_user() then return false; end if;
 if public.is_app_approver() then return true; end if;
 if not public.staff_access_enforced() then return true; end if;
 if p[1] in ('settings','cmap') then return true; end if;
 if p[1]='f3b' and array_length(p,1)>=4 then return public.staff_can_access_month(p[2]||'|'||p[3]||'|'||p[4]); end if;
 if p[1] in ('gz','g9','uid','adj','rrl','crs','ctlIgnored') and array_length(p,1)>=2 then return public.staff_can_access_client(p[2]); end if;
 return false;
end $$;

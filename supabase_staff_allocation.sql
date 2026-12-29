-- Staff-wise allocation and database-level client isolation.
-- Run in Supabase SQL Editor AFTER supabase_approvers.sql and supabase_client_deletion.sql.
-- Approved users see only clients allocated to them. Main Admins/Approvers see all.

create table if not exists public.staff_allocations (
  id uuid primary key default gen_random_uuid(),
  client_id text not null,
  financial_year text not null,
  return_month text not null,
  return_type text not null check (return_type in ('gstr1','gstr3b')),
  assigned_user_id uuid not null references auth.users(id) on delete cascade,
  task_status text not null default 'Assigned'
    check (task_status in ('Assigned','In Progress','Awaiting Review','Filed')),
  assigned_by uuid not null references auth.users(id),
  assigned_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (client_id, financial_year, return_month, return_type)
);

create table if not exists public.staff_allocation_config (
  singleton boolean primary key default true check (singleton),
  access_restricted boolean not null default false,
  updated_at timestamptz not null default now(),
  updated_by uuid references auth.users(id)
);
insert into public.staff_allocation_config (singleton, access_restricted)
values (true, false) on conflict (singleton) do nothing;
alter table public.staff_allocation_config enable row level security;
revoke all on public.staff_allocation_config from public, anon, authenticated;

create or replace function public.staff_access_enforced()
returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce((select c.access_restricted from public.staff_allocation_config c where c.singleton), false)
$$;

create or replace function public.staff_set_access_restricted(target_enabled boolean)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  update public.staff_allocation_config
    set access_restricted=target_enabled, updated_at=now(), updated_by=(select auth.uid())
    where singleton;
end
$$;

create index if not exists staff_allocations_assignee_idx
  on public.staff_allocations (assigned_user_id, financial_year, return_month);
create index if not exists staff_allocations_client_period_idx
  on public.staff_allocations (client_id, financial_year, return_month);

alter table public.staff_allocations enable row level security;
revoke all on public.staff_allocations from public, anon, authenticated;
drop policy if exists staff_allocations_read on public.staff_allocations;
create policy staff_allocations_read on public.staff_allocations
  for select to authenticated
  using (public.is_app_approver() or assigned_user_id = (select auth.uid()));

create or replace function public.staff_can_access_client(target_client text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.is_app_user() and (
    public.is_app_approver() or not public.staff_access_enforced() or exists (
      select 1 from public.staff_allocations a
      where a.client_id = target_client and a.assigned_user_id = (select auth.uid())
    )
  )
$$;

-- A staff member may request deletion only for a client assigned to them.
create or replace function public.request_client_deletion(target_client text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare request_id uuid;
begin
  if not public.is_app_user() then raise exception 'Approved users only'; end if;
  if nullif(btrim(target_client), '') is null then raise exception 'Client ID is required'; end if;
  if not public.staff_can_access_client(target_client) then
    raise exception 'You can request deletion only for a client allocated to you';
  end if;
  if not exists (select 1 from public.records c where c.store = 'clients' and c.key = target_client) then
    raise exception 'Client not found in the shared database';
  end if;
  if exists (select 1 from public.client_deletion_requests r where r.client_id = target_client and r.status = 'pending') then
    raise exception 'A deletion request is already pending for this client';
  end if;
  insert into public.client_deletion_requests (client_id, requested_by)
  values (target_client, (select auth.uid())) returning id into request_id;
  return request_id;
end
$$;

create or replace function public.staff_can_access_month(target_key text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.is_app_user() and (
    public.is_app_approver() or not public.staff_access_enforced() or exists (
      select 1 from public.staff_allocations a
      where a.client_id = split_part(target_key, '|', 1)
        and a.financial_year = split_part(target_key, '|', 2)
        and lower(a.return_month) = lower(split_part(target_key, '|', 3))
        and a.assigned_user_id = (select auth.uid())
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
  -- The global audit log and unknown metadata are admin-only.
  return false;
end
$$;

create or replace function public.staff_can_read_record(target_store text, target_key text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select case
    when not public.is_app_user() then false
    when public.is_app_approver() then true
    when not public.staff_access_enforced() then true
    when target_store = 'clients' then public.staff_can_access_client(target_key)
    when target_store = 'months' then public.staff_can_access_month(target_key)
    when target_store = 'meta' then public.staff_can_access_meta(target_key)
    else false
  end
$$;

create or replace function public.staff_can_write_record(target_store text, target_key text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select case
    when not public.is_app_user() then false
    when public.is_app_approver() then true
    when not public.staff_access_enforced() then true
    when target_store = 'months' then public.staff_can_access_month(target_key)
    when target_store = 'meta' then public.staff_can_access_meta(target_key)
    else false
  end
$$;

-- Restrictive policies narrow the existing shared-record permissions without
-- replacing the app's current approved-user and locked-month safeguards.
drop policy if exists staff_record_visibility on public.records;
create policy staff_record_visibility on public.records
  as restrictive for select to authenticated
  using (public.staff_can_read_record(store, key));

drop policy if exists staff_record_insert_scope on public.records;
create policy staff_record_insert_scope on public.records
  as restrictive for insert to authenticated
  with check (public.staff_can_write_record(store, key));

drop policy if exists staff_record_update_scope on public.records;
create policy staff_record_update_scope on public.records
  as restrictive for update to authenticated
  using (public.staff_can_write_record(store, key))
  with check (public.staff_can_write_record(store, key));

drop policy if exists staff_record_delete_scope on public.records;
create policy staff_record_delete_scope on public.records
  as restrictive for delete to authenticated
  using (public.staff_can_write_record(store, key));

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
    where public.is_app_approver() or a.assigned_user_id=(select auth.uid())
    order by a.financial_year desc, a.return_month, coalesce(c.value::jsonb->>'name',''), a.return_type;
end
$$;

create or replace function public.staff_list_users()
returns table (user_id uuid, email text, name text, is_admin boolean, is_approver boolean)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  return query
    select u.id, u.email::text,
      coalesce(u.raw_user_meta_data->>'name',u.email)::text,
      coalesce(a.is_admin,false), coalesce(a.is_approver,false)
    from public.app_users a
    join auth.users u on u.id=a.user_id
    order by lower(coalesce(u.raw_user_meta_data->>'name',u.email));
end
$$;

create or replace function public.staff_set_allocation(
  target_client text, target_fy text, target_month text,
  target_return text, target_user uuid
)
returns void
language plpgsql security definer set search_path = ''
as $$
declare return_types text[]; return_item text;
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  if target_return not in ('gstr1','gstr3b','both') then raise exception 'Invalid return type'; end if;
  if not exists (select 1 from public.records c where c.store='clients' and c.key=target_client) then
    raise exception 'Client not found'; end if;
  return_types := case when target_return='both' then array['gstr1','gstr3b'] else array[target_return] end;
  if target_user is null then
    delete from public.staff_allocations
    where client_id=target_client and financial_year=target_fy
      and lower(return_month)=lower(target_month) and return_type=any(return_types);
  else
    if not exists (select 1 from public.app_users a where a.user_id=target_user) then
      raise exception 'Select an approved staff account'; end if;
    foreach return_item in array return_types loop
      insert into public.staff_allocations
        (client_id,financial_year,return_month,return_type,assigned_user_id,assigned_by,task_status,assigned_at,updated_at)
      values (target_client,target_fy,target_month,return_item,target_user,(select auth.uid()),'Assigned',now(),now())
      on conflict (client_id,financial_year,return_month,return_type)
      do update set assigned_user_id=excluded.assigned_user_id,
        assigned_by=excluded.assigned_by, task_status='Assigned',
        assigned_at=now(), updated_at=now();
    end loop;
  end if;
end
$$;

create or replace function public.staff_update_task_status(target_allocation uuid, target_status text)
returns void
language plpgsql security definer set search_path = ''
as $$
declare task public.staff_allocations%rowtype; has_filed_pdf boolean;
begin
  if not public.is_app_user() then raise exception 'Approved users only'; end if;
  if target_status not in ('Assigned','In Progress','Awaiting Review','Filed') then
    raise exception 'Invalid task status'; end if;
  select * into task from public.staff_allocations
    where id=target_allocation
      and (public.is_app_approver() or assigned_user_id=(select auth.uid()))
    for update;
  if not found then raise exception 'Allocation not found or not assigned to you'; end if;
  if target_status='Filed' then
    select exists (
      select 1 from public.records m
      where m.store='months'
        and m.key=task.client_id||'|'||task.financial_year||'|'||task.return_month
        and m.value::jsonb->'filedDocs' ? task.return_type
    ) into has_filed_pdf;
    if not has_filed_pdf then raise exception 'Upload the filed PDF before marking this task Filed'; end if;
  end if;
  update public.staff_allocations set task_status=target_status, updated_at=now()
    where id=target_allocation;
end
$$;

revoke execute on function public.staff_can_access_client(text),
  public.staff_can_access_month(text), public.staff_can_access_meta(text),
  public.staff_can_read_record(text,text), public.staff_can_write_record(text,text),
  public.staff_list_allocations(), public.staff_list_users(),
  public.staff_set_allocation(text,text,text,text,uuid),
  public.staff_update_task_status(uuid,text), public.staff_access_enforced(),
  public.staff_set_access_restricted(boolean) from public, anon;
grant execute on function public.staff_can_access_client(text),
  public.staff_can_access_month(text), public.staff_can_access_meta(text),
  public.staff_can_read_record(text,text), public.staff_can_write_record(text,text),
  public.staff_list_allocations(), public.staff_list_users(),
  public.staff_set_allocation(text,text,text,text,uuid),
  public.staff_update_task_status(uuid,text), public.staff_access_enforced(),
  public.staff_set_access_restricted(boolean) to authenticated;

-- Remove obsolete allocations when an Admin approves deletion of a client.
create or replace function public.staff_cleanup_deleted_client_allocations()
returns trigger
language plpgsql security definer set search_path = ''
as $$
begin
  if old.store = 'clients' then
    delete from public.staff_allocations where client_id = old.key;
  end if;
  return old;
end
$$;

drop trigger if exists staff_cleanup_client_allocations on public.records;
create trigger staff_cleanup_client_allocations
  after delete on public.records
  for each row execute function public.staff_cleanup_deleted_client_allocations();

-- Keep the portal bucket private; the app uses authenticated object requests.
update storage.buckets set public = false where id = 'gst-files';

-- Restrict filed-return and portal uploads to the GSTINs allocated to the signed-in staff.
create or replace function public.staff_can_access_gst_file(object_name text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.is_app_user() and (
    public.is_app_approver() or not public.staff_access_enforced() or exists (
      select 1 from public.records c
      join public.staff_allocations a
        on a.client_id=c.key and a.assigned_user_id=(select auth.uid())
    where c.store='clients'
        and upper(coalesce(c.value::jsonb->>'gstin',''))=upper(split_part(object_name,'/',1))
    )
  )
$$;

revoke execute on function public.staff_can_access_gst_file(text) from public, anon;
grant execute on function public.staff_can_access_gst_file(text) to authenticated;

drop policy if exists staff_gst_files_scope on storage.objects;
create policy staff_gst_files_scope on storage.objects
  as restrictive for all to authenticated
  using (bucket_id <> 'gst-files' or public.staff_can_access_gst_file(name))
  with check (bucket_id <> 'gst-files' or public.staff_can_access_gst_file(name));

-- Verification
select to_regclass('public.staff_allocations') as allocation_table;


-- Staff may submit client creation requests, but only an Admin/Approver
-- can create the shared client record. Approval never creates an allocation.
create table if not exists public.staff_client_requests (
  id uuid primary key default gen_random_uuid(),
  requested_by uuid not null references auth.users(id) on delete cascade,
  client_data jsonb not null,
  status text not null default 'pending'
    check (status in ('pending','approved','rejected')),
  requested_at timestamptz not null default now(),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz
);
create index if not exists staff_client_requests_pending_idx
  on public.staff_client_requests (requested_at) where status='pending';
alter table public.staff_client_requests enable row level security;
revoke all on public.staff_client_requests from public, anon, authenticated;

create or replace function public.staff_request_client(target_client jsonb)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare request_id uuid; client_gstin text;
begin
  if not public.is_app_user() then raise exception 'Approved users only'; end if;
  if public.is_app_approver() then raise exception 'Admins can create clients directly'; end if;
  if target_client is null or jsonb_typeof(target_client) <> 'object' then
    raise exception 'Client details are required';
  end if;
  if length(btrim(coalesce(target_client->>'name',''))) < 2 then
    raise exception 'Client name is required';
  end if;
  client_gstin := upper(btrim(coalesce(target_client->>'gstin','')));
  if client_gstin !~ '^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$' then
    raise exception 'Enter a valid 15-character GSTIN';
  end if;
  if coalesce(target_client->>'id','') = '' then raise exception 'Client ID is required'; end if;
  if exists (
    select 1 from public.records c
    where c.store='clients' and upper(c.value::jsonb->>'gstin')=client_gstin
  ) or exists (
    select 1 from public.staff_client_requests r
    where r.status='pending' and upper(r.client_data->>'gstin')=client_gstin
  ) then raise exception 'A client with this GSTIN already exists or is awaiting approval'; end if;
  insert into public.staff_client_requests(requested_by,client_data)
  values ((select auth.uid()), jsonb_set(target_client,'{gstin}',to_jsonb(client_gstin)))
  returning id into request_id;
  return request_id;
end
$$;

create or replace function public.staff_list_client_requests()
returns table (
  request_id uuid, client_name text, gstin text, einv boolean,
  turnover numeric, requester_email text, requester_name text, requested_at timestamptz
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  return query
    select r.id, r.client_data->>'name', r.client_data->>'gstin',
      coalesce((r.client_data->>'einv')::boolean,false),
      coalesce((r.client_data->>'to')::numeric,0),
      u.email::text,
      coalesce(u.raw_user_meta_data->>'name',u.email)::text,
      r.requested_at
    from public.staff_client_requests r
    join auth.users u on u.id=r.requested_by
    where r.status='pending'
    order by r.requested_at;
end
$$;

create or replace function public.staff_review_client_request(
  target_request uuid, target_approve boolean
)
returns void
language plpgsql security definer set search_path = ''
as $$
declare req public.staff_client_requests%rowtype; client_gstin text;
begin
  if not public.is_app_approver() then raise exception 'Admin only'; end if;
  select * into req from public.staff_client_requests
    where id=target_request and status='pending' for update;
  if not found then raise exception 'Pending client request not found'; end if;
  if target_approve then
    client_gstin := upper(req.client_data->>'gstin');
    if exists (
      select 1 from public.records c
      where c.store='clients' and upper(c.value::jsonb->>'gstin')=client_gstin
    ) then raise exception 'A client with this GSTIN already exists'; end if;
    insert into public.records(store,key,value)
    values ('clients',req.client_data->>'id',req.client_data::text);
    update public.staff_client_requests
      set status='approved', reviewed_by=(select auth.uid()), reviewed_at=now()
      where id=req.id;
  else
    update public.staff_client_requests
      set status='rejected', reviewed_by=(select auth.uid()), reviewed_at=now()
      where id=req.id;
  end if;
end
$$;

revoke execute on function public.staff_request_client(jsonb),
  public.staff_list_client_requests(), public.staff_review_client_request(uuid,boolean)
  from public, anon;
grant execute on function public.staff_request_client(jsonb),
  public.staff_list_client_requests(), public.staff_review_client_request(uuid,boolean)
  to authenticated;

-- Client deletion approval workflow.
-- Run once in Supabase SQL Editor AFTER supabase_approvers.sql.
-- Uses the existing public.records store/key/value schema and app_users role table.

create table if not exists public.client_deletion_requests (
  id uuid primary key default gen_random_uuid(),
  client_id text not null,
  requested_by uuid not null references auth.users(id),
  requested_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours'),
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reviewed_by uuid references auth.users(id),
  reviewed_at timestamptz,
  constraint client_deletion_review_state check (
    (status = 'pending' and reviewed_by is null and reviewed_at is null)
    or (status <> 'pending' and reviewed_by is not null and reviewed_at is not null)
  )
);

create index if not exists client_deletion_requests_client_status_idx
  on public.client_deletion_requests (client_id, status, requested_at desc);

alter table public.client_deletion_requests enable row level security;
revoke all on public.client_deletion_requests from public, anon, authenticated;

create or replace function public.client_deletion_is_hidden(target_client text)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.client_deletion_requests r
    where r.client_id = target_client and r.status = 'pending'
      and (r.requested_by = (select auth.uid()) or r.expires_at <= now())
  )
$$;

create or replace function public.client_deletion_hidden()
returns text[]
language sql stable security definer set search_path = ''
as $$
  select coalesce(array_agg(distinct r.client_id), '{}'::text[])
  from public.client_deletion_requests r
  where r.status = 'pending'
    and (r.requested_by = (select auth.uid()) or r.expires_at <= now())
$$;

create or replace function public.request_client_deletion(target_client text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare request_id uuid;
begin
  if not exists (
    select 1 from public.app_users a
    where a.user_id = (select auth.uid())
  ) then raise exception 'Approved users only'; end if;
  if nullif(btrim(target_client), '') is null then raise exception 'Client ID is required'; end if;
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

create or replace function public.client_deletion_requests()
returns table (
  request_id uuid, client_id text, client_name text, gstin text,
  requester_email text, requested_at timestamptz, expires_at timestamptz, status text
)
language plpgsql stable security definer set search_path = ''
as $$
begin
  if not public.is_app_approver() then raise exception 'Approver only'; end if;
  return query
    select r.id, r.client_id,
      coalesce(c.value::jsonb->>'name', '(client unavailable)'),
      c.value::jsonb->>'gstin', u.email::text, r.requested_at, r.expires_at, r.status
    from public.client_deletion_requests r
    left join public.records c on c.store = 'clients' and c.key = r.client_id
    left join auth.users u on u.id = r.requested_by
    where r.status = 'pending'
    order by r.requested_at;
end
$$;

create or replace function public.approve_client_deletion(target_request uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare r public.client_deletion_requests%rowtype;
begin
  if not public.is_app_approver() then raise exception 'Approver only'; end if;
  select * into r from public.client_deletion_requests where id = target_request for update;
  if not found then raise exception 'Deletion request not found'; end if;
  if r.status <> 'pending' then raise exception 'This request has already been reviewed'; end if;

  -- Preserve the existing filed-month lock protection.
  if exists (
    select 1 from public.records m
    where m.store = 'months'
      and (m.key like r.client_id || '|%' or m.value::jsonb->>'client' = r.client_id)
      and coalesce((m.value::jsonb->>'locked')::boolean, false)
  ) then raise exception 'A month is locked. Unlock all Filed months before approving deletion'; end if;

  delete from public.records
  where (store = 'clients' and key = r.client_id)
     or (store = 'months' and (key like r.client_id || '|%' or value::jsonb->>'client' = r.client_id))
     or (store = 'meta' and (
          split_part(key, '|', 1) = r.client_id
          or split_part(key, '|', 2) = r.client_id
          or (split_part(key, '|', 1) = 'pre' and split_part(key, '|', 3) = r.client_id)
        ));

  update public.client_deletion_requests
    set status = 'approved', reviewed_by = (select auth.uid()), reviewed_at = now()
    where id = r.id;
end
$$;

create or replace function public.reject_client_deletion(target_request uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare r public.client_deletion_requests%rowtype;
begin
  if not public.is_app_approver() then raise exception 'Approver only'; end if;
  select * into r from public.client_deletion_requests where id = target_request for update;
  if not found then raise exception 'Deletion request not found'; end if;
  if r.status <> 'pending' then raise exception 'This request has already been reviewed'; end if;
  update public.client_deletion_requests
    set status = 'rejected', reviewed_by = (select auth.uid()), reviewed_at = now()
    where id = r.id;
end
$$;

-- Restrictive policy ensures hidden clients and their associated records are
-- not readable through the records REST endpoint while a request is hidden.
drop policy if exists client_deletion_visibility on public.records;
create policy client_deletion_visibility on public.records
  as restrictive for select to authenticated
  using (
    public.is_app_approver() or case
      when store = 'clients' then not public.client_deletion_is_hidden(key)
      when store = 'months' then not public.client_deletion_is_hidden(
        coalesce(nullif(split_part(key, '|', 1), ''), value::jsonb->>'client')
      )
      when store = 'meta' then
        not public.client_deletion_is_hidden(split_part(key, '|', 1))
        and not public.client_deletion_is_hidden(split_part(key, '|', 2))
        and not public.client_deletion_is_hidden(case when split_part(key, '|', 1) = 'pre' then split_part(key, '|', 3) else '' end)
      else true
    end
  );

revoke execute on function public.client_deletion_is_hidden(text),
  public.client_deletion_hidden(), public.request_client_deletion(text),
  public.client_deletion_requests(), public.approve_client_deletion(uuid),
  public.reject_client_deletion(uuid) from public, anon;
grant execute on function public.client_deletion_is_hidden(text),
  public.client_deletion_hidden(), public.request_client_deletion(text),
  public.client_deletion_requests(), public.approve_client_deletion(uuid),
  public.reject_client_deletion(uuid) to authenticated;

-- Verify the table exists and the current user's hidden-client list is readable.
select to_regclass('public.client_deletion_requests') as deletion_table;

-- Fix staff visibility after switching from month-only allocations to
-- client-level primary responsibility plus month-specific substitutes.
-- Run once in Supabase SQL Editor after supabase_staff_client_responsibility.sql.

create or replace function public.staff_can_access_client(target_client text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_app_user() and (
    public.is_app_approver()
    or not public.staff_access_enforced()
    or exists (
      select 1
      from public.staff_client_responsibilities r
      where r.client_id = target_client
        and r.primary_user_id = (select auth.uid())
        and (r.responsible_until is null or r.responsible_until >= current_date)
    )
    or exists (
      select 1
      from public.staff_monthly_substitutes s
      where s.client_id = target_client
        and s.substitute_user_id = (select auth.uid())
    )
    -- Backward compatibility only for clients not yet moved to the
    -- client-level responsibility model. Old allocation rows must not
    -- override a current primary owner or expose that owner's clients.
    or (
      not exists (
        select 1 from public.staff_client_responsibilities r
        where r.client_id = target_client
      )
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
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_app_user() and (
    public.is_app_approver()
    or not public.staff_access_enforced()
    or exists (
      select 1
      from public.staff_client_responsibilities r
      where r.client_id = split_part(target_key, '|', 1)
        and r.primary_user_id = (select auth.uid())
        and (r.responsible_until is null or r.responsible_until >= current_date)
    )
    or exists (
      select 1
      from public.staff_monthly_substitutes s
      where s.client_id = split_part(target_key, '|', 1)
        and s.financial_year = split_part(target_key, '|', 2)
        and lower(s.return_month) = lower(split_part(target_key, '|', 3))
        and s.substitute_user_id = (select auth.uid())
    )
    or (
      not exists (
        select 1 from public.staff_client_responsibilities r
        where r.client_id = split_part(target_key, '|', 1)
      )
      and exists (
        select 1
        from public.staff_allocations a
        where a.client_id = split_part(target_key, '|', 1)
          and a.financial_year = split_part(target_key, '|', 2)
          and lower(a.return_month) = lower(split_part(target_key, '|', 3))
          and a.assigned_user_id = (select auth.uid())
      )
    )
  )
$$;

-- Apply the same current-responsibility rule to uploaded GST files.
create or replace function public.staff_can_access_gst_file(object_name text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.is_app_user() and (
    public.is_app_approver()
    or not public.staff_access_enforced()
    or exists (
      select 1
      from public.records c
      left join public.staff_client_responsibilities r on r.client_id = c.key
      where c.store = 'clients'
        and upper(coalesce(c.value::jsonb->>'gstin', '')) =
            upper(split_part(object_name, '/', 1))
        and (
          (
            r.client_id is not null
            and (
              (r.primary_user_id = (select auth.uid())
               and (r.responsible_until is null or r.responsible_until >= current_date))
              or exists (
                select 1 from public.staff_monthly_substitutes s
                where s.client_id = c.key
                  and s.substitute_user_id = (select auth.uid())
              )
            )
          )
          or (
            r.client_id is null
            and exists (
              select 1 from public.staff_allocations a
              where a.client_id = c.key
                and a.assigned_user_id = (select auth.uid())
            )
          )
        )
    )
  )
$$;

revoke execute on function public.staff_can_access_client(text),
  public.staff_can_access_month(text),
  public.staff_can_access_gst_file(text)
  from public, anon;
grant execute on function public.staff_can_access_client(text),
  public.staff_can_access_month(text),
  public.staff_can_access_gst_file(text)
  to authenticated;

-- Recreate the restrictive storage policy so it uses the updated function.
drop policy if exists staff_gst_files_scope on storage.objects;
create policy staff_gst_files_scope on storage.objects
  as restrictive for all to authenticated
  using (bucket_id <> 'gst-files' or public.staff_can_access_gst_file(name))
  with check (bucket_id <> 'gst-files' or public.staff_can_access_gst_file(name));

-- Verification: these functions should now be present.
select
  to_regprocedure('public.staff_can_access_client(text)') as client_access_function,
  to_regprocedure('public.staff_can_access_month(text)') as month_access_function,
  to_regprocedure('public.staff_can_access_gst_file(text)') as file_access_function;

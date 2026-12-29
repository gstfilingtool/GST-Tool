-- Additive migration for bulk staff allocation.
-- Run this once after supabase_staff_allocation.sql.

create or replace function public.staff_set_allocations_bulk(
  target_client text,
  target_fys text[],
  target_months text[],
  target_return text,
  target_user uuid
)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  return_types text[];
  return_item text;
  fy_item text;
  month_item text;
  affected integer := 0;
  deleted_count integer := 0;
begin
  if not public.is_app_approver() then
    raise exception 'Admin only';
  end if;

  if target_return not in ('gstr1','gstr3b','both') then
    raise exception 'Invalid return type';
  end if;
  if target_client is null or btrim(target_client) = '' then
    raise exception 'Client is required';
  end if;
  if not exists (
    select 1 from public.records c
    where c.store='clients' and c.key=target_client
  ) then
    raise exception 'Client not found';
  end if;
  if coalesce(cardinality(target_fys),0)=0 then
    raise exception 'Select at least one financial year';
  end if;
  if coalesce(cardinality(target_months),0)=0 then
    raise exception 'Select at least one month';
  end if;
  if exists (
    select 1 from unnest(target_fys) f
    where f !~ '^[0-9]{4}-[0-9]{2}$'
      or split_part(f,'-',2) <> right((split_part(f,'-',1)::integer + 1)::text,2)
  ) then
    raise exception 'Invalid financial year selected';
  end if;
  if exists (
    select 1 from unnest(target_months) m
    where lower(m) not in ('april','may','june','july','august','september','october','november','december','january','february','march')
  ) then
    raise exception 'Invalid return month selected';
  end if;

  if target_user is not null and not exists (
    select 1 from public.app_users a where a.user_id=target_user
  ) then
    raise exception 'Select an approved staff account';
  end if;

  return_types := case
    when target_return='both' then array['gstr1','gstr3b']
    else array[target_return]
  end;

  for fy_item in select distinct f from unnest(target_fys) as u(f) loop
    for month_item in select distinct initcap(m) from unnest(target_months) as u(m) loop
      foreach return_item in array return_types loop
        if target_user is null then
          delete from public.staff_allocations
          where client_id=target_client
            and financial_year=fy_item
            and lower(return_month)=lower(month_item)
            and return_type=return_item;
          get diagnostics deleted_count = row_count;
          affected := affected + deleted_count;
        else
          insert into public.staff_allocations
            (client_id,financial_year,return_month,return_type,assigned_user_id,assigned_by,task_status,assigned_at,updated_at)
          values
            (target_client,fy_item,month_item,return_item,target_user,(select auth.uid()),'Assigned',now(),now())
          on conflict (client_id,financial_year,return_month,return_type)
          do update set assigned_user_id=excluded.assigned_user_id,
            assigned_by=excluded.assigned_by, task_status='Assigned',
            assigned_at=now(), updated_at=now();
          affected := affected + 1;
        end if;
      end loop;
    end loop;
  end loop;
  return affected;
end
$$;

revoke execute on function public.staff_set_allocations_bulk(text,text[],text[],text,uuid)
  from public, anon;
grant execute on function public.staff_set_allocations_bulk(text,text[],text[],text,uuid)
  to authenticated;

-- A reservation represents one possible provider charge, even after a timeout.
create schema if not exists ironclad_private;
revoke all on schema ironclad_private from public, anon, authenticated;

create table ironclad_private.plate_lookup_reservations (
  id bigint generated always as identity primary key,
  employee_key text not null check (employee_key ~ '^[0-9a-f]{64}$'),
  reserved_at timestamptz not null
);

create index plate_lookup_reservations_employee_time
  on ironclad_private.plate_lookup_reservations(employee_key, reserved_at);
create index plate_lookup_reservations_time
  on ironclad_private.plate_lookup_reservations(reserved_at);
alter table ironclad_private.plate_lookup_reservations enable row level security;
revoke all on table ironclad_private.plate_lookup_reservations
  from public, anon, authenticated, service_role;

create function public.reserve_ironclad_plate_lookup(
  employee_key text, global_total integer, employee_total integer,
  global_minute integer, employee_minute integer
) returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  at_time timestamptz;
  since_time timestamptz;
begin
  if employee_key is null or employee_key !~ '^[0-9a-f]{64}$'
     or global_total is null or global_total not between 1 and 1000000
     or employee_total is null or employee_total not between 1 and global_total
     or global_minute is null or global_minute not between 1 and global_total
     or employee_minute is null or employee_minute not between 1 and least(global_minute, employee_total) then
    return false;
  end if;

  perform pg_catalog.pg_advisory_xact_lock(631002517);
  at_time := pg_catalog.clock_timestamp();
  since_time := at_time - interval '1 minute';

  if (select count(*) from ironclad_private.plate_lookup_reservations) >= global_total
     or (select count(*) from ironclad_private.plate_lookup_reservations r
         where r.employee_key = reserve_ironclad_plate_lookup.employee_key) >= employee_total
     or (select count(*) from ironclad_private.plate_lookup_reservations r
         where r.reserved_at > since_time) >= global_minute
     or (select count(*) from ironclad_private.plate_lookup_reservations r
         where r.employee_key = reserve_ironclad_plate_lookup.employee_key
           and r.reserved_at > since_time) >= employee_minute then
    return false;
  end if;

  insert into ironclad_private.plate_lookup_reservations(employee_key, reserved_at)
    values (reserve_ironclad_plate_lookup.employee_key, at_time);
  return true;
end;
$$;

revoke all on function public.reserve_ironclad_plate_lookup(text, integer, integer, integer, integer)
  from public, anon, authenticated;
grant execute on function public.reserve_ironclad_plate_lookup(text, integer, integer, integer, integer)
  to service_role;

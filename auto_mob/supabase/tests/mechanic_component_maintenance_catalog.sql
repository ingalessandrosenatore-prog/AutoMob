begin;
do $test$
declare
  actor uuid;
  linked_id uuid;
  expected_count integer;
  owner_id uuid;
  catalog jsonb;
  payload jsonb;
  parts_seen integer;
begin
  select m.user_id, vm.vehicle_id, v.owner_id
  into strict actor, linked_id, owner_id
  from public.mechanics m
  join public.vehicle_mechanics vm on vm.mechanic_id = m.id
  join public.vehicles v on v.id = vm.vehicle_id
  where m.is_active and m.user_id <> v.owner_id
  limit 1;

  select count(distinct vm.vehicle_id) into expected_count
  from public.mechanics m
  join public.vehicle_mechanics vm on vm.mechanic_id = m.id
  where m.user_id = actor and m.is_active;
  assert not has_function_privilege('anon',
    'public.get_mechanic_home_maintenance_catalog()', 'execute');

  -- The temporary component fixture uses the same authenticated policy as registration.
  perform set_config('request.jwt.claim.sub', owner_id::text, true);
  execute 'set local role authenticated';
  insert into public.vehicle_component_maintenance
    (vehicle_id, part_id, work_type, interval_km, initial_km)
  select linked_id, 15, 'tagliando', 15000, 0
  where not exists (select from public.vehicle_component_maintenance
    where vehicle_id = linked_id and part_id = 15);
  select count(*) into parts_seen
  from public.vehicle_component_maintenance_status(array[linked_id]);

  perform set_config('request.jwt.claim.sub', actor::text, true);
  catalog := public.get_mechanic_home_maintenance_catalog();
  assert (catalog ->> 'total')::integer = expected_count;
  assert jsonb_array_length(catalog -> 'vehicles') = expected_count;
  assert not exists (
    select from jsonb_array_elements(catalog -> 'vehicles') v
    where not exists (
      select from public.vehicle_mechanics vm
      join public.mechanics m on m.id = vm.mechanic_id
      where vm.vehicle_id = (v ->> 'id')::uuid and m.user_id = actor and m.is_active
    )
  );
  select value into strict payload
  from jsonb_array_elements(catalog -> 'vehicles')
  where value ->> 'id' = linked_id::text;
  assert jsonb_array_length(payload -> 'component_maintenance') = parts_seen;
  assert payload -> 'component_maintenance' = (
    select jsonb_agg(jsonb_build_object(
      'part_id', c.part_id, 'interval_km', c.interval_km,
      'interval_years', c.interval_years, 'last_service_km', c.last_service_km,
      'last_service_date', c.last_service_date
    ) order by c.part_id)
    from public.vehicle_component_maintenance_status(array[linked_id]) c
  );
  assert jsonb_array_length(payload -> 'reports') = (
    select count(*) from public.future_work_records r
    where r.vehicle_id = linked_id and not r.done
  );
  assert not exists (
    select from jsonb_array_elements(payload -> 'reports') report
    where not (report ? 'registered_at') or not (report ? 'reported_km')
  );

  perform set_config('request.jwt.claim.sub', gen_random_uuid()::text, true);
  catalog := public.get_mechanic_home_maintenance_catalog();
  assert catalog -> 'vehicles' = '[]'::jsonb;
  assert (catalog ->> 'total')::integer = 0;
  execute 'reset role';
end;
$test$;
rollback;

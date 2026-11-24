create function public.get_mechanic_home_maintenance_catalog()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  with session_context as materialized (
    select m.id as mechanic_id,
      coalesce(nullif(trim(p.full_name), ''), nullif(trim(m.business_name), ''), 'Meccanico') as display_name,
      m.business_name, m.mechanic_code
    from (select auth.uid() as user_id) session
    left join public.profiles p on p.id = session.user_id
    left join public.mechanics m on m.user_id = session.user_id and m.is_active
  ), linked_vehicles as materialized (
    select v.*
    from public.vehicles v
    where exists (
      select from public.vehicle_mechanics vm
      join session_context sc on sc.mechanic_id = vm.mechanic_id
      where vm.vehicle_id = v.id
    )
  ), vehicle_ids as (
    select coalesce(array_agg(id), array[]::uuid[]) as ids from linked_vehicles
  ), component_status as (
    select c.vehicle_id,
      jsonb_agg(jsonb_build_object(
        'part_id', c.part_id, 'interval_km', c.interval_km, 'interval_years', c.interval_years,
        'last_service_km', c.last_service_km, 'last_service_date', c.last_service_date
      ) order by c.part_id) as components
    from vehicle_ids batch
    cross join lateral public.vehicle_component_maintenance_status(batch.ids) c
    group by c.vehicle_id
  ), latest_service as (
    select distinct on (mr.vehicle_id, mi.type)
      mr.vehicle_id, mi.type, mi.service_km, mi.service_date
    from linked_vehicles v
    join public.maintenance_records mr on mr.vehicle_id = v.id
    join public.maintenance_items mi on mi.record_id = mr.id
    where mi.type in ('tagliando', 'distribuzione', 'pneumatici_cambio', 'pneumatici_inversione')
    order by mr.vehicle_id, mi.type, mi.service_date desc nulls last,
      mi.service_km desc nulls last, mi.id desc
  ), service_status as (
    select vehicle_id,
      jsonb_object_agg(type, jsonb_build_object(
        'service_km', service_km, 'service_date', service_date
      )) as last_works
    from latest_service
    group by vehicle_id
  ), reports as (
    select r.vehicle_id,
      jsonb_agg(jsonb_build_object(
        'record_id', r.id,
        'description', coalesce(nullif(r.anomaly_description, ''), legacy.description, ''),
        'onboard_message', r.onboard_message,
        'warning_lights', r.warning_lights,
        'registered_at', r.created_at,
        'reported_km', r.reported_km
      ) order by r.created_at desc, r.id desc) as reports
    from linked_vehicles v
    join public.future_work_records r on r.vehicle_id = v.id and not r.done
    left join lateral (
      select string_agg(i.description, E'\n' order by i.created_at, i.id) as description
      from public.future_work_items i
      where i.record_id = r.id and nullif(r.anomaly_description, '') is null
    ) legacy on true
    group by r.vehicle_id
  ), catalog as (
    select coalesce(jsonb_agg(
      jsonb_build_object(
        'id', v.id, 'plate', v.plate, 'brand', v.brand, 'model', v.model,
        'year', v.year, 'fuel', v.fuel, 'power_cv', v.power_cv,
        'displacement_cc', v.displacement_cc, 'km_current', v.km_current,
        'scadenza_revision_date', v.scadenza_revision_date,
        'tagliando_interval_km', v.tagliando_interval_km,
        'distribution_intervall_km', v.distribution_intervall_km,
        'tire_change_interval_km', v.tire_change_interval_km,
        'tire_rotation_interval_km', v.tire_rotation_interval_km,
        'last_tagliando_km', (s.last_works #>> '{tagliando,service_km}')::integer,
        'last_distribuzione_km', (s.last_works #>> '{distribuzione,service_km}')::integer,
        'last_works', coalesce(s.last_works, '{}'::jsonb),
        'component_maintenance', coalesce(c.components, '[]'::jsonb),
        'reports', coalesce(r.reports, '[]'::jsonb),
        'created_at', v.created_at, 'updated_at', v.updated_at
      ) order by lower(v.brand), lower(v.model), lower(v.plate), v.id
    ), '[]'::jsonb) as vehicles
    from linked_vehicles v
    left join component_status c on c.vehicle_id = v.id
    left join service_status s on s.vehicle_id = v.id
    left join reports r on r.vehicle_id = v.id
  )
  select jsonb_build_object(
    'mechanic', jsonb_build_object(
      'display_name', sc.display_name, 'business_name', sc.business_name,
      'mechanic_code', sc.mechanic_code
    ),
    'total', jsonb_array_length(catalog.vehicles),
    'vehicles', catalog.vehicles
  )
  from session_context sc cross join catalog;
$$;

revoke all on function public.get_mechanic_home_maintenance_catalog() from public, anon;
grant execute on function public.get_mechanic_home_maintenance_catalog() to authenticated;
notify pgrst, 'reload schema';

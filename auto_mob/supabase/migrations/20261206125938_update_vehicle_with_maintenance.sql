revoke update on public.vehicle_component_maintenance from authenticated;

grant update (interval_km, interval_years, initial_km, initial_date)
on public.vehicle_component_maintenance to authenticated;

create policy vehicle_component_maintenance_update_owner
  on public.vehicle_component_maintenance for update to authenticated
  using (exists (
    select from public.vehicles v
    where v.id = vehicle_component_maintenance.vehicle_id
      and v.owner_id = (select auth.uid())
  ))
  with check (exists (
    select from public.vehicles v
    where v.id = vehicle_component_maintenance.vehicle_id
      and v.owner_id = (select auth.uid())
      and (initial_km is null or initial_km <= v.km_current)
  ));

create function public.aggiorna_veicolo_con_manutenzione(p_vehicle_id uuid, p_payload jsonb)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  caller_id uuid := auth.uid();
  fields jsonb := p_payload -> 'vehicle';
  original_km integer;
  requested_km integer := (fields ->> 'km_current')::integer;
  final_km integer;
  correction record;
  existing_item uuid;
  existing_km integer;
  new_record uuid;
begin
  if caller_id is null or fields is null or requested_km is null or requested_km < 0 then
    raise exception 'Dati del veicolo non validi' using errcode = '22023';
  end if;

  select v.km_current into original_km
  from public.vehicles v
  where v.id = p_vehicle_id and v.owner_id = caller_id
  for update;

  if not found then
    raise exception 'Veicolo non disponibile' using errcode = '42501';
  end if;

  -- Maintain the odometer invariant used by the standalone mileage update.
  final_km := greatest(original_km, requested_km);

  update public.vehicles v set
    brand = fields ->> 'brand',
    model = fields ->> 'model',
    year = (fields ->> 'year')::integer,
    fuel = fields ->> 'fuel',
    displacement_cc = (fields ->> 'displacement_cc')::integer,
    power_cv = (fields ->> 'power_cv')::integer,
    km_current = final_km,
    scadenza_revision_date = (fields ->> 'scadenza_revision_date')::date,
    brake_inspection_date = (fields ->> 'brake_inspection_date')::date,
    tagliando_interval_km = coalesce((fields ->> 'tagliando_interval_km')::integer, v.tagliando_interval_km),
    distribution_intervall_km = coalesce((fields ->> 'distribution_intervall_km')::integer, v.distribution_intervall_km),
    tire_change_interval_km = coalesce((fields ->> 'tire_change_interval_km')::integer, v.tire_change_interval_km),
    tire_rotation_interval_km = coalesce((fields ->> 'tire_rotation_interval_km')::integer, v.tire_rotation_interval_km)
  where v.id = p_vehicle_id and v.owner_id = caller_id;

  for correction in
    select * from jsonb_to_recordset(coalesce(p_payload -> 'work_mileage', '[]'::jsonb))
      as edits(type text, previous_km integer, km integer)
  loop
    if correction.type is null or correction.type not in (
      'tagliando', 'distribuzione', 'pneumatici_cambio', 'pneumatici_inversione'
    ) or correction.km is null or correction.km < 0 or correction.km > final_km then
      raise exception 'Chilometri dell’intervento non validi' using errcode = '22023';
    end if;

    -- The dashboard considers the greatest mileage the latest for these groups.
    select i.id, i.service_km into existing_item, existing_km
    from public.maintenance_items i
    join public.maintenance_records r on r.id = i.record_id
    where r.vehicle_id = p_vehicle_id and i.type = correction.type
    order by i.service_km desc, i.service_date desc, i.created_at desc, i.id desc
    limit 1
    for update of i;

    if existing_km is distinct from correction.previous_km then
      raise exception 'Lo storico è cambiato. Aggiorna la Home e riprova.' using errcode = '40001';
    end if;

    if existing_item is not null then
      update public.maintenance_items set service_km = correction.km
      where id = existing_item;
    else
      if new_record is null then
        insert into public.maintenance_records (vehicle_id, service_date)
        values (p_vehicle_id, current_date) returning id into new_record;
      end if;
      insert into public.maintenance_items (record_id, type, service_km, service_date)
      values (new_record, correction.type, correction.km, current_date);
    end if;
  end loop;

  -- For existing components, editing intervals alone keeps the saved reference.
  insert into public.vehicle_component_maintenance (
    vehicle_id, part_id, work_type, interval_km, interval_years, initial_km, initial_date
  )
  select p_vehicle_id, c.part_id, c.work_type,
    case when old.part_id is null or c.replace_interval_km then c.interval_km else old.interval_km end,
    case when old.part_id is null or c.replace_interval_years then c.interval_years else old.interval_years end,
    case when old.part_id is null or c.replace_km then c.initial_km else old.initial_km end,
    case when old.part_id is null or c.replace_date then c.initial_date else old.initial_date end
  from jsonb_to_recordset(coalesce(p_payload -> 'components', '[]'::jsonb)) as c(
    part_id bigint, work_type text, interval_km integer, interval_years integer,
    initial_km integer, initial_date date, replace_km boolean, replace_date boolean,
    replace_interval_km boolean, replace_interval_years boolean
  )
  left join public.vehicle_component_maintenance old
    on old.vehicle_id = p_vehicle_id and old.part_id = c.part_id
  on conflict (vehicle_id, part_id) do update set
    interval_km = excluded.interval_km,
    interval_years = excluded.interval_years,
    initial_km = excluded.initial_km,
    initial_date = excluded.initial_date;
end;
$$;

revoke all on function public.aggiorna_veicolo_con_manutenzione(uuid, jsonb) from public, anon;
grant execute on function public.aggiorna_veicolo_con_manutenzione(uuid, jsonb) to authenticated;

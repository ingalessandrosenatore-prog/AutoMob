-- Use the same per-part baseline as both dashboards, including the initial
-- reference for vehicles whose service predates registration in AutoMob.
create function automob_private.component_deadlines(p_vehicle_id uuid)
returns table (part_id bigint, work_type text, label text, due_km bigint, due_date date)
language sql stable security invoker set search_path = ''
as $$
  select s.part_id, case when s.part_id = 7 then 'tagliando' else c.work_type end,
    p.name::text, s.last_service_km::bigint + s.interval_km,
    (s.last_service_date + make_interval(years => s.interval_years))::date
  from public.vehicle_component_maintenance_status(array[p_vehicle_id]) s
  join public.vehicle_component_maintenance c using (vehicle_id, part_id)
  join public.parts p on p.id = s.part_id
$$;
revoke all on function automob_private.component_deadlines(uuid) from public, anon, authenticated;
grant usage on schema automob_private to service_role;
grant execute on function public.vehicle_component_maintenance_status(uuid[]) to service_role;
grant execute on function automob_private.component_deadlines(uuid) to service_role;

-- Keep the existing RPC contract used by preview, evaluation and dispatch.
-- The masked plate distinguishes two vehicles of the same model on the lock screen.
create or replace function public.notification_candidates(
  p_as_of date default ((now() at time zone 'Europe/Rome')::date)
)
returns table (
  user_id uuid,
  vehicle_id uuid,
  category text,
  reasons jsonb,
  scheduled_for timestamptz,
  title text,
  body text,
  deduplication_key text
)
language sql
security invoker
set search_path = ''
as $function$
with
-- Per ogni veicolo leggiamo solo l'ultima riga dello storico grazie
-- all'indice (vehicle_id, created_at desc).
vehicle_status as (
  select
    v.id as vehicle_id,
    v.owner_id,
    concat_ws(
      ' ',
      coalesce(
        nullif(concat_ws(' ', nullif(btrim(v.brand), ''), nullif(btrim(v.model), '')), ''),
        'Veicolo'
      ),
      case when length(btrim(v.plate)) >= 4
        then '(…' || right(btrim(v.plate), 3) || ')' end
    ) as vehicle_label,
    v.km_current,
    v.scadenza_revision_date,
    v.tagliando_interval_km,
    v.distribution_intervall_km,
    v.tire_change_interval_km,
    v.tire_rotation_interval_km,
    history.id as last_history_id,
    (history.created_at at time zone 'Europe/Rome')::date
      as last_history_date
  from public.vehicles v
  left join lateral (
    select vh.id, vh.created_at
    from public.vehicle_history vh
    where vh.vehicle_id = v.id
    order by vh.created_at desc
    limit 1
  ) history on true
),
last_sent as (
  select
    o.vehicle_id,
    o.category,
    max(o.local_date) as last_sent_date
  from public.notification_outbox o
  where o.status = 'sent' and o.is_test = false
    and o.local_date <= p_as_of
    and o.category in ('km', 'maintenance_kpi')
  group by o.vehicle_id, o.category
),
revision_due as (
  select
    vs.vehicle_id,
    vs.owner_id,
    vs.vehicle_label,
    vs.scadenza_revision_date,
    (vs.scadenza_revision_date - p_as_of) as days_until
  from vehicle_status vs
  where (vs.scadenza_revision_date - p_as_of) in (7, 1, -1)
),
km_due as (
  select vs.*
  from vehicle_status vs
  left join last_sent sent
    on sent.vehicle_id = vs.vehicle_id and sent.category = 'km'
  where vs.last_history_date is not null
    and p_as_of - vs.last_history_date >= 3
    and (
      sent.last_sent_date is null
      or p_as_of - sent.last_sent_date >= 3
    )
    -- Both reminders use the evening slot. Keep revision first and
    -- reconsider stale kilometres the following evening.
    and not exists (
      select 1 from revision_due revision where revision.vehicle_id = vs.vehicle_id
    )
),
-- The component plan takes precedence over its corresponding legacy category.
component_status as materialized (
  select vs.vehicle_id, part.*
  from vehicle_status vs
  cross join lateral automob_private.component_deadlines(vs.vehicle_id) part
),
latest_maintenance as (
  select distinct on (mr.vehicle_id, mi.type)
    mr.vehicle_id,
    mi.id as maintenance_item_id,
    mi.type,
    mi.service_km,
    mi.service_date
  from public.maintenance_items mi
  join public.maintenance_records mr on mr.id = mi.record_id
  where mi.type in (
    'tagliando',
    'distribuzione',
    'pneumatici_cambio',
    'pneumatici_inversione'
  )
  and not exists (
    select from component_status c
    where c.vehicle_id = mr.vehicle_id and c.work_type = mi.type
  )
  order by mr.vehicle_id, mi.type, mi.service_km desc, mi.created_at desc
),
maintenance_thresholds as (
  select
    vs.vehicle_id,
    vs.owner_id,
    vs.vehicle_label,
    vs.km_current,
    latest.maintenance_item_id,
    latest.type,
    case latest.type
      when 'tagliando' then 'tagliando'
      when 'distribuzione' then 'distribuzione'
      when 'pneumatici_cambio' then 'cambio pneumatici'
      when 'pneumatici_inversione' then 'inversione pneumatici'
    end as maintenance_label,
    latest.service_date,
    latest.service_km + case latest.type
      when 'tagliando' then vs.tagliando_interval_km
      when 'distribuzione' then vs.distribution_intervall_km
      when 'pneumatici_cambio' then vs.tire_change_interval_km
      when 'pneumatici_inversione' then vs.tire_rotation_interval_km
    end as due_km
  from vehicle_status vs
  join latest_maintenance latest on latest.vehicle_id = vs.vehicle_id
),
maintenance_crossings as (
  select
    threshold.*,
    crossing.negative_since
  from maintenance_thresholds threshold
  left join lateral (
    select min((vh.created_at at time zone 'Europe/Rome')::date)
      as negative_since
    from public.vehicle_history vh
    where vh.vehicle_id = threshold.vehicle_id
      and vh.km > threshold.due_km
      and (vh.created_at at time zone 'Europe/Rome')::date
        >= threshold.service_date
  ) crossing on true
  where threshold.due_km is not null
    and threshold.km_current > threshold.due_km
),
maintenance_active as (
  select crossing.*, null::bigint as part_id, null::date as due_date
  from maintenance_crossings crossing
  where crossing.negative_since is not null
    and p_as_of - crossing.negative_since >= 2
  union all
  select vs.vehicle_id, vs.owner_id, vs.vehicle_label, vs.km_current,
    null::uuid, c.work_type, c.label, null::date, c.due_km, null::date,
    c.part_id, c.due_date
  from component_status c
  join vehicle_status vs using (vehicle_id)
  where c.due_km - vs.km_current <= 2000 or c.due_date <= p_as_of
),
maintenance_due as (
  select
    active.vehicle_id,
    active.owner_id,
    active.vehicle_label,
    bool_or(active.part_id is not null) as has_component,
    string_agg(active.maintenance_label, ', ' order by active.type, active.part_id) as maintenance_labels,
    jsonb_agg(
      jsonb_build_object(
        'type', active.type,
        'maintenance_item_id', active.maintenance_item_id,
        'due_km', active.due_km,
        'current_km', active.km_current,
        'negative_since', active.negative_since,
        'part_id', active.part_id, 'due_date', active.due_date
      ) order by active.type, active.part_id
    ) as reasons
  from maintenance_active active
  left join last_sent sent
    on sent.vehicle_id = active.vehicle_id
    and sent.category = 'maintenance_kpi'
  where sent.last_sent_date is null
    or p_as_of - sent.last_sent_date >= 7
  group by active.vehicle_id, active.owner_id, active.vehicle_label
),
all_candidates as (
  select
    km.owner_id as user_id,
    km.vehicle_id,
    'km'::text as category,
    jsonb_build_array(jsonb_build_object(
      'type', 'km_stale',
      'last_history_id', km.last_history_id,
      'last_update_date', km.last_history_date
    )) as reasons,
    (p_as_of + time '18:00') at time zone 'Europe/Rome' as scheduled_for,
    'Aggiorna i km · ' || km.vehicle_label as title,
    'Aggiorna il chilometraggio per prenderti cura del veicolo.'::text as body
  from km_due km

  union all

  select
    maintenance.owner_id,
    maintenance.vehicle_id,
    'maintenance_kpi'::text,
    maintenance.reasons,
    (p_as_of + time '13:00') at time zone 'Europe/Rome',
    case when maintenance.has_component then 'Promemoria manutenzione · ' else 'Manutenzione scaduta · ' end || maintenance.vehicle_label,
    'Chiedi al tuo meccanico di fiducia di controllare: '
      || maintenance.maintenance_labels || '.'
  from maintenance_due maintenance

  union all

  select
    revision.owner_id,
    revision.vehicle_id,
    'revision'::text,
    jsonb_build_array(jsonb_build_object(
      'type', 'revision',
      'due_date', revision.scadenza_revision_date,
      'days_until', revision.days_until
    )),
    (p_as_of + time '18:00') at time zone 'Europe/Rome',
    case when revision.days_until < 0
      then 'Revisione scaduta · ' else 'Revisione in scadenza · ' end
      || revision.vehicle_label,
    case revision.days_until
      when 7 then 'La revisione scade tra 7 giorni. Puoi già prenotarla.'
      when 1 then 'La revisione scade domani.'
      else 'La revisione è scaduta ieri. Prenota la revisione.'
    end
  from revision_due revision
)
select
  candidate.user_id,
  candidate.vehicle_id,
  candidate.category,
  candidate.reasons,
  candidate.scheduled_for,
  candidate.title,
  candidate.body,
  concat(
    candidate.vehicle_id,
    ':', candidate.category,
    ':', p_as_of
  ) as deduplication_key
from all_candidates candidate;
$function$;


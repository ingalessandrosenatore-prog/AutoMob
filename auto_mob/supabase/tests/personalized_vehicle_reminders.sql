begin;

do $test$
declare
  reference_day constant date := date '2026-07-14';
  owner uuid := gen_random_uuid();
  panda uuid := gen_random_uuid();
  second_panda uuid := gen_random_uuid();
  initial_service uuid := gen_random_uuid();
  completed_service uuid := gen_random_uuid();
  reminder record;
begin
  insert into auth.users (id, email, raw_app_meta_data, raw_user_meta_data)
  values (
    owner, owner::text || '@example.test', '{}',
    '{"role":"proprietario","full_name":"Test Notifiche"}'
  );
  insert into public.vehicles (
    id, owner_id, plate, brand, model, year, fuel, km_current,
    tagliando_interval_km, distribution_intervall_km
  )
  values
    (panda, owner, 'zz840xy', 'Fiat', 'Panda', 2020, 'benzina', 40000, 15000, 20000),
    (second_panda, owner, 'ZZ841XY', 'Fiat', 'Panda', 2021, 'benzina', 30000, 15000, 20000);

  insert into public.vehicle_history (vehicle_id, km, event_type, created_at)
  values
    (panda, 40000, 'aggiornamento_km', (reference_day - 3 + time '08:00') at time zone 'Europe/Rome'),
    (second_panda, 30000, 'aggiornamento_km', (reference_day - 3 + time '08:00') at time zone 'Europe/Rome');

  assert not exists (
    select from public.notification_candidates(reference_day - 1)
    where vehicle_id = panda and category = 'km'
  ), 'Two days of inactivity are below the threshold';

  select * into strict reminder from public.notification_candidates(reference_day)
  where vehicle_id = panda and category = 'km';
  assert reminder.title = 'Aggiorna i km · Fiat Panda ZZ840XY';
  assert reminder.scheduled_for = timestamptz '2026-07-14 16:00:00+00';
  assert exists (
    select from public.notification_candidates(reference_day)
    where vehicle_id = second_panda and category = 'km' and title like '%ZZ841XY%'
  ), 'Identical makes and models still identify different vehicles';

  insert into public.notification_outbox (
    user_id, vehicle_id, category, local_date, title, body,
    scheduled_for, status, deduplication_key
  )
  values (
    owner, panda, 'km', reference_day, reminder.title, reminder.body,
    reminder.scheduled_for, 'sent', reminder.deduplication_key
  );
  assert not exists (
    select from public.notification_candidates(reference_day + 2)
    where vehicle_id = panda and category = 'km'
  ), 'Repeat is suppressed for two days after the send';
  assert exists (
    select from public.notification_candidates(reference_day + 3)
    where vehicle_id = panda and category = 'km'
  ), 'A still stale vehicle qualifies again after three days';

  update public.vehicles set scadenza_revision_date = reference_day + 4 where id = panda;
  assert not exists (
    select from public.notification_candidates(reference_day + 3)
    where vehicle_id = panda and category = 'km'
  ), 'Revision gets priority for the same vehicle at 18:00';
  assert exists (
    select from public.notification_candidates(reference_day - 3)
    where vehicle_id = panda and category = 'revision' and body like '%tra 7 giorni%'
  );
  assert exists (
    select from public.notification_candidates(reference_day + 3)
    where vehicle_id = panda and category = 'revision' and body like '%domani%'
  );
  assert exists (
    select from public.notification_candidates(reference_day + 5)
    where vehicle_id = panda and category = 'revision' and body like '%scaduta ieri%'
  );
  assert not exists (
    select from public.notification_candidates(reference_day + 7)
    where vehicle_id = panda and category = 'revision'
  ), 'Expired revision has only one follow-up';

  insert into public.maintenance_records (id, vehicle_id, service_date)
  values (initial_service, panda, reference_day - 365);
  insert into public.maintenance_items (record_id, type, service_km, service_date)
  values
    (initial_service, 'tagliando', 10000, reference_day - 365),
    (initial_service, 'distribuzione', 10000, reference_day - 365);

  select * into strict reminder from public.notification_candidates(reference_day)
  where vehicle_id = panda and category = 'maintenance_kpi';
  assert reminder.title = 'Manutenzione scaduta · Fiat Panda ZZ840XY';
  assert reminder.body like '%distribuzione, tagliando%';
  assert jsonb_array_length(reminder.reasons) = 2;

  insert into public.maintenance_records (id, vehicle_id, service_date)
  values (completed_service, panda, reference_day);
  insert into public.maintenance_items (record_id, type, service_km, service_date)
  values (completed_service, 'distribuzione', 40000, reference_day);
  select * into strict reminder from public.notification_candidates(reference_day)
  where vehicle_id = panda and category = 'maintenance_kpi';
  assert reminder.body like '%tagliando%' and reminder.body not like '%distribuzione%',
    'Completed maintenance is removed from the remaining reminder';

  insert into public.notification_outbox (
    user_id, vehicle_id, category, local_date, title, body,
    scheduled_for, status, deduplication_key
  )
  values (
    owner, panda, 'maintenance_kpi', reference_day, reminder.title, reminder.body,
    reminder.scheduled_for, 'sent', reminder.deduplication_key
  );
  assert not exists (
    select from public.notification_candidates(reference_day + 6)
    where vehicle_id = panda and category = 'maintenance_kpi'
  );
  assert exists (
    select from public.notification_candidates(reference_day + 7)
    where vehicle_id = panda and category = 'maintenance_kpi'
  ), 'Maintenance repeats only after a week';

  assert not has_function_privilege('authenticated', 'public.notification_candidates(date)', 'execute');
  assert has_function_privilege('service_role', 'public.notification_candidates(date)', 'execute');
end;
$test$;

rollback;

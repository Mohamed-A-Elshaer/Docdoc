create index booking_reservations_patient_hold_idx
  on booking_private.reservations (user_uid, expires_at)
  where appointment_id is null;

create or replace function public.reserve_booking(p_doctor_id integer, p_start timestamp)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  patient_id uuid := auth.uid();
  doctor public.doctors%rowtype;
  hold booking_private.reservations%rowtype;
  now_cairo timestamp := statement_timestamp() at time zone 'Africa/Cairo';
  slot_end timestamp := p_start + interval '30 minutes';
begin
  if patient_id is null then raise exception 'Sign in to reserve an appointment'; end if;
  perform pg_advisory_xact_lock(17410, hashtext(patient_id::text));
  if exists (
    select 1 from booking_private.reservations r
    where r.user_uid = patient_id and r.appointment_id is null
      and r.expires_at > clock_timestamp()
      and (r.doctor_id is distinct from p_doctor_id or r.starts_at is distinct from p_start)
  ) then raise exception 'You already have an active booking reservation'; end if;

  perform pg_advisory_xact_lock(17409, p_doctor_id);
  select * into doctor from public.doctors where id = p_doctor_id;
  if not found or p_start is null or p_start <= now_cairo
    or p_start::date > now_cairo::date + 13
    or p_start::time < doctor.start_time::time
    or slot_end::date <> p_start::date or slot_end::time > doctor.end_time::time
    or mod(extract(epoch from (p_start::time - doctor.start_time::time)), 1800) <> 0 then
    raise exception 'Choose a valid future appointment slot';
  end if;

  if exists (
    select 1 from public.appointments a
    where a.doctors_id = p_doctor_id and a.status = 'pending'
      and a.start_time::timestamp < slot_end and a.end_time::timestamp > p_start
  ) then raise exception 'This appointment slot is already booked'; end if;

  select * into hold from booking_private.reservations r
  where r.doctor_id = p_doctor_id and r.appointment_id is null
    and r.expires_at > clock_timestamp()
    and r.starts_at < slot_end and r.starts_at + interval '30 minutes' > p_start;
  if found then
    if hold.user_uid <> patient_id or hold.starts_at <> p_start then
      raise exception 'This appointment slot is reserved';
    end if;
  else
    insert into booking_private.reservations (user_uid, doctor_id, starts_at, price, expires_at)
    values (patient_id, p_doctor_id, p_start, doctor.appoint_price,
      least(clock_timestamp() + interval '15 minutes', p_start at time zone 'Africa/Cairo'))
    returning * into hold;
  end if;
  return jsonb_build_object('reservation_id', hold.id, 'expires_at', hold.expires_at,
    'amount_minor', (hold.price::bigint + 250) * 100, 'currency', 'usd');
end;
$$;

create or replace function public.confirm_paid_booking(p_reservation_id uuid, p_payment_reference text,
  p_amount_minor bigint, p_currency text)
returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  hold booking_private.reservations%rowtype;
  booking_id bigint;
begin
  select * into strict hold from booking_private.reservations where id = p_reservation_id;
  perform pg_advisory_xact_lock(17409, hold.doctor_id);
  select * into strict hold from booking_private.reservations where id = p_reservation_id for update;
  if nullif(trim(p_payment_reference), '') is null
    or p_amount_minor is distinct from (hold.price::bigint + 250) * 100
    or p_currency is distinct from 'usd' then
    raise exception 'Payment details do not match reservation';
  end if;
  if hold.appointment_id is not null then
    if hold.payment_reference = p_payment_reference then return hold.appointment_id; end if;
    raise exception 'Reservation already paid';
  end if;
  if hold.expires_at <= clock_timestamp() then
    raise exception 'Reservation expired' using errcode = 'PBR01';
  end if;
  if exists (
    select 1 from public.appointments a
    where a.doctors_id = hold.doctor_id and a.status = 'pending'
      and a.start_time::timestamp < hold.starts_at + interval '30 minutes'
      and a.end_time::timestamp > hold.starts_at
  ) then raise exception 'This appointment slot is already booked'; end if;
  insert into public.appointments (user_uid, doctors_id, start_time, end_time, status, appoint_price)
  values (hold.user_uid, hold.doctor_id, to_char(hold.starts_at, 'YYYY-MM-DD HH24:MI'),
    to_char(hold.starts_at + interval '30 minutes', 'YYYY-MM-DD HH24:MI'), 'pending', hold.price::text)
  returning id into booking_id;
  update booking_private.reservations set appointment_id = booking_id,
    payment_reference = p_payment_reference where id = p_reservation_id;
  return booking_id;
end;
$$;

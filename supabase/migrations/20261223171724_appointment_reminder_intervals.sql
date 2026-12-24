alter table public.local_notifications
  add column reminder_lead_minutes integer not null default 30
  check (reminder_lead_minutes in (30, 240));

create unique index local_notifications_one_reminder_per_interval_idx
  on public.local_notifications (user_id, appointment_id, reminder_lead_minutes)
  where type = 'appointment_reminder' and appointment_id is not null;

drop index public.local_notifications_one_appointment_reminder_idx;

create policy "Users can delete own appointment reminders"
  on public.local_notifications
  for delete to authenticated
  using (user_id = (select auth.uid()) and type = 'appointment_reminder');

with ranked as (
  select n.id,
    row_number() over (
      partition by n.user_id, n.appointment_id
      order by
        abs(extract(epoch from n.created_at -
          ((a.start_time::timestamp - interval '30 minutes') at time zone 'Africa/Cairo'))) asc nulls last,
        n.created_at desc, n.id
    ) as position
  from public.local_notifications n
  left join public.appointments a on a.id = n.appointment_id
  where n.type = 'appointment_reminder' and n.appointment_id is not null
)
delete from public.local_notifications n
using ranked r
where n.id = r.id and r.position > 1;

create unique index local_notifications_one_appointment_reminder_idx
  on public.local_notifications (user_id, appointment_id)
  where type = 'appointment_reminder' and appointment_id is not null;

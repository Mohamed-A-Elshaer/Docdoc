revoke insert, update, delete on public.appointments from public, anon, authenticated;
grant update (status) on public.appointments to authenticated;

alter policy "Users can update their own profile" on public.appointments
  to authenticated
  using (user_uid = (select auth.uid()) and status = 'pending')
  with check (
    user_uid = (select auth.uid())
    and (
      status = 'cancelled'
      or (status = 'finished' and end_time::timestamp <= (now() at time zone 'Africa/Cairo'))
    )
  );

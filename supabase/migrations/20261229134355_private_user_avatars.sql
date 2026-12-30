insert into storage.buckets (id, name, public, allowed_mime_types)
values ('avatars', 'avatars', false, array['image/jpeg', 'image/png'])
on conflict (id) do update set public = false;

create policy "Read own avatar" on storage.objects
  for select to authenticated
  using (bucket_id = 'avatars' and name = (select auth.uid())::text || '/avatar.png');

create policy "Upload own avatar" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and name = (select auth.uid())::text || '/avatar.png');

create policy "Replace own avatar" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and name = (select auth.uid())::text || '/avatar.png')
  with check (bucket_id = 'avatars' and name = (select auth.uid())::text || '/avatar.png');

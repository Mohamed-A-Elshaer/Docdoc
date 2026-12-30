drop policy "Read own avatar" on storage.objects;

create policy "Authenticated users can read avatars" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'avatars'
    and name ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/avatar[.]png$'
  );


-- =====================================================================
-- Storage buckets for media (avatars, posts, stories, reels)
-- Run AFTER 0001_initial_schema.sql in the Supabase SQL Editor.
-- Buckets are PUBLIC-read so cached_network_image / video_player can
-- load them directly. Uploads are restricted to authenticated users,
-- each writing only inside a folder named after their own user id.
-- =====================================================================

insert into storage.buckets (id, name, public)
values
  ('avatars', 'avatars', true),
  ('posts',   'posts',   true),
  ('stories', 'stories', true),
  ('reels',   'reels',   true)
on conflict (id) do nothing;

-- Public read for all four media buckets
drop policy if exists "media public read" on storage.objects;
create policy "media public read" on storage.objects for select
  using (bucket_id in ('avatars','posts','stories','reels'));

-- Authenticated users may upload into <bucket>/<their-uid>/...
drop policy if exists "media owner insert" on storage.objects;
create policy "media owner insert" on storage.objects for insert to authenticated
  with check (
    bucket_id in ('avatars','posts','stories','reels')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- Authenticated users may update/delete their own objects
drop policy if exists "media owner update" on storage.objects;
create policy "media owner update" on storage.objects for update to authenticated
  using (
    bucket_id in ('avatars','posts','stories','reels')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "media owner delete" on storage.objects;
create policy "media owner delete" on storage.objects for delete to authenticated
  using (
    bucket_id in ('avatars','posts','stories','reels')
    and (storage.foldername(name))[1] = auth.uid()::text
  );

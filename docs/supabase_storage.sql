-- RenoManager, лабораторна №6: хмарне сховище фотографій у Supabase Storage.
-- Виконайте в Supabase: SQL Editor → New query → вставте → Run.

-- 1. Публічний bucket: до 5 МБ, лише зображення.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'renomanager-photos',
  'renomanager-photos',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 2. Політики доступу (Storage Policies) для навчального застосунку.
-- Увага: завантаження без автентифікації допустиме лише для навчальних цілей
-- (методичка дозволяє публічний bucket). Для реального застосунку політики
-- слід прив’язати до автентифікованого користувача.

drop policy if exists "renomanager public read" on storage.objects;
create policy "renomanager public read"
  on storage.objects for select
  to anon
  using (bucket_id = 'renomanager-photos');

drop policy if exists "renomanager anon upload" on storage.objects;
create policy "renomanager anon upload"
  on storage.objects for insert
  to anon
  with check (bucket_id = 'renomanager-photos');

drop policy if exists "renomanager anon delete" on storage.objects;
create policy "renomanager anon delete"
  on storage.objects for delete
  to anon
  using (bucket_id = 'renomanager-photos');

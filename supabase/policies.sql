-- Налаштування Supabase Storage для Job Search.
-- Виконати в Supabase: SQL Editor → New query → вставити → Run.

-- Публічний bucket: ліміт 5 МБ і лише дозволені типи файлів.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'job-files', 'job-files', true, 5242880,
  array[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'image/png',
    'image/jpeg'
  ]
)
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Користувачі входять через Firebase, а не Supabase, тому запити приходять
-- з роллю anon. Для навчального застосунку anon дозволено працювати лише з
-- bucket job-files і лише в папці users/.
-- УВАГА: у реальному продукті так робити не можна - потрібна перевірка
-- особи (Supabase Third-party Auth із токеном Firebase).

create policy "job-files: upload"
on storage.objects for insert to anon
with check (bucket_id = 'job-files' and (storage.foldername(name))[1] = 'users');

create policy "job-files: read"
on storage.objects for select to anon
using (bucket_id = 'job-files' and (storage.foldername(name))[1] = 'users');

create policy "job-files: delete"
on storage.objects for delete to anon
using (bucket_id = 'job-files' and (storage.foldername(name))[1] = 'users');

-- Optional image/video support for student achievements.
-- Existing text-only achievements remain unchanged.

begin;
alter table public.student_achievements add column if not exists media_path text;
alter table public.student_achievements add column if not exists media_type text;
do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname='student_achievements_media_type_check'
      and conrelid='public.student_achievements'::regclass
  ) then
    alter table public.student_achievements
      add constraint student_achievements_media_type_check
      check (media_type is null or media_type in ('image','video'));
  end if;
end $$;

insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('academy-achievements','academy-achievements',true,20971520,
       array['image/jpeg','image/png','image/webp','video/mp4','video/webm'])
on conflict(id) do update set public=true,file_size_limit=20971520,
allowed_mime_types=excluded.allowed_mime_types;

drop policy if exists "academy achievements public media read" on storage.objects;
create policy "academy achievements public media read"
on storage.objects for select to public
using (bucket_id='academy-achievements');
drop policy if exists "academy achievements admin upload" on storage.objects;
create policy "academy achievements admin upload"
on storage.objects for insert to authenticated
with check (bucket_id='academy-achievements' and private.is_academy_admin());
drop policy if exists "academy achievements admin update" on storage.objects;
create policy "academy achievements admin update"
on storage.objects for update to authenticated
using (bucket_id='academy-achievements' and private.is_academy_admin())
with check (bucket_id='academy-achievements' and private.is_academy_admin());
drop policy if exists "academy achievements admin delete" on storage.objects;
create policy "academy achievements admin delete"
on storage.objects for delete to authenticated
using (bucket_id='academy-achievements' and private.is_academy_admin());
commit;

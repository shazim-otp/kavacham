-- =====================================
-- AUTH + GOOGLE + STORAGE SETUP HELPERS
-- =====================================

-- 1) Auto-create profile row when new auth user is created
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.users (id, email, full_name, role, language)
  values (
    new.id,
    new.email,
    coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name', new.email),
    coalesce((new.raw_user_meta_data->>'role')::public.user_role, 'student'::public.user_role),
    coalesce(new.raw_user_meta_data->>'language', 'en')
  )
  on conflict (id) do update
  set
    email = excluded.email,
    full_name = excluded.full_name,
    role = excluded.role,
    language = excluded.language,
    updated_at = now();
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_auth_user();

-- 2) Storage bucket creation (run once)
insert into storage.buckets (id, name, public)
values
  ('complaints', 'complaints', false),
  ('teacher-documents', 'teacher-documents', false),
  ('profile-images', 'profile-images', false),
  ('admin-files', 'admin-files', false)
on conflict (id) do nothing;

-- 3) Storage RLS policies
-- Complaints bucket: owner and admin
create policy if not exists "complaints upload own"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'complaints'
  and (storage.foldername(name))[1] in (
    select c.id::text from public.complaints c where c.user_id = auth.uid()
  )
);

create policy if not exists "complaints read own_or_admin"
on storage.objects for select to authenticated
using (
  bucket_id = 'complaints'
  and (
    exists (
      select 1
      from public.complaint_media cm
      join public.complaints c on c.id = cm.complaint_id
      where cm.storage_path = name
      and (c.user_id = auth.uid() or public.is_admin(auth.uid()))
    )
  )
);

-- Teacher docs bucket: only owner upload/read + admin read
create policy if not exists "teacher docs upload self"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'teacher-documents'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy if not exists "teacher docs read self_or_admin"
on storage.objects for select to authenticated
using (
  bucket_id = 'teacher-documents'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or public.is_admin(auth.uid())
  )
);

-- Profile images: self upload/read + admin read
create policy if not exists "profile images upload self"
on storage.objects for insert to authenticated
with check (
  bucket_id = 'profile-images'
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy if not exists "profile images read self_or_admin"
on storage.objects for select to authenticated
using (
  bucket_id = 'profile-images'
  and (
    (storage.foldername(name))[1] = auth.uid()::text
    or public.is_admin(auth.uid())
  )
);

-- Admin files bucket: admin only
create policy if not exists "admin files admin full access"
on storage.objects for all to authenticated
using (bucket_id = 'admin-files' and public.is_admin(auth.uid()))
with check (bucket_id = 'admin-files' and public.is_admin(auth.uid()));

create extension if not exists "pgcrypto";
create type public.user_role as enum ('student','teacher','parent','admin');
create type public.complaint_type as enum ('society','teacher','student','teacher_student');
create type public.case_status as enum ('pending','ongoing','delayed','closed');
create type public.verification_status as enum ('pending','verified','rejected');

create table public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique not null,
  full_name text not null,
  role public.user_role not null default 'student',
  phone text, age int, city text, profile_image_path text, language text default 'en',
  created_at timestamptz default now(), updated_at timestamptz default now()
);
create table public.teachers (
  user_id uuid primary key references public.users(id) on delete cascade,
  school_name text, school_place text, employee_id text,
  verification_status public.verification_status default 'pending',
  verified_at timestamptz, rejected_reason text, created_at timestamptz default now(), updated_at timestamptz default now()
);
create table public.complaints (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users(id) on delete cascade,
  complaint_type public.complaint_type not null,
  full_name text not null, phone_number text not null, age int not null check(age between 5 and 120),
  address text, place text, city text, landmark text, class_name text, division text, school_name text, school_place text, teacher_name text, student_name text,
  description text not null, anonymous boolean default false, is_escalated boolean default false, escalation_reason text,
  created_at timestamptz default now(), updated_at timestamptz default now()
);
create table public.complaint_media (
  id uuid primary key default gen_random_uuid(),
  complaint_id uuid not null references public.complaints(id) on delete cascade,
  uploaded_by uuid default auth.uid() references public.users(id) on delete set null,
  media_type text not null, storage_path text not null, original_name text, size_bytes bigint check(size_bytes<=26214400),
  created_at timestamptz default now()
);
create table public.complaint_status (
  id bigserial primary key, complaint_id uuid not null references public.complaints(id) on delete cascade,
  status public.case_status not null, note text, changed_by uuid default auth.uid() references public.users(id) on delete set null, created_at timestamptz default now()
);
create table public.teacher_verification (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.users(id) on delete cascade,
  aadhaar_front_path text not null, aadhaar_back_path text not null, status public.verification_status default 'pending',
  reviewed_by uuid references public.users(id) on delete set null, review_note text, created_at timestamptz default now(), updated_at timestamptz default now()
);
create table public.admin_notes (
  id bigserial primary key, complaint_id uuid not null references public.complaints(id) on delete cascade,
  admin_id uuid not null references public.users(id) on delete cascade, note text not null, is_internal boolean default true, created_at timestamptz default now()
);
create table public.emergency_contacts (id bigserial primary key, title text not null, phone text not null, whatsapp text, map_url text, priority int default 1, active boolean default true, created_at timestamptz default now());
create table public.counsellors (id bigserial primary key, name text not null, specialization text, phone text, email text, city text, available_hours text, active boolean default true, created_at timestamptz default now());
create table public.notifications (id uuid primary key default gen_random_uuid(), user_id uuid not null references public.users(id) on delete cascade, title text not null, message text not null, kind text default 'info', read_at timestamptz, created_at timestamptz default now());
create table public.stress_relief_games (id bigserial primary key, title text not null, game_type text not null, config jsonb not null default '{}'::jsonb, active boolean default true, created_at timestamptz default now());
create table public.reports_history (id bigserial primary key, user_id uuid references public.users(id) on delete set null, complaint_id uuid references public.complaints(id) on delete set null, event_type text not null, payload jsonb default '{}'::jsonb, created_at timestamptz default now());
create table public.language_settings (user_id uuid primary key references public.users(id) on delete cascade, language text not null default 'en', created_at timestamptz default now(), updated_at timestamptz default now());
create table public.analytics_data (id bigserial primary key, metric_date date not null, city text, school_name text, complaint_count int default 0, pending_count int default 0, closed_count int default 0, metadata jsonb default '{}'::jsonb, created_at timestamptz default now(), unique(metric_date,city,school_name));

create or replace view public.complaint_status_view as
select c.*, coalesce((select cs.status from public.complaint_status cs where cs.complaint_id=c.id order by cs.created_at desc limit 1),'pending'::public.case_status) latest_status
from public.complaints c;

alter table public.users enable row level security;
alter table public.teachers enable row level security;
alter table public.complaints enable row level security;
alter table public.complaint_media enable row level security;
alter table public.complaint_status enable row level security;
alter table public.teacher_verification enable row level security;
alter table public.admin_notes enable row level security;
alter table public.emergency_contacts enable row level security;
alter table public.counsellors enable row level security;
alter table public.notifications enable row level security;
alter table public.stress_relief_games enable row level security;
alter table public.reports_history enable row level security;
alter table public.language_settings enable row level security;
alter table public.analytics_data enable row level security;

create or replace function public.is_admin(uid uuid) returns boolean language sql stable as $$ select exists(select 1 from public.users u where u.id=uid and u.role='admin'); $$;

create policy "users self read" on public.users for select using (id=auth.uid() or public.is_admin(auth.uid()));
create policy "users self insert" on public.users for insert with check (id=auth.uid());
create policy "users self update" on public.users for update using (id=auth.uid() or public.is_admin(auth.uid()));
create policy "teachers self all" on public.teachers for all using (user_id=auth.uid() or public.is_admin(auth.uid())) with check (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "complaint owner read" on public.complaints for select using (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "complaint owner insert" on public.complaints for insert with check (user_id=auth.uid());
create policy "complaint owner update" on public.complaints for update using (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "status read" on public.complaint_status for select using (exists(select 1 from public.complaints c where c.id=complaint_id and (c.user_id=auth.uid() or public.is_admin(auth.uid()))));
create policy "status insert" on public.complaint_status for insert with check (public.is_admin(auth.uid()) or exists(select 1 from public.complaints c where c.id=complaint_id and c.user_id=auth.uid()));
create policy "media read" on public.complaint_media for select using (exists(select 1 from public.complaints c where c.id=complaint_id and (c.user_id=auth.uid() or public.is_admin(auth.uid()))));
create policy "media insert" on public.complaint_media for insert with check (exists(select 1 from public.complaints c where c.id=complaint_id and c.user_id=auth.uid()));
create policy "verification read" on public.teacher_verification for select using (teacher_id=auth.uid() or public.is_admin(auth.uid()));
create policy "verification insert" on public.teacher_verification for insert with check (teacher_id=auth.uid());
create policy "verification update" on public.teacher_verification for update using (public.is_admin(auth.uid()));
create policy "admin notes read" on public.admin_notes for select using (public.is_admin(auth.uid()));
create policy "admin notes write" on public.admin_notes for all using (public.is_admin(auth.uid())) with check (public.is_admin(auth.uid()));
create policy "emergency read" on public.emergency_contacts for select using (true);
create policy "emergency write" on public.emergency_contacts for all using (public.is_admin(auth.uid())) with check (public.is_admin(auth.uid()));
create policy "counsellors read" on public.counsellors for select using (true);
create policy "counsellors write" on public.counsellors for all using (public.is_admin(auth.uid())) with check (public.is_admin(auth.uid()));
create policy "notifications own read" on public.notifications for select using (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "notifications own insert" on public.notifications for insert with check (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "notifications own update" on public.notifications for update using (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "history own read" on public.reports_history for select using (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "history own insert" on public.reports_history for insert with check (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "lang own all" on public.language_settings for all using (user_id=auth.uid() or public.is_admin(auth.uid())) with check (user_id=auth.uid() or public.is_admin(auth.uid()));
create policy "analytics admin read" on public.analytics_data for select using (public.is_admin(auth.uid()));
create policy "analytics admin write" on public.analytics_data for all using (public.is_admin(auth.uid())) with check (public.is_admin(auth.uid()));

insert into public.emergency_contacts(title,phone,whatsapp,map_url,priority) values
('Kerala Childline','1098','+911098','https://maps.google.com',1),
('Police Emergency','112',null,'https://maps.google.com',1),
('Women Helpline','181',null,'https://maps.google.com',1);
insert into public.counsellors(name,specialization,phone,city,available_hours) values
('Dr. Anjali Nair','Child Psychology','+91-9876543210','Thiruvananthapuram','9 AM - 5 PM'),
('Rahul Menon','School Counselling','+91-9895000011','Kochi','10 AM - 6 PM');

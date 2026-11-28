-- FSA RFID: exactly one IN and one OUT per student per India-local date.
alter table public.students add column if not exists rfid_uid text;
alter table public.students add column if not exists whatsapp_admission_consent boolean not null default false;
create unique index if not exists students_rfid_uid_unique on public.students(lower(rfid_uid)) where rfid_uid is not null and btrim(rfid_uid)<>'';
create table if not exists public.rfid_attendance(
 id uuid primary key default gen_random_uuid(),
 student_id uuid not null references public.students(id) on delete cascade,
 attendance_date date not null default (now() at time zone 'Asia/Kolkata')::date,
 scan_type text not null check(scan_type in('IN','OUT')),
 scanned_at timestamptz not null default now(),
 scan_method text not null default 'RFID' check(scan_method in('RFID','Manual')),
 scanned_by uuid not null references auth.users(id),
 unique(student_id,attendance_date,scan_type)
);
alter table public.rfid_attendance enable row level security;
drop policy if exists "admin read RFID attendance" on public.rfid_attendance;
create policy "admin read RFID attendance" on public.rfid_attendance for select to authenticated using(public.is_academy_admin());
drop policy if exists "admin manage RFID attendance" on public.rfid_attendance;
create policy "admin manage RFID attendance" on public.rfid_attendance for all to authenticated using(public.is_academy_admin()) with check(public.is_academy_admin());
grant select,insert,update,delete on public.rfid_attendance to authenticated;
create or replace function public.record_rfid_scan(p_card_value text,p_scan_method text default 'RFID')
returns jsonb language plpgsql security definer set search_path=public as $$
declare v_student public.students%rowtype; v_today date:=(now() at time zone 'Asia/Kolkata')::date; v_type text;
begin
 if not public.is_academy_admin() then raise exception 'Only an administrator can record RFID attendance.'; end if;
 if coalesce(btrim(p_card_value),'')='' then raise exception 'Scan a student code or RFID UID.'; end if;
 select * into v_student from public.students where active=true and (lower(student_code)=lower(btrim(p_card_value)) or lower(coalesce(rfid_uid,''))=lower(btrim(p_card_value))) limit 1 for update;
 if not found then raise exception 'Student code / RFID UID not found.'; end if;
 if exists(select 1 from public.rfid_attendance where student_id=v_student.id and attendance_date=v_today and scan_type='OUT') then
  raise exception 'Today IN and OUT are already recorded. Further scans are blocked.';
 elsif exists(select 1 from public.rfid_attendance where student_id=v_student.id and attendance_date=v_today and scan_type='IN') then v_type:='OUT';
 else v_type:='IN'; end if;
 insert into public.rfid_attendance(student_id,attendance_date,scan_type,scan_method,scanned_by)
 values(v_student.id,v_today,v_type,case when p_scan_method='Manual' then 'Manual' else 'RFID' end,auth.uid());
 return jsonb_build_object('success',true,'scan_type',v_type,'student_code',v_student.student_code,'student_name',v_student.full_name,'scanned_at',now(),'attendance_date',v_today);
end; $$;
revoke all on function public.record_rfid_scan(text,text) from public;
grant execute on function public.record_rfid_scan(text,text) to authenticated;

-- FSA security and reporting hardening.
-- Additive and non-destructive: does not delete or rewrite student, staff, fee, or attendance rows.

begin;

-- The trigger function is invoked by its trigger, not as a client RPC.
revoke all on function public.enforce_student_fee_payment_limit() from public, anon, authenticated;

-- Keep the internal admin predicate available only in the private schema.
-- RFID policies now call private.is_academy_admin().
drop policy if exists "admin manage RFID attendance" on public.rfid_attendance;
create policy "admin manage RFID attendance"
on public.rfid_attendance for all to authenticated
using (private.is_academy_admin())
with check (private.is_academy_admin());

drop policy if exists "admin read RFID attendance" on public.rfid_attendance;
create policy "admin read RFID attendance"
on public.rfid_attendance for select to authenticated
using (private.is_academy_admin());

revoke all on function public.is_academy_admin() from public, anon, authenticated;

-- RFID RPCs are authenticated-only; their function bodies still enforce admin role.
revoke all on function public.record_rfid_scan(text,text) from public, anon;
grant execute on function public.record_rfid_scan(text,text) to authenticated;
revoke all on function public.record_staff_rfid_scan(text,text) from public, anon;
grant execute on function public.record_staff_rfid_scan(text,text) to authenticated;

-- Cover foreign keys reported by the Supabase performance advisor.
create index if not exists fee_demo_payments_student_code_idx on public.fee_demo_payments(student_code);
create index if not exists fee_payments_recorded_by_idx on public.fee_payments(recorded_by);
create index if not exists gallery_photos_created_by_idx on public.gallery_photos(created_by);
create index if not exists rfid_attendance_scanned_by_idx on public.rfid_attendance(scanned_by);
create index if not exists rfid_attendance_events_scanned_by_idx on public.rfid_attendance_events(scanned_by);
create index if not exists rfid_card_assignments_assigned_by_idx on public.rfid_card_assignments(assigned_by);
create index if not exists staff_rfid_attendance_scanned_by_idx on public.staff_rfid_attendance(scanned_by);
create index if not exists staff_rfid_cards_assigned_by_idx on public.staff_rfid_cards(assigned_by);
create index if not exists student_fee_accounts_updated_by_idx on public.student_fee_accounts(updated_by);
create index if not exists website_content_updated_by_idx on public.website_content(updated_by);

commit;

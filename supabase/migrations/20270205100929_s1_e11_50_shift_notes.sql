-- s1_e11_50_shift_notes: a note from the staff member on call to the next one.
--
-- Story: S1-E11-50, shift notes (STAFF-7; staff redesign approved by Robert, 27 Nov 2026). At the
--   end of a shift, the person on call leaves up to 1,000 characters for the next person on the
--   Today page ("Waiting on the police for case 42; the school replied."); the next person sees
--   the latest note at the top of Today with who wrote it and when.
-- What it adds:
--   - staff_shift_notes: one row per note. Staff who can see the on-call rota (owners, admins,
--     moderators, support, and custom roles with that area) read and write them; only the writer
--     changes a note, and only within an hour of writing it; nobody deletes one, so the hand-over
--     can be trusted. Notes are kept 90 days (setting staff_shift_notes_keep_days), then the
--     nightly retention job removes them.
--   - latest_staff_shift_note(): the newest note with its writer's handle, for the Today page.
--   - purge_old_staff_records() gains a step for the notes.
-- Who calls it: src/features/staff/api/shiftNotes.ts (fetchLatestShiftNote, writeShiftNote,
--   editShiftNote) through hooks/useShiftNote.ts, from components/today/ShiftNoteBox.tsx.
-- Personal data: the writer's user ID, and whatever staff type. The box tells them never to name
--   the reporter of a safeguarding case; retention.md and the record of processing list it.

/* ---------- Settings ---------- */

insert into public.settings (key, value, is_public, description) values
  ('staff_shift_notes_keep_days', '90'::jsonb, false,
   'Days a shift note from one on-call staff member to the next is kept (S1-E11-50).');

/* ---------- The table ---------- */

create table public.staff_shift_notes (
  id uuid primary key default gen_random_uuid(),
  -- The writer; a new note is always the signed-in person's own (rule 15).
  user_id uuid not null default auth.uid() references public.profiles (id),
  body text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- The box allows 1,000 characters (S1-E11-50 criterion 1); a blank note says nothing.
  constraint staff_shift_notes_body_length check (
    char_length(btrim(body)) between 1 and 1000
  )
);

comment on table public.staff_shift_notes is
  'kind: staff. A note from the staff member on call to the next one, shown on Today; kept 90 days (S1-E11-50).';

-- The Today page reads the newest note first.
create index staff_shift_notes_created_at_idx on public.staff_shift_notes (created_at desc);
-- The retention job and the profile foreign key look up by writer.
create index staff_shift_notes_user_id_idx on public.staff_shift_notes (user_id);

/**
 * keep_staff_shift_note_times: sets a note's times on the server and keeps its writer.
 *
 * Inputs: the row being written. Returns: it with created_at fixed at the moment of writing (so a
 *   client can't stretch the one-hour edit window by sending a later time), updated_at at now, and
 *   on a change the old writer and creation time kept.
 * Errors: none.
 * Where it fits: the before-insert and before-update trigger on staff_shift_notes.
 */
create function public.keep_staff_shift_note_times()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- Step 1: only a signed-in person's writes are held; the table's owner (the database tests,
  -- which back-date notes) may set the times.
  if current_user in ('authenticated', 'anon') then
    -- Step 2: a change never moves the note to another writer or another moment.
    if tg_op = 'UPDATE' then
      new.user_id := old.user_id;
      new.created_at := old.created_at;
    -- Step 3: a new note is written now.
    else
      new.created_at := now();
    end if;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger staff_shift_notes_times
before insert or update on public.staff_shift_notes
for each row execute function public.keep_staff_shift_note_times();

/* ---------- Row-level security ---------- */

alter table public.staff_shift_notes enable row level security;

-- Who: staff in a staff session who can see the on-call rota. Why: the note is the hand-over
-- between the people who cover removal orders, so everyone on the rota reads it, and nobody else.
create policy "rota staff read shift notes"
on public.staff_shift_notes for select
to authenticated
using (public.staff_may('on_call_rota', 'view'));

-- Who: the same staff, writing as themselves. Why: a note always names its real writer.
create policy "rota staff write their own shift notes"
on public.staff_shift_notes for insert
to authenticated
with check (
  public.staff_may('on_call_rota', 'view')
  and user_id = (select auth.uid())
);

-- Who: the writer, for an hour after writing. Why: a typo can be fixed straight away, but a note
-- the next person may already have read can't be changed later (S1-E11-50 criterion 3).
create policy "writers fix their shift note within an hour"
on public.staff_shift_notes for update
to authenticated
using (
  public.staff_may('on_call_rota', 'view')
  and user_id = (select auth.uid())
  and created_at > now() - interval '1 hour'
)
with check (
  public.staff_may('on_call_rota', 'view')
  and user_id = (select auth.uid())
  and created_at > now() - interval '1 hour'
);

-- No delete policy and no delete grant: nobody removes a note; the retention job does after 90
-- days. The trigger above keeps the writer and the time of writing as they were.
grant select, insert, update on public.staff_shift_notes to authenticated;

/* ---------- The newest note ---------- */

/**
 * latest_staff_shift_note: the newest shift note with who wrote it, for the top of Today.
 *
 * Inputs: none; the caller is the signed-in staff member.
 * Returns: one row (id, body, created_at, updated_at, writer_handle, is_mine, can_edit), or none
 *   when there is no note yet or the caller may not see the rota.
 * Errors: none; a caller without the rota simply gets no row.
 * Where it fits: useShiftNote on the Today page. It runs as its owner only to read the writer's
 *   handle; which note it may return is the same rule as the select policy.
 */
create function public.latest_staff_shift_note()
returns table (
  id uuid,
  body text,
  created_at timestamptz,
  updated_at timestamptz,
  writer_handle text,
  is_mine boolean,
  can_edit boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select notes.id, notes.body, notes.created_at, notes.updated_at, profiles.handle,
    notes.user_id = (select auth.uid()),
    notes.user_id = (select auth.uid()) and notes.created_at > now() - interval '1 hour'
  from public.staff_shift_notes as notes
  join public.profiles on profiles.id = notes.user_id
  -- Only staff who may see the rota get a note, as in the select policy.
  where public.staff_may('on_call_rota', 'view')
  order by notes.created_at desc
  limit 1;
$$;

revoke execute on function public.latest_staff_shift_note() from public, anon;
grant execute on function public.latest_staff_shift_note() to authenticated;

/* ---------- Retention ---------- */

/**
 * purge_old_staff_records: the nightly retention job's staff step (S1-E13-04), now with shift
 * notes as step 6.
 *
 * Inputs: none. Returns: how many rows it deleted. Errors: none.
 * Where it fits: run-retention-jobs (pg_cron), every night.
 */
create or replace function public.purge_old_staff_records()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  step_count integer;
  deleted_count integer := 0;
begin
  -- Step 1: invites, counted from when they stopped working (revoked or expired).
  delete from public.invites
  where coalesce(invites.revoked_at, invites.expires_at)
        < now() - make_interval(days => public.keep_setting('invites_keep_days', 90));
  get diagnostics step_count = row_count;
  deleted_count := deleted_count + step_count;
  -- Step 2: on-call shifts, from when the shift ended.
  delete from public.on_call_rota
  where on_call_rota.ends_at < now() - make_interval(days => public.keep_setting('on_call_rota_keep_days', 365));
  get diagnostics step_count = row_count;
  deleted_count := deleted_count + step_count;
  -- Step 3: moderator mail, from the last message or change; its messages and notices go with it.
  delete from public.moderator_mail_threads
  where greatest(moderator_mail_threads.last_message_at, moderator_mail_threads.updated_at)
        < now() - make_interval(days => public.keep_setting('moderator_mail_keep_days', 365));
  get diagnostics step_count = row_count;
  deleted_count := deleted_count + step_count;
  -- Step 4: monthly safety contact checks, from the month they were for.
  delete from public.safety_contact_checks
  where safety_contact_checks.check_month
        < now() - make_interval(years => public.keep_setting('safety_contact_checks_keep_years', 2));
  get diagnostics step_count = row_count;
  deleted_count := deleted_count + step_count;
  -- Step 5: compliance log entries, from when they were done; an open one is always kept.
  delete from public.compliance_log_entries
  where compliance_log_entries.completed_at
        < now() - make_interval(years => public.keep_setting('compliance_log_keep_years', 5));
  get diagnostics step_count = row_count;
  deleted_count := deleted_count + step_count;
  -- Step 6: shift notes, 90 days after they were written (S1-E11-50).
  delete from public.staff_shift_notes
  where staff_shift_notes.created_at
        < now() - make_interval(days => public.keep_setting('staff_shift_notes_keep_days', 90));
  get diagnostics step_count = row_count;
  return deleted_count + step_count;
end;
$$;

comment on function public.purge_old_staff_records() is
  'Job: deletes old invites, on-call shifts, moderator mail, safety contact checks, compliance log entries and shift notes (S1-E13-04, S1-E11-50).';

-- S1-E11-42: pinned pages and recent records (STAFF-1; staff redesign approved by Robert,
-- 27 Nov 2026).
--
-- What it adds:
--   - staff_preferences: one row per staff account with the pages they pinned to the top of the
--     side menu (at most 6) and the last 8 records they opened (an account, a case, a story, a
--     support ticket, a data request, a moderator mail thread). A recent record holds only its
--     kind, its ID and when it was opened, never its content (criterion 4).
--   - remember_staff_record(): adds one opened record to the caller's recent list, newest first.
--   - purge_old_staff_recent_records(): forgets recent records older than 30 days, run nightly by
--     run_retention_jobs() (the story's legal note; docs/retention.md).
-- Who calls it: src/features/staff/api/staffPreferences.ts (the pins in the side menu and the Pin
--   button, and the record each record page opens). S1-E11-43's search box shows the recent list.
-- Download my data: listed in data_export_held_tables() as left out, with the reason.
-- Rules: RLS on with explicit policies (CLAUDE.md rule 1): a staff member reads and writes only
--   their own row, in a staff session; the kind is "staff" (staff working data), so the user ID
--   is the staff member's own. No personal data about anyone else: a recent record's ID points at
--   a record the server checks again when it is opened.

/**
 * pinned_staff_pages_are_valid: whether a list of pinned pages holds only staff addresses.
 *
 * Inputs: the pinned addresses.
 * Returns: true when every address starts with /staff/ and uses only lower-case letters, digits,
 *   hyphens and slashes, at most 120 characters each, with no address twice.
 * Errors: none.
 * Where it fits: the check on staff_preferences.pinned_pages, so a pin can never hold a link to
 *   another site or a query string.
 */
create function public.pinned_staff_pages_are_valid(pinned text[])
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(bool_and(pin ~ '^/staff/[a-z0-9/-]{1,113}$'), true)
    and count(*) = count(distinct pin)
  from unnest(pinned) as pin;
$$;
comment on function public.pinned_staff_pages_are_valid(text[]) is
  'Internal: true when every pinned page is a plain staff address, each once (S1-E11-42).';

/**
 * recent_staff_records_are_valid: whether a recent list has the shape remember_staff_record()
 * writes.
 *
 * Inputs: the list.
 * Returns: true for a JSON array of at most 8 objects, each with a known kind, an ID of at most
 *   64 characters and an opened time.
 * Errors: none.
 * Where it fits: the check on staff_preferences.recent_records.
 */
create function public.recent_staff_records_are_valid(records jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(records) = 'array'
    and jsonb_array_length(records) <= 8
    and coalesce((
      select bool_and(
        jsonb_typeof(entry) = 'object'
        and entry ->> 'kind' in ('account', 'case', 'story', 'ticket', 'data_request', 'mail')
        and length(coalesce(entry ->> 'id', '')) between 1 and 64
        and jsonb_typeof(entry -> 'at') = 'string')
      from jsonb_array_elements(records) as entry), true);
$$;
comment on function public.recent_staff_records_are_valid(jsonb) is
  'Internal: true when a recent records list has the shape remember_staff_record() writes (S1-E11-42).';

create table public.staff_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  pinned_pages text[] not null default '{}',
  recent_records jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Criterion 1: at most 6 pins, each a staff page.
  constraint staff_preferences_six_pins check (cardinality(pinned_pages) <= 6),
  constraint staff_preferences_pins_are_staff_pages
    check (public.pinned_staff_pages_are_valid(pinned_pages)),
  -- Criterion 3 and 4: the last 8 records, kind and ID only.
  constraint staff_preferences_recent_shape
    check (public.recent_staff_records_are_valid(recent_records))
);
comment on table public.staff_preferences is
  'kind: staff. One staff member''s side menu pins (at most 6) and the last 8 records they opened, kind and ID only; recent records are forgotten after 30 days (S1-E11-42).';

create trigger staff_preferences_set_updated_at
  before update on public.staff_preferences
  for each row execute function public.set_updated_at();
create trigger staff_preferences_keep_user_id
  before update on public.staff_preferences
  for each row execute function public.refuse_user_id_change('user_id');

alter table public.staff_preferences enable row level security;

create policy staff_preferences_select_own on public.staff_preferences
  for select to authenticated
  using (user_id = (select auth.uid()) and (select public.is_staff()) and (select public.is_staff_session()));
comment on policy staff_preferences_select_own on public.staff_preferences is
  'Allows a staff member in a staff session to read only their own pins and recent records (S1-E11-42).';

create policy staff_preferences_insert_own on public.staff_preferences
  for insert to authenticated
  with check (user_id = (select auth.uid()) and (select public.is_staff()) and (select public.is_staff_session()));
comment on policy staff_preferences_insert_own on public.staff_preferences is
  'Allows a staff member in a staff session to start their own row, never someone else''s (S1-E11-42).';

create policy staff_preferences_update_own on public.staff_preferences
  for update to authenticated
  using (user_id = (select auth.uid()) and (select public.is_staff()) and (select public.is_staff_session()))
  with check (user_id = (select auth.uid()) and (select public.is_staff()) and (select public.is_staff_session()));
comment on policy staff_preferences_update_own on public.staff_preferences is
  'Allows a staff member in a staff session to change only their own pins and recent records (S1-E11-42).';

-- Exactly what the policies need: no delete (a row is emptied, not removed), never TRUNCATE,
-- REFERENCES or TRIGGER (CLAUDE.md, Table grants).
grant select, insert, update on public.staff_preferences to authenticated;

/**
 * remember_staff_record: puts one opened record at the top of the caller's recent list.
 *
 * Inputs: record_kind (account, case, story, ticket, data_request or mail) and record_id (the ID
 *   or reference in the record page's address, at most 64 characters).
 * Returns: nothing.
 * Errors: check_violation (23514) for an unknown kind or an empty or long ID; RLS refuses anyone
 *   who isn't staff in a staff session (insufficient_privilege, 42501).
 * Where it fits: every staff record page calls it once when it opens, through the side menu's
 *   address watcher (useRememberStaffRecord); S1-E11-43 lists the result under Recent.
 * Security invoker: the caller's own RLS policies decide, so it can only ever touch their row.
 */
create function public.remember_staff_record(record_kind text, record_id text)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
declare
  opened jsonb := jsonb_build_object('kind', record_kind, 'id', record_id, 'at', now());
begin
  -- Step 1: only staff in a staff session keep a recent list (the policies say so too, but a
  -- plain refusal is clearer than an empty update).
  if not (public.is_staff() and public.is_staff_session()) then
    raise exception 'Only staff in a staff session keep recent records.'
      using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: start the caller's row if this is their first record or pin.
  insert into public.staff_preferences (user_id, recent_records)
  values ((select auth.uid()), jsonb_build_array(opened))
  on conflict (user_id) do update
    -- Step 3: the new record first, the same record further down dropped, 8 at most.
    set recent_records = (
      select coalesce(jsonb_agg(entry order by position), '[]'::jsonb)
      from (
        select entry, position
        from jsonb_array_elements(jsonb_build_array(opened) || staff_preferences.recent_records)
          with ordinality as listed (entry, position)
        where position = 1
          or not (entry ->> 'kind' = record_kind and entry ->> 'id' = record_id)
        order by position
        limit 8
      ) as kept);
end;
$$;
comment on function public.remember_staff_record(text, text) is
  'Staff: puts an opened record (kind and ID only) at the top of the caller''s recent list, 8 at most (S1-E11-42).';
revoke all on function public.remember_staff_record(text, text) from public;
grant execute on function public.remember_staff_record(text, text) to authenticated;

/**
 * purge_old_staff_recent_records: forgets recent records opened more than 30 days ago.
 *
 * Inputs: none.
 * Returns: how many records were forgotten.
 * Errors: none.
 * Where it fits: the nightly run_retention_jobs() (docs/retention.md: staff working data, kept
 *   30 days; S1-E11-42 legal note).
 */
create function public.purge_old_staff_recent_records()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  forgotten integer := 0;
begin
  -- Step 1: count what is about to go, for the retention log.
  select coalesce(sum(jsonb_array_length(preferences.recent_records) - (
      select count(*) from jsonb_array_elements(preferences.recent_records) as entry
      where (entry ->> 'at')::timestamptz >= now() - interval '30 days')), 0)
    into forgotten
  from public.staff_preferences as preferences;
  -- Step 2: keep only the records from the last 30 days, in their order.
  update public.staff_preferences
  set recent_records = (
    select coalesce(jsonb_agg(entry order by position), '[]'::jsonb)
    from jsonb_array_elements(staff_preferences.recent_records) with ordinality as listed (entry, position)
    where (entry ->> 'at')::timestamptz >= now() - interval '30 days')
  where exists (
    select 1 from jsonb_array_elements(staff_preferences.recent_records) as entry
    where (entry ->> 'at')::timestamptz < now() - interval '30 days');
  return forgotten;
end;
$$;
comment on function public.purge_old_staff_recent_records() is
  'Job: forgets staff recent records older than 30 days; run by run_retention_jobs() (S1-E11-42).';
revoke all on function public.purge_old_staff_recent_records() from public, anon, authenticated;

/**
 * run_retention_jobs: as in S1-E13-04 and the stories after it, plus
 * purge_old_staff_recent_records (S1-E11-42).
 *
 * Inputs: none.
 * Returns: how many rows all the clean-ups removed.
 * Errors: none of its own; a failing clean-up stops the run so the failure is seen.
 * Where it fits: the nightly pg_cron job run-retention-jobs.
 */
create or replace function public.run_retention_jobs()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  job_name text;
  removed_count integer;
  total_removed integer := 0;
begin
  -- Accounts first, so their exports and pictures are caught by the purges after them.
  foreach job_name in array array[
    'purge_unconfirmed_accounts', 'purge_expired_exports', 'purge_deleted_pictures',
    'purge_old_staff_records', 'purge_old_audit_log', 'fold_old_daily_totals',
    'purge_abuse_image_evidence', 'blank_old_scrambled_ips',
    'purge_old_reading_minutes', 'purge_class_certificate_names', 'purge_class_points',
    'purge_old_staff_recent_records']
  loop
    execute format('select public.%I()', job_name) into removed_count;
    perform public.record_retention_run(job_name, removed_count);
    total_removed := total_removed + removed_count;
  end loop;
  return total_removed;
end;
$$;

/**
 * data_export_held_tables: redefined in full with staff_preferences added (S1-E11-42). Its rows
 * are a staff member's own side menu pins and the kind and ID of the last 8 records they opened:
 * working data of the job, forgotten after 30 days, so it is left out of the automatic file.
 * Everything else is as migration 20270205100906 left it.
 */
create or replace function public.data_export_held_tables()
returns table (table_name text, is_included boolean, why_left_out text)
language sql
immutable
set search_path = ''
as $$
  values
    ('abuse_image_evidence', false, 'evidence kept for the police about a suspected child abuse image; handing it out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('account_staff_notes', false, 'staff notes can name other people (a reporter, a linked account) or a safeguarding concern, so they are not in the automatic file; when the person asks for their data, staff copy the notes in by hand after taking out other people''s details (GDPR art. 15(4) and art. 23; lawyer to check)'),
    ('audit_log', false, 'the record of what staff did; the changes it records about the person are in the groups below'),
    ('brand_assets', false, 'user_id is the staff member who chose a logo, not data about their account'),
    ('case_account_links', false, 'a moderator''s note that two accounts may be one person, kept to spot banned accounts coming back; telling the person would defeat it (GDPR art. 23; lawyer to check)'),
    ('case_actions', false, 'user_id is the staff member who decided; the decisions reach the person as statements of reasons, which are included'),
    ('cases', false, 'open moderation cases; decisions reach the person as statements of reasons, which are included, and an open case may be held back while it is looked into (GDPR art. 23; lawyer to check)'),
    ('compliance_log_entries', false, 'user_id is the staff member who logged an authority order, not data about their account'),
    ('copied_work_notes', true, null),
    ('data_requests', true, null),
    ('featured_picks', false, 'user_id is the staff member who picked a story for Featured this week, not data about their account; the writer is told by a notification, which is in their export'),
    ('guide_reviews', false, 'user_id is the staff member who asked for a guide''s review, not data about their account; the guide itself is staff-written site copy'),
    ('interface_text_overrides', false, 'user_id is the admin who edited interface text, not data about their account'),
    ('list_page_backgrounds', false, 'user_id is the admin who chose a genre or tag page background, not data about their account'),
    ('list_page_lines', false, 'user_id is the admin who wrote the line under a genre or tag page''s title, not data about their account'),
    ('moderated_items', true, null),
    ('on_call_rota', true, null),
    ('profile_staff_changes', false, 'each change staff made to the member''s details reaches them as a notification naming the detail and quoting the reason, which is in their export; the record itself also holds the staff member''s user ID and the old value, which the audit log keeps too'),
    ('removed_passages', false, 'the exact words staff removed, which may be someone else''s personal data removed to protect them; the removal itself is in story_revisions'),
    ('safeguarding_referrals', false, 'referrals to the police or a prosecutor; handing them out could harm an investigation (GDPR art. 23; lawyer to check)'),
    ('sanctions', true, null),
    ('sign_up_ips', true, null),
    ('staff_custom_role_areas', false, 'user_id is the admin who set an area in a custom role, not data about their account'),
    ('staff_custom_role_holders', true, null),
    ('staff_custom_roles', false, 'user_id is the admin who made the custom role; the roles someone holds are in staff_custom_role_holders'),
    ('staff_interns', true, null),
    ('staff_permissions', true, null),
    ('staff_preferences', false, 'a staff member''s own side menu pins and the kind and ID of the last records they opened: working data of the job, never another person''s details, forgotten after 30 days (S1-E11-42); staff copy it in by hand if the person asks'),
    ('staff_roles', true, null),
    ('story_restrictions', true, null),
    ('story_revisions', true, null),
    ('writer_follow_picks', false, 'user_id is the admin who put a writer in To follow this week, not data about their account; the writer''s place in the list is shown publicly on the Read page');
$$;

comment on function public.data_export_held_tables() is
  'Internal: every staff table with a user_id and whether Download my data''s "held_about_you" includes it, or why not (QA-7, LOGS-1a, LOOK-4a, S1-E11-33, S1-E11-42, user stories 1.4, 1.6 and 1.9; GDPR art. 15).';
revoke execute on function public.data_export_held_tables() from public, anon, authenticated;

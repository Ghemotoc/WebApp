-- s1_e11_48_record_sections: which folding sections of a record page each staff member keeps open.
--
-- Story: S1-E11-48, record pages with folding sections (STAFF-6; staff redesign approved by
--   Robert, 27 Nov 2026): an account, case, story, data request, ticket, mail thread, contest or
--   campaign page shows its title and state, a sticky "What you can do" box on the right and
--   folding sections on the left. Which sections are open is remembered per person and per kind
--   of record, so a moderator who always closes "Account history" finds it closed on every case.
-- What it adds: staff_preferences.record_sections, an object of record kinds, each an object of
--   section names set to true (open) or false (closed); a section with no entry takes the page's
--   default. A check keeps the shape small and known. The row's existing policies (S1-E11-42)
--   already let a staff member read and change only their own row in a staff session, so no new
--   policy is needed; the table's grants already cover the new column.
-- Who calls it: src/features/staff/api/staffPreferences.ts (fetchRecordSections,
--   saveRecordSections), through hooks/useRecordSections.ts, from every RecordPage.
-- No personal data: which parts of a page one staff member likes to see.

/**
 * record_sections_are_valid: whether a remembered set of open sections has the shape the record
 * pages write.
 *
 * Inputs: the object.
 * Returns: true for a JSON object whose keys are known record kinds, each holding an object of at
 *   most 20 section names (1 to 40 lower-case letters, digits or underscores) set to true or false.
 * Errors: none.
 * Where it fits: the check on staff_preferences.record_sections, so a bad client can't grow the
 *   row or store anything but open and closed.
 */
create function public.record_sections_are_valid(sections jsonb)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select jsonb_typeof(sections) = 'object'
    and coalesce((
      select bool_and(
        -- Step 1: each key is a kind of record page (story S1-E11-48's list).
        kind.key in ('account', 'case', 'story', 'data_request', 'ticket', 'mail', 'contest',
          'campaign')
        -- Step 2: each kind holds an object; CASE makes sure the object steps below never run on
        -- anything else (SQL doesn't promise to stop an AND early).
        and case when jsonb_typeof(kind.value) <> 'object' then false else
          -- Step 3: a page has a handful of sections; 20 leaves room without letting it grow.
          (select count(*) from jsonb_object_keys(kind.value)) <= 20
          -- Step 4: each section name is short and plain, and each value is open or closed.
          and coalesce((
            select bool_and(section.key ~ '^[a-z0-9_]{1,40}$'
              and jsonb_typeof(section.value) = 'boolean')
            from jsonb_each(kind.value) as section), true)
        end)
      from jsonb_each(sections) as kind), true);
$$;
comment on function public.record_sections_are_valid(jsonb) is
  'Internal: true when a remembered set of open record page sections has the shape the staff record pages write (S1-E11-48).';

alter table public.staff_preferences
  add column record_sections jsonb not null default '{}'::jsonb,
  add constraint staff_preferences_record_sections_shape
    check (public.record_sections_are_valid(record_sections));

comment on column public.staff_preferences.record_sections is
  'Which folding sections of each kind of record page this staff member keeps open: {kind: {section: true|false}}; a missing section takes the page''s default (S1-E11-48).';

comment on table public.staff_preferences is
  'kind: staff. One staff member''s side menu pins (at most 6), the last 8 records they opened, kind and ID only (recent records are forgotten after 30 days, S1-E11-42), whether the queue''s keyboard keys are on (S1-E11-46) and which record page sections they keep open (S1-E11-48).';

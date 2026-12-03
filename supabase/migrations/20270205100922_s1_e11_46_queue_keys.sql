-- s1_e11_46_queue_keys: a per-person switch for the work queue's keyboard keys.
--
-- Story: S1-E11-46, queue keys (STAFF-5; staff redesign approved by Robert, 27 Nov 2026): J and K
--   move through the rows, Enter opens one, C claims with "Claimed. Undo", N jumps to the next
--   unclaimed case by deadline and ? lists the keys. WCAG 2.1.4 (character key shortcuts): a
--   single-letter key must be possible to turn off, so each staff member has a setting.
-- What it adds: staff_preferences.queue_keys_on, true by default. The row's existing policies
--   (S1-E11-42) already let a staff member read and change only their own row in a staff
--   session, so no new policy is needed; the table's grants already cover the new column.
-- Who calls it: src/features/staff/api/staffPreferences.ts (fetchQueueKeysOn, saveQueueKeysOn),
--   through hooks/useQueueKeysSetting.ts, from the keys dialog on the Report queue.
-- No personal data: a yes or no about how one staff member likes to work.

alter table public.staff_preferences
  add column queue_keys_on boolean not null default true;

comment on column public.staff_preferences.queue_keys_on is
  'Whether the work queue''s one-letter keys (J, K, C, N, ?) are on for this staff member; WCAG 2.1.4 asks for a way to turn them off (S1-E11-46).';

comment on table public.staff_preferences is
  'kind: staff. One staff member''s side menu pins (at most 6), the last 8 records they opened, kind and ID only (recent records are forgotten after 30 days, S1-E11-42), and whether the queue''s keyboard keys are on (S1-E11-46).';

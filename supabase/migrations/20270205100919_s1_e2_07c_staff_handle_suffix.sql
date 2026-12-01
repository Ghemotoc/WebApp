-- S1-E2-07c: the ending every staff username has (Robert, 1 Dec 2026, 10:28 UTC: first name plus
-- this, for example robert_ghemotoc), which no member username may have (10:29 UTC).
--
-- What it adds: the setting staff_handle_suffix, read by staff_handle_for() and
--   ends_with_staff_suffix() (…_s1_e2_07c_staff_accounts.sql).
-- Why a file of its own: CLAUDE.md, "Names and domains are settings": a brand value lives in one
--   place the back end reads, and scripts/find-hard-coded-brand-values.ts allows it only in the
--   files it lists. Renaming the product changes this row, nothing else.
insert into public.settings (key, value, is_public, description)
values ('staff_handle_suffix', '"_ghemotoc"'::jsonb, true,
  'The ending every staff username has (first name plus this) and no member username may have (S1-E2-07c).')
on conflict (key) do nothing;

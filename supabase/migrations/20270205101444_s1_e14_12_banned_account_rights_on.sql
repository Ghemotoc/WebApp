-- S1-E14-12: the rights of a banned person go on, on the same day as the texts that promise them.
--
-- Decision: LEGAL, PRIVACY and SAFETY threads, 23 Dec 2026, 21:07 to 21:15 UTC, under Robert's
--   answers of 23 Dec 2026, 06:42 to 06:52 UTC. The switch never goes on before Terms 1.1 and Privacy
--   notice 1.4, which the migration just before this one publishes.
-- What it changes: one row, the banned_account_rights flag, from off to on. The trigger of S1-E13-12
--   keeps the moment in the setting banned_account_rights_since, and the time limits count from it.
-- What that opens (S1-E13-10 to S1-E13-13, S1-E2-32): the email about a ban carries a link to a copy of
--   the person's data, people banned earlier get the link the night after, staff see the copies that
--   wait for a check, and a doubted date of birth can close an account.
-- What it does not do: delete anything. The setting banned_content_deletion stays count_only, so the
--   nightly job only counts until the founder has seen the number.
-- No table, policy, grant or new personal data. Staff can switch it off again in Settings.
-- Tests: supabase/tests/database/626-legal-terms-1-1-privacy-1-4.test.sql (the switch and the setting);
--   623, 624, 625, 637, 638 and 639 test what is behind the switch.
update public.feature_flags
set is_enabled = true, updated_at = now()
where key = 'banned_account_rights';

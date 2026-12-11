-- SWITCH-OVER: the new look goes live with the date-of-birth rules and Terms, Privacy and
-- Community guidelines 1.0 (migration 20270205101046, published just before this one).
--
-- Decisions:
--   - Robert, 9 Dec 2026 (project chat): every member gives a full date of birth (DOB-1).
--   - Robert, 10 Dec 2026, 10:20 UTC (LEGAL decision cards): outside the UK, Australia and Brazil,
--     under-18s join from the minimum age in their country on their date of birth alone, with the
--     parent or guardian step below the country's age of digital consent; sign-up from the UK,
--     Australia and Brazil stays closed until Didit is live. So, in this release: adults_only off,
--     parental_consent on, date_of_birth_rules on, didit_live stays off.
--   - Robert, 11 Dec 2026, 21:34 UTC (decision card in the WEB builder thread): the switch-over goes
--     live overnight once every check and the QA run are green, legal 1.0 in the same release.
-- What it does: flips three switches. Nothing else changes; every rule that reads them was built
--   and tested with them on (DOB-1, DOB-1b, DIDIT-1a, DIDIT-1b, S1-E2-03).
-- What it doesn't do: didit_live stays off until Robert has signed Didit's data processing
--   agreement and pasted its keys into Cloudflare; the age_check_countries (GB, AU, BR) stay
--   closed until then.
-- Who reads the switches: is_feature_enabled() in account_state(), the sign-up outcome functions,
--   needs_country_consent(); get_client_config() for the screens (sign-up, Finish account).
-- Personal data: none new.

update public.feature_flags
set is_enabled = true, updated_at = now()
where key in ('date_of_birth_rules', 'parental_consent');

update public.feature_flags
set is_enabled = false, updated_at = now()
where key = 'adults_only';

-- DIDIT-LIVE: the Didit age check goes live, so sign-up opens in the UK, Australia and Brazil.
--
-- Decisions:
--   - Robert, 11 Dec 2026, 11:18 to 11:34 UTC: in the age_check_countries (GB, AU, BR) Didit's
--     face age estimation tests whether the typed date of birth is believable (DIDIT-1, ADR 0010).
--   - Robert, 12 Dec 2026, 11:58 UTC: Didit goes live without the lawyer's answer, because there
--     is no budget for a lawyer yet.
-- What had to be true first (all done before this file merged):
--   - Terms and Privacy notice 1.3 name Didit (migration 20270205101106, LEGAL, 12 Dec 2026);
--   - Didit's data processing agreement confirmed (Robert, 12 Dec 2026, 14:54 UTC) and the
--     application's data in the EU (LEGAL checked: data_location eu);
--   - our server deletes each session at Didit once its result is stored (DIDIT-DELETE, #854) and
--     Didit's console retention is at its minimum (one month);
--   - Cloudflare has AGE_CHECK_SERVICE=didit and the Didit keys and workflows, Didit sends its
--     webhook to /api/age-check/webhook (status.updated only), and the Vault holds
--     age_check_secret (set up with Robert, 12 Dec 2026, 15:59 UTC; checked through the
--     Cloudflare API: names only, never values).
-- What it does: flips one switch. Every rule that reads it was built and tested with it on
-- (DOB-1, DIDIT-1a, DIDIT-1b; pgTAP 486 and 501).
-- Who reads it: is_age_check_country_closed() in the sign-up outcome functions; get_client_config()
--   for the sign-up form (useAgeCheckCountries), which then says the check follows.
-- Personal data: none new here (the age check result, its date and its method were already kept).

update public.feature_flags
set is_enabled = true, updated_at = now()
where key = 'didit_live';

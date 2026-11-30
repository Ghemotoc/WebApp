/*
 * Migration: the "Tell me when you open here" list is deleted (MARKETS-3c; Robert, 30 Nov 2026,
 * 19:55 UTC, BUGS thread: "Delete the list, no email" on "What should happen to people already on
 * the 'tell me when you open' list?").
 *
 * Why: sign-up is open from every country since 30 Nov 2026 (MARKETS-3), so no country is waiting
 * to open and the list (bundle G5, part a; …_g5a_opening_list.sql) has nothing left to do. Its
 * page and form went in MARKETS-3b. Nobody on it is emailed: the addresses are deleted with the
 * table.
 *
 * What it removes, in this order:
 * 1. the two pg_cron jobs (the opening email worker and the nightly clean-up), so nothing calls
 *    a function that is about to go;
 * 2. every function of the list: joining, confirming, leaving, the email worker's claim and mark,
 *    the worker's wake-up, the clean-up, the staff counts and the token hash;
 * 3. the opening_list table's policy, then the table with its trigger and index;
 * 4. the opening_list_keep_days setting.
 * Every step uses "if exists", so running it twice is safe.
 * Who calls it next: nothing. The server endpoint (/api/opening-emails), the /open-here page and
 * the Staff › Waitlist counts go in the same pull request.
 */

/* ---------- 1. The scheduled jobs ---------- */

-- cron.unschedule() raises an error for a name it doesn't know, so only jobs that exist are removed.
select cron.unschedule(jobname)
from cron.job
where jobname in ('run-opening-email-worker', 'purge-opening-list');

/* ---------- 2. The functions ---------- */

drop function if exists public.admin_opening_list_counts();
drop function if exists public.purge_opening_list();
drop function if exists public.run_opening_email_worker();
drop function if exists public.opening_email_worker_mark_sent(text, uuid[]);
drop function if exists public.opening_email_worker_claim(text, integer);
drop function if exists public.leave_opening_list(text);
drop function if exists public.confirm_opening_list(text);
drop function if exists public.join_opening_list(text, text);
drop function if exists public.opening_list_token_hash(text);

/* ---------- 3. The table and its addresses ---------- */

-- The policy is dropped by name first, so the policy test check (scripts/check-policy-tests.ts)
-- sees it gone; the trigger and index go with the table.
drop policy if exists opening_list_select_staff on public.opening_list;
drop table if exists public.opening_list;

/* ---------- 4. The setting ---------- */

delete from public.settings where key = 'opening_list_keep_days';

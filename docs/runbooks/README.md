# Runbooks

Step-by-step instructions for things that go wrong or happen rarely. Created by S1-E1-01 as a list; each runbook is written by the story or task named next to it. Until a runbook exists, ask before acting.

| Runbook (file to write) | What it covers | Source |
| --- | --- | --- |
| `releasing-to-production.md` | Create the production Supabase and Cloudflare Pages projects, add the `production` environment with Robert as required reviewer, set `PRODUCTION_ENABLED`, tag a release | S1-E1-01 (workflow), before the first real user |
| `deploy-and-rollback.md` | How staging and pull request previews build on Cloudflare Pages, pausing automatic deploys, rolling back to an earlier deployment | S1-E1-01 follow-up |
| `branch-ruleset.md` | The ruleset on `main` that requires the three CI checks and a pull request. Created by Robert; not enforced while the repository is private on GitHub's Free plan (decided 17 Oct 2026, S1-E1-QA). Write this runbook when the plan changes and the ruleset starts to apply | S1-E1-01 follow-up |
| [`supabase-github-integration.md`](supabase-github-integration.md) (written) | How migrations reach staging when main changes, what to do when one fails, never pushing from a session | S1-E1-02 |
| [`migration-squash.md`](migration-squash.md) (written) | Why the migrations aren't squashed yet, the current-schema file and the version guard meanwhile, and the steps (with `migration repair` on staging) for the first engineer | QA-4 |
| [`staging-reset-and-seed.md`](staging-reset-and-seed.md) (written) | Resetting staging and loading the synthetic seed; the per-story top-ups for a staging that already has the personas; never copying production | S1-E1-02, S1-E2-QA |
| [`scheduled-jobs.md`](scheduled-jobs.md) (written) | The pg_cron jobs, how to see what ran, how to change a job's timing by migration, and what to check when a scheduled chapter didn't go live | S1-E3-03 |
| [`staff-sign-in.md`](staff-sign-in.md) (written) | Switching staff powers to Google Workspace sign-in with the Vault secret `staff_email_domain`, checking the `hd` claim first, and the recovery: deleting the secret | S1-E2-07b |
| [`notice-form.md`](notice-form.md) (written) | The public report form's shared secret (Vault and Cloudflare), its rate-limit rule and a check that orders reach the support inbox and the queue | S1-E10-02 |
| [`restore.md`](restore.md) (written) | The quarterly restore drill into a scratch project, `scripts/ops/compare-restore.sh` to check the copy, and a real restore; what is backed up today and what is not built yet (the nightly `pg_dump`, the storage copy) | architecture.md 1.12, QA-8 |
| [`uptime-checks.md`](uptime-checks.md) (written) | What "up" means for the web app, the link preview and the report form (`scripts/ops/check-uptime.ts`), setting up the outside monitor at GO-LIVE, and the Cloudflare Pages Functions limit with the $5 plan at launch | architecture.md 1.12, QA-8 |
| `incident-and-breach.md` | Who decides, the GDPR 72-hour notice to ANSPDCP (Art 33) and telling users (Art 34) | architecture.md 1.9, before real users |
| [`android-release.md`](android-release.md) (written) | The signed Android file for Google Play, made on GitHub: the rules, the set-up once by Robert, each new file, and changing the key | S1-E16-86 |
| [`key-rotation.md`](key-rotation.md) (written) | The keys of the website, its database and its outside services that are set by hand, where each lives, which ones must match in two places, how to change each one and the Send Email hook's set-up. Not covered yet: Supabase's own API keys and database password, Cloudflare's API tokens and the secrets in GitHub Actions | S1-E1-22, architecture.md 1.9 |
| `removal-order.md` | Terrorist content removal within one hour of an authority order, on-call alert and "Emergency disable" | S1-E10-09 |
| `safeguarding.md` | Same-day safeguarding cases, evidence packs and who to contact by country | S1-E10-10, S1-E10-13 |
| `data-requests-by-email.md` | Answering access, correction and deletion requests by hand within a month during the March test | decided 17 Oct 2026, 12:44 |
| `account-transfer.md` | Moving every account from Robert's name to the company in week 1 after registration | architecture.md 1.11 (Q34), `docs/accounts.md` |
| `renaming-the-product.md` | Changing the name and domain: `src/config/brand.ts` or the `VITE_BRAND_*` variables, the locale files, the `settings` table and Edge Function secrets | S1-E1-01 follow-up, before the name is bought |
| `platform-totals.md` | Reading a short list of totals with a key: the questions, switching it on, asking, closing it | S1-E1-17 |

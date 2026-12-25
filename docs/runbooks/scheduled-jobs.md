# Scheduled jobs (pg_cron)

The database runs a few jobs on a timer with `pg_cron`. Each is a named job, created by the migration of the story that needs it; naming it makes `cron.schedule` safe to run again (it replaces the job of the same name).

| Job | When (UTC) | What it calls | What it does | Story |
| --- | --- | --- | --- | --- |
| `purge-old-client-errors` | 03:17 every day | `purge_old_client_errors()` | deletes client error reports past their retention | S1-E1-05 |
| `purge-deleted-stories` | 03:23 every day | `purge_deleted_stories()` | deletes stories (and their chapters) deleted more than 30 days ago, except content held for moderation | S1-E3-05 |
| `purge-deleted-chapters` | 03:29 every day | `purge_deleted_chapters()` | deletes chapters deleted more than 30 days ago (the story's own purge takes the chapters of a deleted story), except content held for moderation | S1-E3-04 |
| `purge-deleted-comments` | 03:35 every day | `purge_deleted_comments()` | deletes comments deleted more than 30 days ago, except those held for moderation or with replies still under them | S1-E6-01 |
| `publish-due-chapters` | every minute | `publish_due_chapters()` | publishes scheduled chapters whose time has come; skips deleted stories and writers who are no longer active | S1-E3-03 |
| `run-notification-jobs` | every minute | `run_notification_jobs()` | turns queued `chapter_published` and `comment_posted` jobs into notifications for followers, writers and comment authors, and marks the jobs done | S1-E7-01 |
| `purge-old-notifications` | 03:41 every day | `purge_old_notifications()` | deletes notifications older than 90 days (`notifications_keep_days`), moderation decisions after a year | S1-E7-01 |
| `purge-sent-emails` | 03:52 every day | `purge_sent_emails()` | deletes `email_outbox` rows 30 days after their email left | S1-E7-02 |
| `purge-deleted-chats` | 03:35 every day | `purge_deleted_chats()` | deletes the messages of chats both people deleted, keeping a reported message and the 20 before it while they are needed, then the empty chat (except a declined request) | S1-E9-04 |
| `forget-old-activity` | 03:40 every day | `forget_old_activity()` | clears `profiles.last_active_at` more than a day old, so online status keeps no history | S1-E13-01 |
| `queue-daily-email-digests` | 06:00 every day | `queue_daily_digests()` | queues one digest per person of the last day's unread notifications whose kind they set to Daily digest and that no email carried yet; under 18 it waits for the end of quiet hours on their own clock while `member_time_zone` is on | S1-E7-02; S1-E7-04 |
| `run-email-worker` | every 5 minutes | `run_email_worker()` | when emails are due, calls `/api/notification-emails` through pg_net with the worker key; does nothing while the Vault lacks `email_worker_url` or `email_worker_key` | S1-E7-02 |
| `run-waitlist-alert-worker` | every 5 minutes | `run_waitlist_alert_worker()` | when someone on the waiting list has confirmed their email and staff haven't had their email yet, calls `/api/waitlist-alerts` (the notification worker's address with its last part changed) through pg_net with the same worker key; does nothing while the Vault lacks `email_worker_url` or `email_worker_key` | WAITLIST-2 |
| `run-confirm-reminder-worker` | every hour at :17 | `run_confirm_reminder_worker()` | when an account is still unconfirmed 7 days after sign-up (`confirm_reminder_days`), calls `/api/confirm-reminders` through pg_net with the notification worker's key; the worker asks Supabase Auth to send the sign-up email again (fresh link, worded as the reminder by the Send Email hook), once per account, at most 3 tries | CONFIRM-1 |
| `run-age-check-email-worker` | every hour at :27 | `run_age_check_email_worker()` | when a member's country changed to one that asks for the age check, or an account with a story, a comment or a forum post has 7 days left to pass it, to send proof before staff may close it, or to get a parent's yes (S1-E2-32), calls `/api/age-check-emails` through pg_net with the notification worker's key; one email for each change and each deadline, a failed one is tried again an hour later; an account with writing is never deleted while its warning hasn't left, so a stopped job keeps accounts longer than 14 days; does nothing while the Vault lacks `email_worker_url` or `email_worker_key` | S1-E2-31 |
| `run-support-email-worker` | every minute | `run_support_email_worker()` | when support ticket emails are due (acknowledgements and staff answers), calls `/api/support-emails` (the notification worker's address with its last part changed) through pg_net with the same worker key; does nothing while the Vault lacks `email_worker_url` or `email_worker_key` | S1-E11-13 |
| `auto-solve-support-tickets` | every hour at :23 | `auto_solve_support_tickets()` | solves support tickets left pending on the person for longer than `support_auto_solve_days` (7), with a line by the system in the ticket's history and a polite email | S1-E11-13 |
| `count-daily-metrics` | 04:07 every day | `run_daily_metrics()` | counts yesterday's March test numbers (writers who published, signed-up readers, chapter reads, the approximate return rate) and how regularly members post (`compute_posting_metrics()`) into `daily_metrics`, by market too; re-running a day replaces it; deletes rows older than 3 years (`daily_metrics_keep_years`) | S1-E15-02; S1-E15-07 |
| `purge-old-search-counts` | 04:11 every day | `purge_old_search_counts()` | deletes search totals older than 3 years (`daily_metrics_keep_years`) | SEARCH-2e |
| `count-platform-totals` | 04:37 every day | `count_platform_totals()` | stores the day's totals of members, works and, with its own switch on, constant writers, and deletes answers and call lines older than 90 days; counts nothing while `platform_totals` is off | S1-E1-17 |
| `count-platform-sizes` | 43 minutes past each hour | `count_platform_sizes()` | stores the size of the database and the state of these jobs; does nothing while `platform_totals` is off | S1-E1-17 |
| `purge-old-writing-days` | 04:21 every day | `purge_old_writing_days()` | deletes writing days older than 400 days, for every writer | S1-E1-17 |
| `compute-story-scores` | 13 minutes past every hour | `compute_story_scores()` | scores every readable story for Popular and New and rising from the last 60 days of reads, likes, comments (never the writer's own, never downvotes) and read-through, halved every 7 days; the weights are `ranking_weight_*` settings | S1-E5-03 |
| `refresh-story-row-entries` | every 10 minutes, from 3 minutes past the hour | `refresh_story_row_entries()` | brings `story_row_entries` up to date, the copy the rows of Read and Home are chosen from; writes only what changed. If it stops for an hour, the rows are read the long way: slower, never wrong | S1-E5-26 |
| `purge-closed-accounts` | 03:05 every day | `purge_closed_accounts()` | deletes for good every account whose 14 days since "Delete my account" have passed, and any Delete now that had to wait (S1-E13-16), keeping only what a case holds | S1-E13-03 |
| `run-banned-account-terms` | 03:11 every day | `run_banned_account_terms()` | sends the copy link to people banned before the switch, plans the deletion of a banned account's content 12 months after the ban (letter 30 days before), or 30 days after for an account closed because the person can't have one (S1-E2-32), and deletes ban records after 3 or 5 years; plans nothing while the setting `banned_content_deletion` is `count_only`; does nothing while the switch `banned_account_rights` is off | S1-E13-12 |
| `delete-banned-accounts` | 03:15 every day | `delete_banned_accounts()` | carries out the deletions banned people asked for: the content once the letter has left and the copy link is used or over, then the sign-in address once nothing waits; does nothing while the switch `banned_account_rights` is off | S1-E13-11 |
| `run-retention-jobs` | 03:47 every day | `run_retention_jobs()` | the retention clean-ups: unconfirmed accounts after 30 days (CONFIRM-1), expired exports, removed pictures after 30 days, old staff records, audit rows older than 3 years and daily read and share totals older than 3 years (folded into one total) and reading streak minutes older than 14 days (IDEAS-1b), closed reports and moderation cases after 3 years, 5 for a sexual image of a child, and data requests 3 years after they were closed (S1-E13-07); writes one `retention_runs` row per clean-up | S1-E13-04 |
| `run-storage-sweep` | 04:17 every day | `run_storage_sweep()` | when files no row points at are due (`storage_files_to_sweep()`), calls the `storage-sweep` Edge Function through pg_net, which deletes them through the Storage API; does nothing while the Vault lacks `storage_sweep_url` or `storage_sweep_key` | S1-E13-04 |
| `send-reading-reminders` | every 5 minutes | `send_reading_reminders()` | sends one in-app "a few minutes of reading today?" a day to a reader who asked for it and is short of their target at their chosen time, on their own clock; never in quiet hours for under-18s, never by email | IDEAS-1b |
| `end-comment-pauses` | every 5 minutes | `end_comment_pauses()` | opens new comments again on every story whose writer's pause has run out (`stories.comments_paused_until`), and leaves the writer one quiet `comments_resumed` note in the app (no email, no push); a story deleted or with comments turned off in the meantime gets no note | CALM-8 |
| `run-meaning-worker` | every 10 minutes | `run_meaning_worker()` | when a story's title, blurb or genres changed, calls `/api/embed-stories` through pg_net with the meaning worker's key; the worker makes the new bge-m3 vectors with Cloudflare Workers AI (20 a run) and saves them; does nothing while the `semantic_search` switch is off or the Vault lacks `meaning_worker_url` or `meaning_worker_key` | SEARCH-2d |
| `run-link-card-worker` | every 2 minutes | `run_link_card_worker()` | when a link preview card is due (a story or profile changed, `link_cards.stale`), calls the `link-cards` Edge Function once through pg_net with the worker key, unless a batch is already running (a card claimed in the last 90 seconds); the function answers at once, draws its batch afterwards and calls itself for the next while batches come back full, so batches run one after another (one call has about 2 s of processor time); each batch draws up to 4 cards (1 in a fresh copy of the function, and none past 1.2 s of drawing: the rest go back to the queue; LINKCARDS-V88), the site, join and invite cards first; a card whose drawing fails, or whose call dies with it claimed for 5 minutes, counts a failure in `link_cards.draw_failures` and is given up after three in a row (a warning in the function's log names its kind, never its words) (1200 × 630 PNG), uploads them to the public `link-cards` bucket under new random names and points the cards at them, and deletes at once the file of a card that may no longer exist; does nothing while the Vault lacks `link_card_worker_url` or `link_card_worker_key` | NEWLOOK-13b |
| `mark-website-link-cards` | 7 minutes past each hour | `link_card_mark_website_due()` | makes the drawn site, join, help page, guide and landing page cards due again, because a website version goes live or is replaced on a date rather than on a change; the worker redraws only a card whose words changed and withdraws one whose version was replaced | NEWLOOK-13b |
| `mark-poem-link-cards` | every 5 minutes, until it is done | `mark_poem_link_cards()` | looks at the next hundred link cards of classic works and makes the ones that quote a poem or a play in verse due again, so their pictures show the first line alone; does nothing while another card is due or a classic book was added in the last half hour; after the last card it removes itself. How far it is: the setting `poem_link_cards_walk`. To stop it earlier: `select cron.unschedule('mark-poem-link-cards')` in a migration | S1-E5-21 |
| `mark-link-cards-in-every-language` | every 5 minutes, until it is done | `mark_link_cards_in_every_language()` | starts half an hour after its migration, so the `link-cards` Edge Function is out first; adds the website's missing link cards (home, joining, invitation, private space, class, help pages, guides, landing pages) in every language, a hundred at a time, then makes the cards of stories, chapters, writers, spaces and threads due again whose words are in one of the eight languages added on 24 Dec 2026; does nothing while another card is due or a classic book was added in the last half hour; after the last card it removes itself. How far it is: the setting `link_card_languages_walk`. To stop it earlier: `select cron.unschedule('mark-link-cards-in-every-language')` in a migration | S1-E18-36 |

## Start the deletion of old banned accounts (S1-E13-12)

The job only counts at first, because a deletion is final. Staff see the number on `/staff/data-requests`. Ask the founder once, with that number. After the yes, a migration sets `banned_content_deletion` to `"delete"` in `public.settings`. From the next night the letters leave, and the content of each account goes 30 days after its letter at the earliest. Setting it back to `"count_only"` stops new letters; a deletion already planned goes on unless staff stop it.

`count-daily-metrics` runs with a 15-minute time limit (S1-E15-11). If a night fails, run `select public.count_missing_daily_metrics();` to count the missing days of the last 30 again; weekly and monthly active members and retention can only be counted on the night itself.

## See what ran

The retention clean-ups also leave their own record, readable by owner and admin: `select job_name, rows_removed, ran_at from public.retention_runs order by ran_at desc limit 20;`. A night with no rows means `run-retention-jobs` didn't run.

In the Supabase dashboard's SQL editor (read-only queries are fine there; never change the schema from the dashboard):

```sql
select jobname, schedule, active from cron.job order by jobname;
select jobid, status, return_message, start_time
from cron.job_run_details order by start_time desc limit 20;
```

## Change how often a job runs

Never edit the job in the dashboard. Write a new migration (`npm run migration:new -- <story_id>_<name>`) that schedules it again under the same name, for example every two minutes:

```sql
select cron.schedule('publish-due-chapters', '*/2 * * * *', 'select public.publish_due_chapters()');
```

Merging the pull request applies it to staging through the GitHub integration (`supabase-github-integration.md`).

## A scheduled chapter didn't go live

1. Check the job ran in the last few minutes (the second query above).
2. Check the chapter: `select status, scheduled_for, deleted_at from public.chapters where code = '<code>';`. It must be `scheduled` with a time in the past.
3. Check its writer is active: `select public.account_state('<the writer''s user ID>');` must answer `active`. A suspended or banned writer's chapters wait on purpose.
4. Running `select public.publish_due_chapters();` by hand is safe: it publishes only what is due, and never the same chapter twice.

/*
 * S1-E13-12: what is kept about a banned account ends by itself (Laura, LEGAL, and Vera, PRIVACY,
 * 23 Dec 2026; GDPR art. 5(1)(e); part c of three, after S1-E13-10 and S1-E13-11).
 *
 * Why: the Privacy notice 1.4 gives every banned account an end. Until now a ban was kept for ever.
 *
 * What it does, all of it only while the switch `banned_account_rights` is on:
 * 1. Twelve months after the ban its content is deleted, with an email and a new copy link 30 days
 *    before. For a ban older than the switch, the twelve months start on the day the switch went on, and
 *    that person gets the copy link then too, because their ban email had none.
 *    It starts as "count only" (Oscar, 23 Dec 2026): staff see how many accounts it is about, nobody is
 *    emailed and nothing is deleted, until the setting `banned_content_deletion` says "delete".
 * 2. Three years after the ban, or after the decision on an appeal if that is later, the ban, its case
 *    and the scrambled email address are deleted; five years after a sexual image of a child. Only once
 *    the account itself is deleted, so a closed account never opens by itself.
 * 3. A lifted ban stops all of it: every job asks for a live ban.
 * 4. A person who was under 18 at the ban may ask to end it early (Terms 1.1, section 15). Staff see
 *    that on the account, and lift the ban or keep it, with a reason in the staff log. They can still
 *    find the account by its email address after the address itself is deleted.
 * Test: supabase/tests/database/625-banned-account-time-limits.test.sql.
 */

/* ---------- 1. Time limits, and when the promise began ---------- */

insert into public.settings (key, value, is_public, description) values
  ('banned_content_keep_months', '12', false,
   'How many months the content of a banned account is kept after the ban (Privacy notice 1.4; S1-E13-12).'),
  ('banned_content_notice_days', '30', false,
   'How many days before that deletion the person gets the email with a new copy link (S1-E13-12).'),
  ('banned_content_deletion', '"count_only"', false,
   'What the nightly job does with banned accounts whose months are over: "count_only" shows staff how many there are, "delete" emails the people and deletes. Deletion is final: check the count and ask the founder once before the first one (Oscar, 23 Dec 2026; S1-E13-12).')
on conflict (key) do nothing;

/**
 * remember_banned_rights_start: keeps the moment the switch `banned_account_rights` first went on.
 *
 * It goes on in the same release as Privacy notice 1.4, and bans older than that count from this day
 * (Laura, 23 Dec 2026). Switching it off and on again changes nothing.
 * Trigger on feature_flags, after an update that switches the flag on.
 */
create function public.remember_banned_rights_start()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.settings (key, value, is_public, description)
  values ('banned_account_rights_since', to_jsonb(now()), false,
    'When the time limits for banned accounts began, written by the switch banned_account_rights. A ban older than this counts from this day (S1-E13-12).')
  on conflict (key) do nothing;
  return null;
end;
$$;

create trigger feature_flags_remember_banned_rights_start
  after update of is_enabled on public.feature_flags
  for each row when (new.key = 'banned_account_rights' and new.is_enabled)
  execute function public.remember_banned_rights_start();

-- "banned_term": the months are over, nobody asked. "banned_request" stays for a person who did ask.
alter table public.account_deletions
  drop constraint account_deletions_reason_is_known,
  add constraint account_deletions_reason_is_known
    check (reason in ('requested', 'unused', 'banned_request', 'banned_term'));


/* ---------- 2. Which accounts, and when ---------- */

/**
 * banned_content_terms: every banned account whose content nobody has planned to delete, and its date.
 *
 * Input: none. Returns: the account's user ID, and when its months are over. Empty while the switch is
 * off. Left out: an account whose deletion is planned or done, and one whose owner had asked to delete
 * it before the ban (plan_closing_banned_accounts() writes to them). Internal: the nightly job and the
 * staff count.
 */
create function public.banned_content_terms()
returns table (user_id uuid, ends_at timestamptz)
language sql
stable
security definer
set search_path = ''
as $$
  select bans.user_id,
    greatest(bans.starts_at, (public.setting_value('banned_account_rights_since') #>> '{}')::timestamptz)
      + make_interval(months => public.keep_setting('banned_content_keep_months', 12))
  from public.sanctions as bans
  where bans.kind = 'ban' and bans.lifted_at is null
    and public.is_feature_enabled('banned_account_rights')
    and public.setting_value('banned_account_rights_since') is not null
    and not exists (
      select 1 from public.account_deletions as deletions
      where deletions.user_id = bans.user_id and deletions.cancelled_at is null
        and (deletions.completed_at is not null or deletions.letter_queued_at is not null
             or deletions.reason = 'requested'));
$$;

/**
 * ban_record_ends_at: when the ban, its case and the scrambled email address are deleted.
 *
 * Input: the ban. Returns: 3 years after the ban, or after the decision on an appeal if that is later; 5
 * years when it was about a sexual image of a child (the settings S1-E13-11 added). Internal.
 */
create function public.ban_record_ends_at(ban public.sanctions)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(ban.starts_at, (
      select max(appeals.decided_at) from public.appeals
      join public.statements_of_reasons as statements on statements.id = appeals.statement_id
      where statements.sanction_id = ban.id or statements.case_id = ban.case_id))
    + make_interval(years => case
        when exists (select 1 from public.child_image_cases_of(ban.user_id))
          or exists (select 1 from public.abuse_image_evidence where abuse_image_evidence.user_id = ban.user_id)
          then public.keep_setting('banned_child_image_keep_years', 5)
        else public.keep_setting('banned_record_keep_years', 3) end);
$$;


/* ---------- 3. Twelve months: the email, then the deletion ---------- */

/**
 * banned_deletion_json: what the letter says about the deletion.
 *
 * Input: the banned account's user ID, and whether the letter goes to the parent. Returns { delete_on
 * (yyyy-mm-dd, Romanian time), reference (the data request, null when nobody asked or the person closed
 * the account themself), keep_years (null in a parent's letter), waits (an appeal, a case or an order is open), keeps_evidence
 * (never in a parent's letter), username (only in a parent's letter), kept_months (only when the months
 * are over and nobody asked, S1-E13-12) }, or null when no deletion is planned. Internal.
 */
create or replace function public.banned_deletion_json(target_user_id uuid, is_for_parent boolean)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'delete_on', (deletions.delete_after at time zone 'Europe/Bucharest')::date,
    'reference', (select data_requests.reference from public.data_requests
                  where data_requests.id = deletions.data_request_id),
    -- A parent's letter gives no number: five years would tell that there is a child image case (Nora, SAFETY).
    'keep_years', case when is_for_parent then null
      when 'evidence' = any (waiting.reasons) or exists (select 1 from public.child_image_cases_of(target_user_id))
        then public.keep_setting('banned_child_image_keep_years', 5)
      else public.keep_setting('banned_record_keep_years', 3) end,
    'waits', waiting.reasons && array['appeal', 'case', 'order'],
    'keeps_evidence', not is_for_parent and 'evidence' = any (waiting.reasons),
    'username', case when is_for_parent then
      (select profiles.handle from public.profiles where profiles.id = target_user_id) end)
    || case when deletions.reason in ('banned_term', 'unused')
      then jsonb_build_object('kept_months', public.keep_setting('banned_content_keep_months', 12)) else '{}' end
  from public.account_deletions as deletions
  cross join lateral (select public.banned_deletion_waits(target_user_id) as reasons) as waiting
  where deletions.user_id = target_user_id and deletions.letter_queued_at is not null
    and deletions.cancelled_at is null and deletions.completed_at is null;
$$;

/**
 * send_older_banned_copies: the copy link for people who were banned before the switch went on.
 *
 * Their ban email had no link (S1-E13-10). Each gets one email. An account whose copy needs a check by
 * staff is left for that check. Returns: how many emails were queued. Internal:
 * run_banned_account_terms().
 */
create function public.send_older_banned_copies()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  queued_count integer;
begin
  insert into public.email_outbox (user_id, delivery, notification_ids)
  select terms.user_id, 'account_copy', '{}'
  from public.banned_content_terms() as terms
  join public.sanctions as ban on ban.id = (public.live_ban_with_copy(terms.user_id)).id
  left join public.banned_account_copy_links as links on links.sanction_id = ban.id
  where ban.starts_at < (public.setting_value('banned_account_rights_since') #>> '{}')::timestamptz
    and links.sent_at is null
    and public.banned_copy_may_go(terms.user_id, links.checked_for, links.checked_at)
    and not exists (select 1 from public.email_outbox
                    where email_outbox.user_id = terms.user_id and email_outbox.delivery = 'account_copy');
  get diagnostics queued_count = row_count;
  return queued_count;
end;
$$;

/**
 * plan_ended_banned_accounts: queues the email about the deletion 30 days before the months are over.
 *
 * The deletion never comes sooner than those 30 days, also when the email leaves late.
 * delete_banned_accounts() (S1-E13-11) then carries it out, with the same waits as a deletion the person
 * asked for. An account that had closed because nobody used it keeps its row, so there is never a second
 * deletion. Does nothing while the setting `banned_content_deletion` isn't "delete".
 * Returns: how many accounts were planned. Internal: run_banned_account_terms().
 */
create function public.plan_ended_banned_accounts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  term record;
  link public.banned_account_copy_links;
  notice interval := make_interval(days => public.keep_setting('banned_content_notice_days', 30));
  planned integer := 0;
begin
  if public.setting_value('banned_content_deletion') is distinct from '"delete"'::jsonb then
    return 0;
  end if;
  for term in
    select terms.user_id, greatest(terms.ends_at, now() + notice) as deletes_at
    from public.banned_content_terms() as terms where terms.ends_at <= now() + notice
  loop
    -- Step 1: the email holds the copy link, so a copy that staff must check first waits for them.
    select * into link from public.banned_account_copy_links as links
    where links.sanction_id = (public.live_ban_with_copy(term.user_id)).id;
    continue when not public.banned_copy_may_go(term.user_id, link.checked_for, link.checked_at);
    -- Step 2: the date.
    update public.account_deletions set letter_queued_at = now(), delete_after = term.deletes_at
    where account_deletions.user_id = term.user_id and account_deletions.reason = 'unused'
      and account_deletions.cancelled_at is null and account_deletions.completed_at is null;
    if not found then
      insert into public.account_deletions (user_id, delete_after, reason, letter_queued_at)
      values (term.user_id, term.deletes_at, 'banned_term', now());
    end if;
    -- Step 3: the email.
    perform public.queue_banned_deletion_letter(term.user_id, 'account_deletion');
    planned := planned + 1;
  end loop;
  return planned;
end;
$$;

/**
 * delete_banned_account_content: deletes everything a banned person made, except what is held.
 *
 * Since S1-E13-12 the time zone goes with the profile's words. The rest is as S1-E13-11 built it.
 * Input: the banned account's user ID. Returns: nothing. Internal: delete_banned_accounts().
 */
create or replace function public.delete_banned_account_content(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: posts, and threads where nobody else wrote, count as deleted, so the next step erases them.
  update public.forum_posts set deleted_at = now()
  where forum_posts.user_id = target_user_id and forum_posts.deleted_at is null;
  update public.forum_threads set deleted_at = now()
  where forum_threads.user_id = target_user_id and forum_threads.deleted_at is null
    and not exists (select 1 from public.forum_posts
                    where forum_posts.thread_id = forum_threads.id and forum_posts.user_id <> target_user_id);
  -- Step 2: the same steps as every deleted account, and the archive.
  perform public.delete_account_rows(target_user_id);
  delete from public.story_archives where story_archives.user_id = target_user_id;
  -- Step 3: the words on the profile. The rest of it goes with the sign-in address.
  update public.profiles set pen_name = null, bio = '', headline = '', website_url = null, time_zone = null
  where profiles.id = target_user_id;
end;
$$;


/* ---------- 4. Three or five years: the ban's own record ---------- */

/**
 * delete_moderation_case: deletes a case and everything written about it.
 *
 * Its reports, decisions, statements of reasons, appeals, removed passages, account links and referrals go. A public notice
 * and a picture's record have their own time limits, so they stay without the case. A thread or post that
 * other people's words keep in place stays hidden.
 * Input: the case's ID, or null (nothing happens). Returns: nothing. Internal: delete_ended_ban_records().
 */
create function public.delete_moderation_case(target_case_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: what has a life of its own loses only the link to the case.
  update public.public_notices set case_id = null where public_notices.case_id = target_case_id;
  update public.picture_checks set case_id = null where picture_checks.case_id = target_case_id;
  update public.sanctions set case_id = null where sanctions.case_id = target_case_id;
  update public.moderated_items set case_id = null, note = 'The case is deleted.'
  where moderated_items.case_id = target_case_id and moderated_items.restored_at is null
    and (exists (select 1 from public.forum_threads where forum_threads.id = moderated_items.item_id)
         or exists (select 1 from public.forum_posts where forum_posts.id = moderated_items.item_id)
         or exists (select 1 from public.comments where comments.id = moderated_items.item_id));
  -- Step 2: the rows that exist only because of the case, children before parents.
  delete from public.moderated_items where moderated_items.case_id = target_case_id;
  delete from public.copied_work_notes where copied_work_notes.case_id = target_case_id;
  delete from public.on_call_alerts where on_call_alerts.case_id = target_case_id;
  delete from public.report_detail_requests where report_detail_requests.case_id = target_case_id;
  delete from public.reports where reports.case_id = target_case_id;
  delete from public.case_actions where case_actions.case_id = target_case_id;
  -- The writer's own words that staff removed: deleting the case would only empty the link (Vera, 23 Dec 2026).
  delete from public.removed_passages where removed_passages.case_id = target_case_id;
  -- Step 3: the case; its statements, their appeals, its links and referrals go with it.
  delete from public.cases where cases.id = target_case_id;
end;
$$;

/**
 * delete_ended_ban_records: the nightly job that ends what is kept about a ban.
 *
 * Only when the account itself is deleted, the years are over, and no appeal, case, order, evidence or
 * letter still needs the ban. The same email address can then join again.
 * Returns: how many bans were deleted. Does nothing while the switch is off.
 */
create function public.delete_ended_ban_records()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  ban public.sanctions;
  deleted_count integer := 0;
begin
  for ban in
    select bans.* from public.sanctions as bans
    where bans.kind = 'ban' and bans.lifted_at is null
      and public.is_feature_enabled('banned_account_rights')
      and exists (select 1 from public.account_deletions
                  where account_deletions.user_id = bans.user_id and account_deletions.completed_at is not null)
      and public.ban_record_ends_at(bans) <= now()
      and public.banned_deletion_waits(bans.user_id) = '{}'
    for update skip locked
  loop
    -- The scrambled address first (it points at the ban), then the case, then the ban with its statement,
    -- its hidden items and its copy link.
    delete from public.banned_email_hashes where banned_email_hashes.sanction_id = ban.id;
    perform public.delete_moderation_case(ban.case_id);
    delete from public.sanctions where sanctions.id = ban.id;
    deleted_count := deleted_count + 1;
  end loop;
  return deleted_count;
end;
$$;

/**
 * run_banned_account_terms: the nightly job for bans whose time is running out.
 *
 * Returns: { copies, planned, records }: how many copy links were queued, deletions planned and bans
 * deleted tonight. Does nothing while the switch is off.
 */
create function public.run_banned_account_terms()
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'copies', public.send_older_banned_copies(),
    'planned', public.plan_ended_banned_accounts(),
    'records', public.delete_ended_ban_records());
$$;

-- Before delete-banned-accounts (03:15), a minute no other job uses.
select cron.schedule('run-banned-account-terms', '11 3 * * *', 'select public.run_banned_account_terms()');


/* ---------- 5. A lifted ban stops it ---------- */

/**
 * stop_deletion_of_lifted_ban: when a ban is lifted, a deletion that staff or the calendar planned stops.
 *
 * A deletion the person had started before the ban goes on: that was their own choice (S1-E13-11). An
 * account that had closed because nobody used it gets its usual days again, so the person can log in and
 * keep it (S1-E13-12). Trigger on sanctions, after an update that sets lifted_at.
 */
create or replace function public.stop_deletion_of_lifted_ban()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.account_deletions set cancelled_at = now()
  where account_deletions.user_id = new.user_id and account_deletions.reason in ('banned_request', 'banned_term')
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null;
  update public.account_deletions
  set letter_queued_at = null,
      delete_after = greatest(account_deletions.delete_after,
        now() + make_interval(days => public.keep_setting('account_deletion_days', 14)))
  where account_deletions.user_id = new.user_id and account_deletions.reason = 'unused'
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null;
  return null;
end;
$$;


/* ---------- 6. What staff see and decide ---------- */

/**
 * admin_banned_content_count: how many banned accounts the twelve-month deletion is about.
 *
 * Returns: null while the switch is off or once the setting says "delete", else { months,
 * notice_days, over (their months are over), soon (over within the notice's days), next_on (the next date,
 * or null) }. Counts
 * only, never which accounts. Raises: 42501 without the data requests permission.
 */
create function public.admin_banned_content_count()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.staff_may('data_requests', 'act') then
    raise exception 'You can''t handle data requests.' using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  if not public.is_feature_enabled('banned_account_rights')
     or public.setting_value('banned_content_deletion') = '"delete"'::jsonb then
    return null;
  end if;
  return (
    select jsonb_build_object(
      'months', public.keep_setting('banned_content_keep_months', 12),
      'notice_days', public.keep_setting('banned_content_notice_days', 30),
      'over', count(*) filter (where terms.ends_at <= now()),
      'soon', count(*) filter (where terms.ends_at > now() and terms.ends_at
        <= now() + make_interval(days => public.keep_setting('banned_content_notice_days', 30))),
      'next_on', (min(terms.ends_at) filter (where terms.ends_at > now()) at time zone 'Europe/Bucharest')::date)
    from public.banned_content_terms() as terms);
end;
$$;

alter table public.sanctions add column was_under_18 boolean;
comment on column public.sanctions.was_under_18 is
  'Only for a ban: whether the person was under 18 that day; null when the age is unknown. Kept with the ban because the date of birth goes with the account, and the Terms let this person ask to end the ban early (S1-E13-12).';

/**
 * sanctions_note_under_18: writes on a new ban whether the person is under 18 today.
 *
 * Trigger on sanctions, before an insert of a ban.
 */
create function public.sanctions_note_under_18()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.was_under_18 := nullif(public.age_band_of(new.user_id), 'unknown') <> '18_plus';
  return new;
end;
$$;

create trigger sanctions_note_under_18
  before insert on public.sanctions
  for each row when (new.kind = 'ban')
  execute function public.sanctions_note_under_18();

-- The bans from before today, by the age on the day of the ban.
update public.sanctions
set was_under_18 = nullif(public.person_age_band(profiles.birth_date, profiles.birth_year, profiles.birth_month,
  profiles.age_check_result, (sanctions.starts_at at time zone 'Europe/Bucharest')::date), 'unknown') <> '18_plus'
from public.profiles
where profiles.id = sanctions.user_id and sanctions.kind = 'ban';

/**
 * admin_account_sanctions: an account's sanctions, for the case page and the account page.
 *
 * Input: target_user_id. Returns: each sanction with its dates, the staff note, who applied it, the
 * case's reference, whether it is live now (a warning never is) and, for a ban, whether the person was
 * under 18 (S1-E13-12); newest first. Raises: 42501 unless the caller may view user sanctions.
 */
drop function public.admin_account_sanctions(uuid);
create function public.admin_account_sanctions(target_user_id uuid)
returns table (id uuid, kind public.sanction_kind, starts_at timestamptz, ends_at timestamptz,
  lifted_at timestamptz, note text, applied_by_handle text, case_reference text, is_live boolean,
  was_under_18 boolean)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.staff_may('user_sanctions', 'view') then
    raise exception 'Only moderation staff can see sanctions.' using errcode = 'insufficient_privilege';
  end if;
  return query
    select sanctions.id, sanctions.kind, sanctions.starts_at, sanctions.ends_at, sanctions.lifted_at,
           sanctions.note, staff.handle, cases.reference,
           -- A warning is a record, never "live"; the others are live until they end or are lifted.
           sanctions.kind <> 'warning' and sanctions.lifted_at is null
             and (sanctions.ends_at is null or sanctions.ends_at > now()),
           sanctions.was_under_18
    from public.sanctions
    join public.profiles as staff on staff.id = sanctions.applied_by_user_id
    left join public.cases on cases.id = sanctions.case_id
    where sanctions.user_id = target_user_id
    order by sanctions.starts_at desc;
end;
$$;

/**
 * admin_keep_ban: staff refuse to end a ban early (Terms 1.1, section 15).
 *
 * The person was under 18 at the ban and asked. Ending the ban is admin_lift_sanction(); this writes the
 * other answer in the staff log. The person gets the reason as the reply to their message.
 * Input: the ban's ID and the reason. Returns: nothing. Raises: 42501 without the sanctions permission,
 * 23514 for anything but a live ban on a person who was under 18, or without a reason.
 */
create function public.admin_keep_ban(target_sanction_id uuid, reason_given text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ban public.sanctions;
begin
  if not public.staff_may('user_sanctions', 'act') then
    raise exception 'Only moderation staff can decide about a ban.' using errcode = 'insufficient_privilege';
  end if;
  select * into ban from public.sanctions
  where sanctions.id = target_sanction_id and sanctions.kind = 'ban' and sanctions.lifted_at is null
    and sanctions.was_under_18;
  if ban.id is null then
    raise exception 'There is no live ban of a person who was under 18.' using errcode = 'check_violation';
  end if;
  if btrim(coalesce(reason_given, '')) = '' then
    raise exception 'Say why the ban stays.' using errcode = 'check_violation';
  end if;
  perform public.log_staff_action('sanction.early_end_refused', 'sanctions', ban.id::text, ban.user_id,
    btrim(reason_given), null, jsonb_build_object('kind', 'ban'));
end;
$$;

/**
 * admin_user_lookup: the Users search (S1-E11-02).
 *
 * Since S1-E13-12 moderation staff also find a banned account by its email address after the address was
 * deleted, by comparing the scrambled form, because that person can still write to us about the ban.
 * Input: search_text: a username, a pen name, a whole email address, a user ID or its first 8
 * characters. Returns: up to 20 accounts. Raises: 42501 (not_allowed). An account found by its email is
 * a logged sensitive read that never names the address.
 */
create or replace function public.admin_user_lookup(search_text text)
returns table (
  user_id uuid,
  handle text,
  pen_name text,
  account_status public.account_status,
  age_check_result public.age_check_result,
  age_checked_at timestamptz,
  staff_roles public.staff_role[],
  matched_by text,
  sanction_kinds public.sanction_kind[],
  open_case_count integer
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  wanted text := lower(btrim(coalesce(search_text, '')));
  is_email boolean := wanted ~ '^[^@\s]+@[^@\s]+\.[^@\s]+$';
  -- A full user ID, or the first 8 characters the staff screens show.
  is_user_id boolean := wanted ~ '^[0-9a-f]{8}(-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})?$';
  may_see_sanctions boolean := public.staff_may('user_sanctions', 'view');
  may_see_cases boolean := public.staff_may('moderation', 'view');
  -- A banned person whose sign-in address is already deleted: only the scrambled one is left (S1-E13-12).
  wanted_hash text := case when is_email and may_see_sanctions then public.banned_email_hash(wanted) end;
  found record;
begin
  -- Step 1: owner, admin, moderator and support, in a staff session.
  if not public.staff_may('users', 'view') then
    raise exception 'Only staff with the Users area can look up accounts.'
      using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  -- Step 2: too short to search finds nothing (no listing every account by typing one letter).
  if char_length(btrim(wanted, ' @')) < 2 then
    return;
  end if;

  -- Step 3: the matches: an email or a user ID first, then usernames, then pen names.
  for found in
    select profiles.id, profiles.handle, profiles.pen_name, profiles.age_check_result,
           profiles.age_checked_at,
           case
             when is_email then 'email'
             when is_user_id and starts_with(profiles.id::text, wanted) then 'user_id'
             when starts_with(profiles.handle_skeleton, public.username_skeleton(btrim(wanted, ' @'))) then 'username'
             else 'pen_name'
           end as matched
    from public.profiles
    left join auth.users on users.id = profiles.id
    where (is_email and lower(users.email) = wanted)
       or profiles.id in (select sanctions.user_id from public.banned_email_hashes
                          join public.sanctions on sanctions.id = banned_email_hashes.sanction_id
                          where banned_email_hashes.email_hash = wanted_hash)
       or (is_user_id and starts_with(profiles.id::text, wanted))
       or (not is_email
           and starts_with(profiles.handle_skeleton, public.username_skeleton(btrim(wanted, ' @'))))
       or (not is_email and strpos(lower(profiles.pen_name), wanted) > 0)
    order by (is_email and lower(users.email) = wanted) desc,
             (is_user_id and starts_with(profiles.id::text, wanted)) desc,
             profiles.handle nulls last
    limit 20
  loop
    -- Step 4: finding an account by its email is logged, naming the account, never the address.
    if found.matched = 'email' then
      perform public.log_staff_action('sensitive_read.account_found_by_email', 'profiles',
        found.id::text, found.id);
    end if;
    user_id := found.id;
    handle := found.handle;
    pen_name := found.pen_name;
    account_status := public.account_state(found.id);
    age_check_result := found.age_check_result;
    age_checked_at := found.age_checked_at;
    staff_roles := coalesce(
      (select array_agg(roles.role order by roles.role) from public.staff_roles as roles
       where roles.user_id = found.id), '{}');
    matched_by := found.matched;
    -- Step 5: the two columns only some roles may see (architecture 1.8.3).
    sanction_kinds := case when may_see_sanctions then coalesce(
      (select array_agg(distinct sanctions.kind) from public.sanctions
       where sanctions.user_id = found.id), '{}') end;
    open_case_count := case when may_see_cases then
      (select count(*)::integer from public.cases
       where cases.user_id = found.id and cases.status = 'open'
         and public.may_see_case(cases.is_safeguarding)) end;
    return next;
  end loop;
end;
$$;


/* ---------- 7. Who may call what ---------- */

comment on function public.remember_banned_rights_start() is 'Trigger: keeps the day the time limits for banned accounts began (S1-E13-12).';
comment on function public.banned_content_terms() is 'Internal: banned accounts with no planned deletion, and when their months are over (S1-E13-12).';
comment on function public.ban_record_ends_at(public.sanctions) is 'Internal: when a ban, its case and the scrambled email address are deleted (S1-E13-12).';
comment on function public.send_older_banned_copies() is 'Internal: the copy link for people banned before the switch went on (S1-E13-12).';
comment on function public.plan_ended_banned_accounts() is 'Internal: plans the deletion of a banned account''s content after its months, once the setting says "delete" (S1-E13-12).';
comment on function public.delete_moderation_case(uuid) is 'Internal: deletes a case and everything written about it (S1-E13-12).';
comment on function public.delete_ended_ban_records() is 'Internal: deletes a ban, its case and the scrambled email address after 3 or 5 years (S1-E13-12).';
comment on function public.run_banned_account_terms() is 'Nightly: copy links for older bans, deletions after 12 months, and bans whose years are over (S1-E13-12).';
comment on function public.admin_banned_content_count() is 'Staff: how many banned accounts the twelve-month deletion is about, while it only counts (S1-E13-12).';
comment on function public.sanctions_note_under_18() is 'Trigger: writes on a new ban whether the person is under 18 (S1-E13-12).';
comment on function public.admin_account_sanctions(uuid) is 'An account''s sanction history, for staff (S1-E10-06, S1-E13-12).';
comment on function public.admin_keep_ban(uuid, text) is 'Staff refuse to end the ban of a person who was under 18, with a reason; logged (S1-E13-12).';

revoke execute on function public.remember_banned_rights_start() from public, anon, authenticated;
revoke execute on function public.banned_content_terms() from public, anon, authenticated;
revoke execute on function public.ban_record_ends_at(public.sanctions) from public, anon, authenticated;
revoke execute on function public.send_older_banned_copies() from public, anon, authenticated;
revoke execute on function public.plan_ended_banned_accounts() from public, anon, authenticated;
revoke execute on function public.delete_moderation_case(uuid) from public, anon, authenticated;
revoke execute on function public.delete_ended_ban_records() from public, anon, authenticated;
revoke execute on function public.run_banned_account_terms() from public, anon, authenticated;
revoke execute on function public.sanctions_note_under_18() from public, anon, authenticated;
revoke execute on function public.admin_banned_content_count() from public, anon;
grant execute on function public.admin_banned_content_count() to authenticated;
revoke execute on function public.admin_account_sanctions(uuid) from public, anon;
grant execute on function public.admin_account_sanctions(uuid) to authenticated;
revoke execute on function public.admin_keep_ban(uuid, text) from public, anon;
grant execute on function public.admin_keep_ban(uuid, text) to authenticated;

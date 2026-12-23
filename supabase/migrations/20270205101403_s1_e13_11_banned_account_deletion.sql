/*
 * S1-E13-11: a banned person asks for deletion, and their content goes within one month (Laura, LEGAL,
 * and Vera, PRIVACY, 23 Dec 2026; GDPR art. 17; part b of three, after S1-E13-10).
 *
 * Why: a ban blocks sign-in, so "Delete my account" is out of reach, and until now a banned account was
 * never deleted. The Privacy notice 1.4 promises: a copy first, then deletion within one month.
 *
 * What it does, all of it only while the switch `banned_account_rights` is on:
 * 1. Staff plan the deletion from the data request (type "delete"). The person gets a letter: what is
 *    deleted and when, a fresh link to the copy, what we keep, for how long and why, and how to stop it,
 *    object or complain. The wait (14 days) also protects a person whose request somebody else wrote,
 *    because the letter goes to the address of the account and nowhere else.
 * 2. For a request that goes through a parent, the parent gets a letter too, without the child's link.
 * 3. The nightly job deletes the content once the date has come and the copy link is used or over. It
 *    follows account_deletion_rules(), but forum posts lose their words, and archived stories go too.
 * 4. Only the items an open appeal, an open case or an authority's order is about wait. The sign-in
 *    address waits with them, so that the outcome still reaches the person, and it waits while evidence
 *    about a child abuse image is kept, because that evidence is about the account.
 * 5. An account that was already closing when the ban came goes the same way.
 * 6. A lifted ban stops a deletion that staff planned.
 * The ban, its case and the scrambled email address stay: S1-E13-12 ends them.
 * Test: supabase/tests/database/624-banned-account-deletion.test.sql.
 */

/* ---------- 1. Time limits, the planned deletion and the letters ---------- */

insert into public.settings (key, value, is_public, description) values
  ('banned_deletion_days', '14', false,
   'How many days pass between the letter to a banned person who asked for deletion and the deletion itself (S1-E13-11). Never past the deadline of the request, and never before the copy link had its days.'),
  ('banned_record_keep_years', '3', false,
   'How many years the ban, its case and the scrambled email address are kept after the ban, or after the decision on an appeal if that is later (Laura and Vera, 23 Dec 2026; S1-E13-11 writes it in the letter, S1-E13-12 deletes).'),
  ('banned_child_image_keep_years', '5', false,
   'The same after a confirmed sexual image of a child (S1-E13-11, S1-E13-12).')
on conflict (key) do nothing;

alter table public.account_deletions
  drop constraint account_deletions_reason_is_known,
  add constraint account_deletions_reason_is_known check (reason in ('requested', 'unused', 'banned_request')),
  add column data_request_id uuid references public.data_requests (id) on delete set null,
  add column letter_queued_at timestamptz,
  add column content_deleted_at timestamptz;
comment on column public.account_deletions.data_request_id is
  'The data request a banned person''s deletion answers, or null (S1-E13-11).';
comment on column public.account_deletions.letter_queued_at is
  'When the letter about the deletion of a banned account was queued. The nightly job deletes nothing of a banned account without it (S1-E13-11).';
comment on column public.account_deletions.content_deleted_at is
  'When the content of a banned account was first deleted. The sign-in address can wait longer, until completed_at (S1-E13-11).';
create index account_deletions_data_request_id_idx on public.account_deletions (data_request_id);

alter table public.email_outbox
  drop constraint email_outbox_delivery_is_known,
  add constraint email_outbox_delivery_is_known check (delivery in
    ('instant', 'daily', 'required', 'message', 'account_copy', 'account_deletion', 'account_deletion_parent'));


/* ---------- 2. What waits ---------- */

/**
 * content_is_held_for_moderation: whether an item must stay for now (S1-E10-03, S1-E10-09).
 *
 * Since S1-E13-11 an item also stays while an appeal about its case is open: without the item nobody
 * could decide the appeal.
 * Input: the kind of item and its ID. Returns: true while a case about it is open, an authority's order
 * keeps it, or an appeal against its case is open. Called by every purge and deletion job.
 */
create or replace function public.content_is_held_for_moderation(item_type public.reportable_type, item_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.cases
    where cases.item_type = content_is_held_for_moderation.item_type
      and cases.item_id = content_is_held_for_moderation.item_id
      and (cases.status = 'open' or cases.preserve_until > now()
           or exists (select 1 from public.appeals
                      join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
                      where statements_of_reasons.case_id = cases.id and appeals.status = 'open'))
  );
$$;

/**
 * delete_account_stories: deletes a person's stories, except what is held (S1-E13-03).
 *
 * Input: the account's user ID. Returns: nothing. Called by delete_account_data().
 */
create or replace function public.delete_account_stories(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: every chapter goes (its revisions, embeds, comments and likes with it), unless it is held or
  -- the whole story is: a case about a story is about its chapters too (S1-E13-11).
  delete from public.chapters
  where chapters.user_id = target_user_id
    and not public.content_is_held_for_moderation('chapter', chapters.id)
    and not public.content_is_held_for_moderation('story', chapters.story_id);
  -- Step 2: the public "copies a published work" notes on stories that are going.
  delete from public.copied_work_notes
  using public.stories
  where stories.id = copied_work_notes.story_id and stories.user_id = target_user_id
    and not public.content_is_held_for_moderation('story', stories.id)
    and not exists (select 1 from public.chapters where chapters.story_id = stories.id);
  -- Step 3: every story not held and with no kept chapter goes (tags, follows, plans with it).
  delete from public.stories
  where stories.user_id = target_user_id
    and not public.content_is_held_for_moderation('story', stories.id)
    and not exists (select 1 from public.chapters where chapters.story_id = stories.id);
  -- Step 4: a kept story stays out of sight.
  update public.stories set deleted_at = coalesce(stories.deleted_at, now())
  where stories.user_id = target_user_id;
end;
$$;

/**
 * banned_deletion_waits: why something of a banned account can't be deleted yet.
 *
 * Input: the banned account's user ID. Returns a list, empty when nothing waits:
 * - 'appeal': an open appeal; 'case': an open case; 'order': an authority's order keeps an item;
 * - 'notice': a notice about a child abuse image hasn't left yet; 'evidence': evidence about one is kept;
 * - 'email': a letter to this person is still on its way.
 * Internal: the nightly job and the staff page.
 */
create function public.banned_deletion_waits(target_user_id uuid)
returns text[]
language sql
stable
security definer
set search_path = ''
as $$
  select array_remove(array[
    case when exists (select 1 from public.appeals
                      where appeals.user_id = target_user_id and appeals.status = 'open') then 'appeal' end,
    case when exists (select 1 from public.cases
                      where cases.user_id = target_user_id and cases.status = 'open') then 'case' end,
    case when exists (select 1 from public.cases
                      where cases.user_id = target_user_id and cases.preserve_until > now()) then 'order' end,
    case when exists (select 1 from public.abuse_image_notices
                      where abuse_image_notices.user_id = target_user_id and abuse_image_notices.sent_at is null)
      then 'notice' end,
    case when exists (select 1 from public.abuse_image_evidence
                      where abuse_image_evidence.user_id = target_user_id) then 'evidence' end,
    case when exists (select 1 from public.email_outbox
                      where email_outbox.user_id = target_user_id and email_outbox.sent_at is null
                        and email_outbox.attempts < 5
                        and email_outbox.delivery in
                          ('required', 'account_copy', 'account_deletion', 'account_deletion_parent'))
      then 'email' end], null);
$$;


/* ---------- 3. The letter ---------- */

/**
 * banned_deletion_json: what the letter says about the deletion.
 *
 * Input: the banned account's user ID, and whether the letter goes to the parent. Returns { delete_on
 * (yyyy-mm-dd, Romanian time), reference (the data request, null when the person closed the account
 * themself), keep_years (null in a parent's letter), waits (an appeal, a case or an order is open), keeps_evidence (never in a
 * parent's letter), username (only in a parent's letter) }, or null when no deletion is planned.
 * Internal.
 */
create function public.banned_deletion_json(target_user_id uuid, is_for_parent boolean)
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
  from public.account_deletions as deletions
  cross join lateral (select public.banned_deletion_waits(target_user_id) as reasons) as waiting
  where deletions.user_id = target_user_id and deletions.letter_queued_at is not null
    and deletions.cancelled_at is null and deletions.completed_at is null;
$$;

/**
 * banned_deletion_email_items: the one part of the letter about the deletion.
 *
 * Input: the banned account's user ID, and whether the letter goes to the parent. Returns: a list with
 * one item, or an empty list (nothing is sent) when the deletion was stopped or the copy may not leave.
 * The person's letter holds a new copy link; the parent's never does. Called by email_worker_claim().
 */
create function public.banned_deletion_email_items(target_user_id uuid, is_for_parent boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  deletion jsonb := public.banned_deletion_json(target_user_id, is_for_parent);
  item jsonb := jsonb_build_object('kind', 'account_deletion', 'actors', '[]'::jsonb, 'actor_count', 0,
    'story', null, 'chapter', null, 'comment_excerpt', null, 'account_deletion', deletion);
  account_copy jsonb;
begin
  -- Step 1: a stopped deletion or a lifted ban needs no letter.
  if deletion is null or (public.live_ban_with_copy(target_user_id)).id is null then
    return '[]'::jsonb;
  end if;
  if is_for_parent then
    return jsonb_build_array(item);
  end if;
  -- Step 2: the copy goes first, so without its link there is no letter, and the deletion waits.
  account_copy := public.issue_banned_copy_link(target_user_id);
  if account_copy is null then
    return '[]'::jsonb;
  end if;
  return jsonb_build_array(item || jsonb_build_object('account_copy', account_copy));
end;
$$;

/**
 * email_worker_claim: hands the due emails to our email server (S1-E7-02).
 *
 * Since S1-E13-11 it also hands over the letters about the deletion of a banned account, and a person
 * whose account was already closing still gets the emails about the ban.
 * Input: the worker's key and how many. Returns: the emails. Raises: 42501 without the key.
 */
create or replace function public.email_worker_claim(worker_key text, batch_size integer default 50)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  queued public.email_outbox;
  recipient record;
  items jsonb;
  claimed jsonb := '[]'::jsonb;
  saved_claims text := current_setting('request.jwt.claims', true);
  is_always_sent boolean;
begin
  -- Step 1: only our worker may ask.
  if not public.email_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the oldest due emails nobody else is sending; a held one waits for its time.
  for queued in
    select * from public.email_outbox
    where email_outbox.sent_at is null and email_outbox.attempts < 5
      and (email_outbox.send_after is null or email_outbox.send_after <= now())
      and (email_outbox.claimed_at is null or email_outbox.claimed_at < now() - interval '15 minutes')
    order by coalesce(email_outbox.send_after, email_outbox.created_at)
    limit least(greatest(coalesce(batch_size, 50), 1), 100)
    for update skip locked
  loop
    -- A live account, or a closed one being told that it closed (INACTIVE-2).
    select users.email, profiles.locale into recipient
    from public.profiles join auth.users on users.id = profiles.id
    where profiles.id = queued.user_id
      and (profiles.deleted_at is null or public.is_account_closed_email(queued)
           -- A person who was already leaving when the ban came still gets the letters about it (S1-E13-11).
           or (queued.delivery in ('required', 'account_copy', 'account_deletion', 'account_deletion_parent')
               and (public.live_ban_with_copy(queued.user_id)).id is not null))
      and (users.email_confirmed_at is not null
           or queued.delivery in ('account_copy', 'account_deletion', 'account_deletion_parent'));
    if queued.delivery = 'account_deletion_parent' then
      -- The parent's own letter goes to the address in their agreement, in their language (S1-E13-11).
      select consent.parent_email::character varying as email, consent.language as locale into recipient
      from public.data_request_parent_consent(queued.user_id) as consent;
    end if;
    -- The recipient's own view: blocks, ratings and moderation as on their Notifications page.
    perform public.email_worker_act_as(queued.user_id);
    if queued.delivery = 'message' then
      items := public.message_email_items(queued);
    elsif queued.delivery = 'account_copy' then
      items := public.banned_copy_email_items(queued.user_id);
    elsif queued.delivery in ('account_deletion', 'account_deletion_parent') then
      items := public.banned_deletion_email_items(queued.user_id, queued.delivery = 'account_deletion_parent');
    else
      items := public.email_worker_items(queued);
    end if;
    -- Step 3: nothing to tell, or nobody to tell it to: close it without sending.
    if recipient.email is null or jsonb_array_length(items) = 0 then
      update public.email_outbox set sent_at = now() where email_outbox.id = queued.id;
      continue;
    end if;
    if queued.delivery = 'required' then
      items := public.with_ban_notice(queued.user_id, items);
    end if;
    update public.email_outbox set claimed_at = now(), attempts = queued.attempts + 1
    where email_outbox.id = queued.id;
    is_always_sent := queued.delivery in ('required', 'account_copy', 'account_deletion', 'account_deletion_parent');
    claimed := claimed || jsonb_build_object(
      'outbox_id', queued.id, 'to', recipient.email, 'language', coalesce(recipient.locale, 'ro'),
      'delivery', case when is_always_sent then 'required' else queued.delivery end, 'items', items,
      'unsubscribe_key', case when is_always_sent then null
                              else public.email_worker_unsubscribe_key(queued.user_id) end);
  end loop;
  perform public.email_worker_act_as(null, saved_claims);
  return claimed;
end;
$$;


/* ---------- 4. Planning, stopping and hurrying ---------- */

/**
 * queue_banned_deletion_letter: queues the letter about a deletion, once.
 *
 * Input: the banned account's user ID and the delivery ('account_deletion' or
 * 'account_deletion_parent'). Returns: nothing. Internal.
 */
create function public.queue_banned_deletion_letter(target_user_id uuid, letter_delivery text)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.email_outbox (user_id, delivery, notification_ids)
  select target_user_id, letter_delivery, '{}'
  where not exists (select 1 from public.email_outbox
                    where email_outbox.user_id = target_user_id and email_outbox.delivery = letter_delivery
                      and email_outbox.sent_at is null and email_outbox.attempts < 5);
$$;

/**
 * banned_deletion_date: when a deletion planned now happens.
 *
 * 14 days from now, but not after the request's deadline, and never before the new copy link has had
 * its seven days: the copy goes first (Vera, 23 Dec 2026).
 * Input: the request's deadline. Returns: the moment. Internal.
 */
create function public.banned_deletion_date(deadline date)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(
    now() + make_interval(days => public.keep_setting('banned_copy_link_days', 7)),
    least(now() + make_interval(days => public.keep_setting('banned_deletion_days', 14)),
          deadline::timestamp at time zone 'Europe/Bucharest'));
$$;

/**
 * admin_banned_deletion_target: the request behind an action, after every check the actions share.
 *
 * Input: the data request's ID, the staff member's note, and whether the request must still be open: a
 * planned deletion can be stopped after somebody closed the request too early. Returns: the request,
 * locked.
 * Raises: 42501 (not_allowed, or safeguarding when a case about a child needs safeguarding staff),
 * 23514 (no_such_request, request_closed, note, not_a_deletion, not_banned). Internal.
 */
create function public.admin_banned_deletion_target(target_request_id uuid, note_text text, must_be_open boolean)
returns public.data_requests
language plpgsql
security definer
set search_path = ''
as $$
declare
  request public.data_requests := public.admin_data_request_target(target_request_id, must_be_open);
begin
  if btrim(coalesce(note_text, '')) = '' then
    raise exception 'Write a note for the staff log.' using errcode = 'check_violation', hint = 'note';
  end if;
  if request.request_type <> 'delete' then
    raise exception 'This request isn''t about deletion.' using errcode = 'check_violation', hint = 'not_a_deletion';
  end if;
  if (public.live_ban_with_copy(request.user_id)).id is null then
    raise exception 'This account has no live ban.' using errcode = 'check_violation', hint = 'not_banned';
  end if;
  -- A case about a child: only safeguarding staff act, as for the copy (S1-E13-10).
  if public.banned_copy_checks(request.user_id) && array['case_open', 'child_image']
     and not public.staff_may('safeguarding', 'act') then
    raise exception 'Safeguarding staff handle this account.'
      using errcode = 'insufficient_privilege', hint = 'safeguarding';
  end if;
  return request;
end;
$$;

/**
 * admin_plan_banned_deletion: staff plan the deletion a banned person asked for.
 *
 * It records the copy check as sending a link does, sets the date and queues the letters. An account
 * that was already closing keeps its own row, so there is never a second deletion.
 * Input: the data request's ID and a note for the staff log. Returns: admin_banned_deletion().
 * Raises: as admin_banned_deletion_target(), and 23514 (identity_denied, identity_not_checked for a
 * parent who hasn't answered, already_planned, case_open).
 */
create function public.admin_plan_banned_deletion(target_request_id uuid, note_text text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  request public.data_requests := public.admin_banned_deletion_target(target_request_id, note_text, true);
  deletion public.account_deletions;
  deletes_at timestamptz := public.banned_deletion_date(public.data_request_deadline(request));
begin
  -- Step 1: whose wish it is. A parent answers first; the person's own letter is the check for the rest.
  if request.identity = 'denied' then
    raise exception 'The person says this request wasn''t theirs.'
      using errcode = 'check_violation', hint = 'identity_denied';
  end if;
  if request.goes_to_parent and request.identity <> 'confirmed' then
    raise exception 'Wait for the parent''s answer.' using errcode = 'check_violation', hint = 'identity_not_checked';
  end if;
  select * into deletion from public.account_deletions
  where account_deletions.user_id = request.user_id
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null
  for update;
  if deletion.letter_queued_at is not null then
    raise exception 'The deletion is already planned.' using errcode = 'check_violation', hint = 'already_planned';
  end if;
  -- Step 2: the copy may leave. Refused while a case about a child is undecided; the letter carries the link.
  perform public.record_banned_copy_check(request.user_id);
  -- Step 3: the date.
  if deletion.id is null then
    insert into public.account_deletions (user_id, delete_after, reason, data_request_id, letter_queued_at)
    values (request.user_id, deletes_at, 'banned_request', request.id, now());
  else
    update public.account_deletions
    set data_request_id = request.id, letter_queued_at = now(), delete_after = deletes_at
    where account_deletions.id = deletion.id;
  end if;
  -- Step 4: the letters, and the staff log.
  perform public.queue_banned_deletion_letter(request.user_id, 'account_deletion');
  if request.goes_to_parent then
    perform public.queue_banned_deletion_letter(request.user_id, 'account_deletion_parent');
  end if;
  perform public.log_staff_action('banned_deletion.planned', 'data_requests', request.id::text, request.user_id,
    btrim(note_text), null, jsonb_build_object('delete_after', deletes_at));
  return public.admin_banned_deletion(request.id);
end;
$$;

/**
 * record_banned_copy_check: keeps what staff checked before a copy link leaves (S1-E13-10).
 *
 * Shared by "send a new link" and "plan the deletion", because both letters hold a link.
 * Input: the banned account's user ID, with a live ban. Returns: the reasons that were checked, or null.
 * Raises: 23514 (case_open) while a case about a child is undecided. Internal; the caller checks the role.
 */
create function public.record_banned_copy_check(target_user_id uuid)
returns text[]
language plpgsql
security definer
set search_path = ''
as $$
declare
  ban public.sanctions := public.live_ban_with_copy(target_user_id);
  checks text[] := public.banned_copy_checks(target_user_id);
begin
  if 'case_open' = any (checks) then
    raise exception 'Decide the case first, and let its notice leave.'
      using errcode = 'check_violation', hint = 'case_open';
  end if;
  -- Nothing to check is kept as null, so an ordinary link never opens the door for a later case.
  if cardinality(checks) = 0 then
    checks := null;
  end if;
  insert into public.banned_account_copy_links as links (user_id, sanction_id, checked_for, checked_at, checked_by_user_id)
  values (target_user_id, ban.id, checks, case when checks is not null then now() end,
          case when checks is not null then (select auth.uid()) end)
  on conflict (sanction_id) do update set checked_for = excluded.checked_for,
    checked_at = excluded.checked_at, checked_by_user_id = excluded.checked_by_user_id;
  return checks;
end;
$$;

/**
 * admin_send_banned_copy: staff send a banned person a new link (S1-E13-10).
 *
 * Input: the account's user ID and a note for the staff log. Returns: nothing. Raises: 42501
 * (safeguarding), 23514 (note, not_banned, case_open).
 */
create or replace function public.admin_send_banned_copy(target_user_id uuid, note_text text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  ban public.sanctions;
  checks text[];
begin
  -- Step 1: who may send it, and with a note.
  if not public.may_send_banned_copy() then
    raise exception 'Only moderation and support staff can send the link.' using errcode = 'insufficient_privilege';
  end if;
  if btrim(coalesce(note_text, '')) = '' then
    raise exception 'Write what you checked.' using errcode = 'check_violation', hint = 'note';
  end if;
  ban := public.live_ban_with_copy(target_user_id);
  if ban.id is null then
    raise exception 'This account has no live ban.' using errcode = 'check_violation', hint = 'not_banned';
  end if;
  -- Step 2: a case about a child decides first; then only safeguarding staff send the link. The case
  -- comes after the permission, so nobody else learns that there is one.
  if public.banned_copy_checks(target_user_id) && array['case_open', 'child_image']
     and not public.staff_may('safeguarding', 'act') then
    raise exception 'Safeguarding staff check this copy first.'
      using errcode = 'insufficient_privilege', hint = 'safeguarding';
  end if;
  checks := public.record_banned_copy_check(target_user_id);
  -- Step 3: the letter. One waiting letter is enough; one that failed five times is over, so staff can
  -- try again.
  insert into public.email_outbox (user_id, delivery, notification_ids)
  select target_user_id, 'account_copy', '{}'
  where not exists (select 1 from public.email_outbox
                    where email_outbox.user_id = target_user_id and email_outbox.delivery = 'account_copy'
                      and email_outbox.sent_at is null and email_outbox.attempts < 5);
  perform public.log_staff_action('banned_copy.link_sent', 'sanctions', ban.id::text, target_user_id,
    btrim(note_text), null, jsonb_build_object('checks', checks));
end;
$$;

/**
 * restore_closing_account: brings back what closing an account hid, and ends its deletion.
 *
 * Input: the open deletion. Returns: nothing. Internal: the person's own "Keep account", and staff who
 * stop a banned person's deletion (the ban still hides everything).
 */
create function public.restore_closing_account(deletion public.account_deletions)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: the account, its stories, comments, posts and threads come back.
  update public.profiles set deleted_at = null where profiles.id = deletion.user_id;
  update public.stories set deleted_at = null
  where stories.user_id = deletion.user_id and stories.deleted_at = deletion.requested_at;
  update public.comments set deleted_at = null, deleted_by = null
  where comments.user_id = deletion.user_id and comments.deleted_at = deletion.requested_at;
  update public.forum_posts set deleted_at = null
  where forum_posts.user_id = deletion.user_id and forum_posts.deleted_at = deletion.requested_at;
  update public.forum_threads set deleted_at = null
  where forum_threads.user_id = deletion.user_id and forum_threads.deleted_at = deletion.requested_at;
  -- Step 2: the deletion is closed as cancelled.
  update public.account_deletions set cancelled_at = now() where account_deletions.id = deletion.id;
end;
$$;

/**
 * cancel_account_deletion: "Keep account": the signed-in person stops the deletion (S1-E13-03).
 *
 * Returns: { outcome: ok | not_found }. Raises: 42501 signed out.
 */
create or replace function public.cancel_account_deletion()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  request public.account_deletions;
begin
  if caller_id is null then
    raise exception 'Sign in first.' using errcode = 'insufficient_privilege', hint = 'signed_out';
  end if;
  select * into request from public.account_deletions
  where account_deletions.user_id = caller_id
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null
  for update;
  if not found then
    return jsonb_build_object('outcome', 'not_found');
  end if;
  perform public.restore_closing_account(request);
  return jsonb_build_object('outcome', 'ok');
end;
$$;

/**
 * admin_change_banned_deletion: staff stop a planned deletion, or let it happen the next night.
 *
 * "stop" is for a person who takes the request back or never made it. "hurry" is for a person who wrote
 * that the copy is safe: there is nothing left to wait for (Vera, 23 Dec 2026).
 * Input: the data request's ID, 'stop' or 'hurry', and a note for the staff log. Returns:
 * admin_banned_deletion(). Raises: as admin_banned_deletion_target(), and 23514 (not_planned,
 * already_deleted, copy_not_opened, refused for another word).
 */
create function public.admin_change_banned_deletion(target_request_id uuid, wanted_change text, note_text text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  request public.data_requests := public.admin_banned_deletion_target(target_request_id, note_text, false);
  deletion public.account_deletions;
  link public.banned_account_copy_links;
begin
  -- Step 1: a deletion that is planned and hasn't happened.
  select * into deletion from public.account_deletions
  where account_deletions.data_request_id = request.id and account_deletions.cancelled_at is null
  for update;
  if deletion.id is null then
    raise exception 'No deletion is planned.' using errcode = 'check_violation', hint = 'not_planned';
  end if;
  if deletion.content_deleted_at is not null then
    raise exception 'The content is already deleted.' using errcode = 'check_violation', hint = 'already_deleted';
  end if;
  -- Step 2: the change.
  if wanted_change = 'stop' then
    perform public.restore_closing_account(deletion);
  elsif wanted_change = 'hurry' then
    -- Only after the link was opened: a person who never opened it can't have the copy.
    select * into link from public.banned_account_copy_links as links
    where links.sanction_id = (public.live_ban_with_copy(request.user_id)).id;
    if link.opened_at is null then
      raise exception 'The copy was never opened.' using errcode = 'check_violation', hint = 'copy_not_opened';
    end if;
    update public.account_deletions
    set delete_after = greatest(now(), account_deletions.requested_at + interval '1 second')
    where account_deletions.id = deletion.id;
  else
    raise exception 'Unknown change.' using errcode = 'check_violation';
  end if;
  perform public.log_staff_action('banned_deletion.' || case wanted_change when 'stop' then 'stopped' else 'hurried' end,
    'data_requests', request.id::text, request.user_id, btrim(note_text),
    jsonb_build_object('delete_after', deletion.delete_after), null);
  return public.admin_banned_deletion(request.id);
end;
$$;

/**
 * admin_banned_deletion: where the deletion of a banned account stands, for the data request's page.
 *
 * Input: the data request's ID. Returns: null when the request isn't about deletion or the account has
 * no live ban with the switch on, else { checks (as admin_banned_copy()), may_act, is_planned,
 * delete_after, letter_sent_at, copy_opened_at, content_deleted_at, completed_at, waits }. Staff without
 * the safeguarding permission see 'safeguarding' instead of anything about a child abuse image.
 * Raises: 42501 without the data requests permission.
 */
create function public.admin_banned_deletion(target_request_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  request public.data_requests;
  ban public.sanctions;
  deletion public.account_deletions;
  link public.banned_account_copy_links;
  checks text[];
  waits text[];
  is_hidden boolean;
begin
  if not public.staff_may('data_requests', 'act') then
    raise exception 'You can''t handle data requests.' using errcode = 'insufficient_privilege', hint = 'not_allowed';
  end if;
  select * into request from public.data_requests where data_requests.id = target_request_id;
  ban := public.live_ban_with_copy(request.user_id);
  if ban.id is null or request.request_type <> 'delete' then
    return null;
  end if;
  -- Step 1: the planned deletion and the link in its letter.
  select * into deletion from public.account_deletions
  where account_deletions.data_request_id = request.id and account_deletions.cancelled_at is null
  order by account_deletions.requested_at desc limit 1;
  select * into link from public.banned_account_copy_links as links
  where links.sanction_id = ban.id and links.sent_at >= deletion.letter_queued_at;
  -- Step 2: what holds it back, without telling who may not know about a child abuse image.
  checks := public.banned_copy_checks(request.user_id);
  waits := public.banned_deletion_waits(request.user_id);
  is_hidden := checks && array['case_open', 'child_image'] and not public.staff_may('safeguarding', 'act');
  if is_hidden then
    checks := array['safeguarding'];
    waits := array['safeguarding'];
  end if;
  return jsonb_build_object(
    'checks', to_jsonb(checks), 'waits', to_jsonb(waits),
    'may_act', not is_hidden and (request.state = 'open' or deletion.id is not null),
    'is_planned', deletion.id is not null,
    'delete_after', deletion.delete_after,
    'letter_sent_at', link.sent_at, 'copy_opened_at', link.opened_at,
    'content_deleted_at', deletion.content_deleted_at, 'completed_at', deletion.completed_at);
end;
$$;


/* ---------- 5. The nightly job ---------- */

/**
 * delete_banned_account_content: deletes everything a banned person made, except what is held.
 *
 * It differs from "Delete my account" in two ways (Laura and Vera, 23 Dec 2026): forum posts lose their
 * words instead of staying as "Deleted account", and archived stories go too. A thread with other
 * people's posts keeps its place and its title, so that they keep their discussion.
 * Input: the banned account's user ID. Returns: nothing. Internal: delete_banned_accounts().
 */
create function public.delete_banned_account_content(target_user_id uuid)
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
  update public.profiles set pen_name = null, bio = '', headline = '', website_url = null
  where profiles.id = target_user_id;
end;
$$;

/**
 * delete_account_rows: deletes a person's content and every other row of theirs, except what is held.
 *
 * It follows account_deletion_rules(), the one list. Taken out of delete_account_data() so that a banned
 * account's content can go before its sign-in address (S1-E13-11).
 * Input: the account's user ID. Returns: nothing. Internal.
 */
create function public.delete_account_rows(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  rule record;
begin
  -- Step 1: the content, keeping only what a case holds.
  perform public.delete_account_stories(target_user_id);
  perform public.delete_account_conversation(target_user_id);
  perform public.delete_account_forum_posts(target_user_id);
  -- Step 2: follows and blocks, both ways.
  delete from public.follows_users
  where follows_users.user_id = target_user_id or follows_users.followed_user_id = target_user_id;
  delete from public.blocks
  where blocks.user_id = target_user_id or blocks.blocked_user_id = target_user_id;
  -- Step 3: every other row of the person's, children before parents.
  for rule in
    select rules.table_name from public.account_deletion_rules() as rules
    where rules.action = 'delete' order by rules.step, rules.table_name
  loop
    execute format('delete from public.%I where user_id = $1', rule.table_name) using target_user_id;
  end loop;
end;
$$;

/**
 * delete_account_data: deletes a closed account for good (S1-E13-03).
 *
 * Input: the account's user ID. Returns: nothing. Called by purge_closed_accounts().
 */
create or replace function public.delete_account_data(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform public.delete_account_rows(target_user_id);
  perform public.erase_closed_account(target_user_id);
end;
$$;

/**
 * plan_closing_banned_accounts: a person who had asked to delete the account before the ban.
 *
 * They asked already, so nobody at the desk plans it again: they get the same letter with the copy, and
 * their date moves only if the copy link needs its days. Accounts whose copy needs a check by staff wait
 * for that check (S1-E13-10). Returns: how many letters were queued. Internal: delete_banned_accounts().
 */
create function public.plan_closing_banned_accounts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  closing public.account_deletions;
  link public.banned_account_copy_links;
  planned integer := 0;
begin
  for closing in
    select * from public.account_deletions
    where account_deletions.reason = 'requested' and account_deletions.letter_queued_at is null
      and account_deletions.cancelled_at is null and account_deletions.completed_at is null
      and (public.live_ban_with_copy(account_deletions.user_id)).id is not null
    for update
  loop
    select * into link from public.banned_account_copy_links as links
    where links.sanction_id = (public.live_ban_with_copy(closing.user_id)).id;
    continue when not public.banned_copy_may_go(closing.user_id, link.checked_for, link.checked_at);
    update public.account_deletions
    set letter_queued_at = now(),
        delete_after = greatest(account_deletions.delete_after,
          now() + make_interval(days => public.keep_setting('banned_copy_link_days', 7)))
    where account_deletions.id = closing.id;
    perform public.queue_banned_deletion_letter(closing.user_id, 'account_deletion');
    planned := planned + 1;
  end loop;
  return planned;
end;
$$;

/**
 * delete_banned_accounts: the nightly job that carries out the planned deletions of banned accounts.
 *
 * An account's content goes when its date has come, the letter has left, and the copy link in it is used
 * or over. Held items stay, and the job tries again every night. When nothing waits any more, the
 * sign-in address and the rest of the profile go too, and the deletion is done. The ban, its case and
 * the scrambled email address stay (S1-E13-12).
 * Returns: how many accounts lost their content tonight. Does nothing while the switch is off.
 */
create function public.delete_banned_accounts()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  deletion public.account_deletions;
  link public.banned_account_copy_links;
  waits text[];
  deleted_count integer := 0;
begin
  perform public.plan_closing_banned_accounts();
  for deletion in
    select * from public.account_deletions
    where account_deletions.letter_queued_at is not null and account_deletions.delete_after <= now()
      and account_deletions.cancelled_at is null and account_deletions.completed_at is null
      and (public.live_ban_with_copy(account_deletions.user_id)).id is not null
    order by account_deletions.delete_after
    for update skip locked
  loop
    -- Step 1: the copy went first, and no letter is still on its way.
    select * into link from public.banned_account_copy_links as links
    where links.sanction_id = (public.live_ban_with_copy(deletion.user_id)).id;
    waits := public.banned_deletion_waits(deletion.user_id);
    continue when 'email' = any (waits);
    continue when deletion.content_deleted_at is null
      and (link.sent_at is null or link.sent_at < deletion.letter_queued_at
           or public.banned_copy_link_state(link) not in ('used', 'expired'));
    -- Step 2: the content. What is held stays, and goes on a later night.
    perform public.delete_banned_account_content(deletion.user_id);
    if deletion.content_deleted_at is null then
      deleted_count := deleted_count + 1;
    end if;
    -- Step 3: the sign-in address, once no outcome has to reach the person any more.
    if cardinality(waits) = 0 then
      perform public.erase_closed_account(deletion.user_id);
    end if;
    update public.account_deletions
    set content_deleted_at = coalesce(account_deletions.content_deleted_at, now()),
        completed_at = case when cardinality(waits) = 0 then now() end
    where account_deletions.id = deletion.id;
  end loop;
  return deleted_count;
end;
$$;

-- After purge-closed-accounts (03:05), which leaves banned accounts alone.
select cron.schedule('delete-banned-accounts', '15 3 * * *', 'select public.delete_banned_accounts()');


/* ---------- 6. A lifted ban stops the deletion ---------- */

/**
 * stop_deletion_of_lifted_ban: when a ban is lifted, a deletion that staff planned stops.
 *
 * The person is back in and can delete the account themself (Vera, 23 Dec 2026). A deletion the person
 * had started before the ban goes on: that was their own choice.
 * Trigger on sanctions, after an update that sets lifted_at.
 */
create function public.stop_deletion_of_lifted_ban()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.account_deletions set cancelled_at = now()
  where account_deletions.user_id = new.user_id and account_deletions.reason = 'banned_request'
    and account_deletions.cancelled_at is null and account_deletions.completed_at is null;
  return null;
end;
$$;

create trigger sanctions_stop_deletion_of_lifted_ban
  after update of lifted_at on public.sanctions
  for each row when (new.kind = 'ban' and old.lifted_at is null and new.lifted_at is not null)
  execute function public.stop_deletion_of_lifted_ban();


/* ---------- 7. Who may call what ---------- */

comment on function public.banned_deletion_waits(uuid) is 'Internal: why something of a banned account can''t be deleted yet (S1-E13-11).';
comment on function public.banned_deletion_json(uuid, boolean) is 'Internal: what the letter says about the deletion of a banned account (S1-E13-11).';
comment on function public.banned_deletion_email_items(uuid, boolean) is 'Internal: the letter about the deletion of a banned account (S1-E13-11).';
comment on function public.queue_banned_deletion_letter(uuid, text) is 'Internal: queues the letter about the deletion of a banned account, once (S1-E13-11).';
comment on function public.banned_deletion_date(date) is 'Internal: when the deletion of a banned account planned now happens (S1-E13-11).';
comment on function public.admin_banned_deletion_target(uuid, text, boolean) is 'Internal: the checks every action on a banned person''s deletion shares (S1-E13-11).';
comment on function public.record_banned_copy_check(uuid) is 'Internal: keeps what staff checked before a copy link leaves (S1-E13-11).';
comment on function public.restore_closing_account(public.account_deletions) is 'Internal: brings back what closing an account hid (S1-E13-11).';
comment on function public.delete_banned_account_content(uuid) is 'Internal: deletes everything a banned person made, except what is held (S1-E13-11).';
comment on function public.delete_account_rows(uuid) is 'Internal: deletes a person''s rows by account_deletion_rules(), except what is held (S1-E13-11).';
comment on function public.plan_closing_banned_accounts() is 'Internal: queues the letter to people who were already leaving when the ban came (S1-E13-11).';
comment on function public.delete_banned_accounts() is 'Nightly: carries out the planned deletions of banned accounts (S1-E13-11).';
comment on function public.stop_deletion_of_lifted_ban() is 'Trigger: a lifted ban stops a deletion that staff planned (S1-E13-11).';
comment on function public.admin_plan_banned_deletion(uuid, text) is 'Staff: plans the deletion a banned person asked for, with a note (S1-E13-11).';
comment on function public.admin_change_banned_deletion(uuid, text, text) is 'Staff: stops a banned person''s planned deletion, or lets it happen the next night, with a note (S1-E13-11).';
comment on function public.admin_banned_deletion(uuid) is 'Staff: where the deletion of a banned account stands (S1-E13-11).';
comment on function public.cancel_account_deletion() is '"Keep account": the signed-in person stops the deletion (S1-E13-03).';
comment on function public.delete_account_data(uuid) is 'Internal: deletes a closed account for good (S1-E13-03, S1-E13-11).';
comment on function public.content_is_held_for_moderation(public.reportable_type, uuid) is 'Internal: whether an open case, an open appeal or an authority''s order keeps an item (S1-E10-03, S1-E10-09, S1-E13-11).';

revoke execute on function public.banned_deletion_waits(uuid) from public, anon, authenticated;
revoke execute on function public.banned_deletion_json(uuid, boolean) from public, anon, authenticated;
revoke execute on function public.banned_deletion_email_items(uuid, boolean) from public, anon, authenticated;
revoke execute on function public.queue_banned_deletion_letter(uuid, text) from public, anon, authenticated;
revoke execute on function public.banned_deletion_date(date) from public, anon, authenticated;
revoke execute on function public.admin_banned_deletion_target(uuid, text, boolean) from public, anon, authenticated;
revoke execute on function public.record_banned_copy_check(uuid) from public, anon, authenticated;
revoke execute on function public.restore_closing_account(public.account_deletions) from public, anon, authenticated;
revoke execute on function public.delete_banned_account_content(uuid) from public, anon, authenticated;
revoke execute on function public.delete_account_rows(uuid) from public, anon, authenticated;
revoke execute on function public.plan_closing_banned_accounts() from public, anon, authenticated;
revoke execute on function public.delete_banned_accounts() from public, anon, authenticated;
revoke execute on function public.stop_deletion_of_lifted_ban() from public, anon, authenticated;
revoke execute on function public.admin_plan_banned_deletion(uuid, text) from public, anon;
grant execute on function public.admin_plan_banned_deletion(uuid, text) to authenticated;
revoke execute on function public.admin_change_banned_deletion(uuid, text, text) from public, anon;
grant execute on function public.admin_change_banned_deletion(uuid, text, text) to authenticated;
revoke execute on function public.admin_banned_deletion(uuid) from public, anon;
grant execute on function public.admin_banned_deletion(uuid) to authenticated;

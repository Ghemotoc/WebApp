/*
 * S1-E10-30: staff record an appeal that came by email (Oscar, BUILD ORDER, 23 Dec 2026; DSA art. 20;
 * Terms, section 9).
 *
 * Why: a banned person can't sign in, so the email about the ban says "To appeal, reply to this email".
 * Until now only a signed-in person could open an appeal, so such a reply had no number, no second
 * moderator and nothing that made the deletion of the account wait.
 *
 * What it does:
 * 1. Moderation and support staff open the banned account and paste the message. The appeal joins the
 *    same queue as every other appeal: another moderator decides it where possible, and the item it is
 *    about and the sign-in address wait for the decision (banned_deletion_waits(), S1-E13-11).
 * 2. The day the email arrived decides whether it was in time, never the day staff recorded it.
 * 3. The person gets the outcome by email: the answer, staff's words and the other ways to complain
 *    (DSA art. 20(5)). An account whose address is already deleted gets it by hand from the mailbox,
 *    and the queue says so.
 * It doesn't wait for the switch `banned_account_rights`: the right to appeal applies today.
 * Test: supabase/tests/database/639-appeals-by-email.test.sql.
 */

/* ---------- 1. What an appeal by email keeps ---------- */

alter table public.appeals
  add column received_on date,
  add column recorded_by_user_id uuid references public.profiles(id),
  add constraint appeals_received_fields_go_together
    check ((received_on is null) = (recorded_by_user_id is null));

comment on column public.appeals.received_on is
  'The day an appeal arrived by email, as staff typed it; null when the person sent it on the site (S1-E10-30).';
comment on column public.appeals.recorded_by_user_id is
  'The staff member who recorded an appeal that came by email; staff only, never shown publicly (rule 15; S1-E10-30).';

create index appeals_recorded_by_user_id_fk_idx on public.appeals (recorded_by_user_id);

-- "appeal_outcome" is the answer to an appeal of a person who can't sign in to read it.
alter table public.email_outbox drop constraint email_outbox_delivery_is_known;
alter table public.email_outbox add constraint email_outbox_delivery_is_known
  check (delivery in ('instant', 'daily', 'required', 'message', 'account_copy', 'account_deletion',
                      'account_deletion_parent', 'appeal_outcome'));


/* ---------- 2. Recording it ---------- */

/**
 * ban_statement_of: the statement of reasons for an account's live ban.
 *
 * Input: the account's user ID. Returns: the newest statement about that ban, or an empty row when there
 * is no live ban or the person hasn't been told yet (a notice that waits for the police). Internal.
 */
create function public.ban_statement_of(target_user_id uuid)
returns public.statements_of_reasons
language sql
stable
security definer
set search_path = ''
as $$
  select statements.* from public.active_sanction(target_user_id, 'ban') as ban
  join public.statements_of_reasons as statements
    on statements.user_id = ban.user_id and statements.action = 'ban'
    and (statements.sanction_id = ban.id or statements.case_id = ban.case_id)
  order by statements.issued_at desc
  limit 1;
$$;

revoke execute on function public.ban_statement_of(uuid) from public, anon, authenticated;
comment on function public.ban_statement_of(uuid) is
  'Internal: the statement of reasons for an account''s live ban (S1-E10-30).';

/**
 * account_has_email: whether an account still has its own address.
 *
 * Input: the account's user ID. Returns: false once erase_closed_account() replaced it. Internal.
 */
create function public.account_has_email(target_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from auth.users
                 where users.id = target_user_id and users.email is not null
                   and users.email not like '%@deleted.invalid');
$$;

revoke execute on function public.account_has_email(uuid) from public, anon, authenticated;
comment on function public.account_has_email(uuid) is
  'Internal: whether an account still has its own email address (S1-E10-30).';

/**
 * admin_ban_appeal: what staff need to record an appeal against an account's ban.
 *
 * Input: the account's user ID.
 * Returns: { decided_on and appeal_until (yyyy-mm-dd, Romanian time; null when the person hasn't been told
 *   about the ban yet), has_email (false when the answer must go by hand), appeal (the newest appeal
 *   against this ban: { reference, status, sent_on }, or null) }, or null when the account has no live ban.
 *   It never says that a case is about a child: support staff can't see those (S1-E10-10).
 * Errors: insufficient_privilege for anyone but moderation and support staff.
 */
create function public.admin_ban_appeal(target_user_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  statement public.statements_of_reasons;
begin
  if not public.may_send_banned_copy() then
    raise exception 'Only moderation and support staff can see this.' using errcode = 'insufficient_privilege';
  end if;
  if (public.active_sanction(target_user_id, 'ban')).id is null then
    return null;
  end if;
  statement := public.ban_statement_of(target_user_id);
  return jsonb_build_object(
    'decided_on', (statement.issued_at at time zone 'Europe/Bucharest')::date,
    'appeal_until', (statement.appeal_until at time zone 'Europe/Bucharest')::date,
    'has_email', public.account_has_email(target_user_id),
    'appeal', (select jsonb_build_object('reference', appeals.reference, 'status', appeals.status,
                 'sent_on', coalesce(appeals.received_on, (appeals.created_at at time zone 'Europe/Bucharest')::date))
               from public.appeals where appeals.statement_id = statement.id
               order by appeals.created_at desc limit 1));
end;
$$;

revoke execute on function public.admin_ban_appeal(uuid) from public, anon;
grant execute on function public.admin_ban_appeal(uuid) to authenticated;
comment on function public.admin_ban_appeal(uuid) is
  'Staff: whether an appeal against an account''s ban can be recorded, and the newest one (S1-E10-30).';

/**
 * admin_record_appeal: staff record an appeal against a ban that came by email.
 *
 * Inputs: the banned account's user ID; received_on, the day the email arrived; explanation, the
 *   person's words, 4,000 characters at most.
 * Returns: { reference }, the appeal's number.
 * Errors: insufficient_privilege for anyone but moderation and support staff; check_violation with a hint:
 *   not_banned, not_told (the person hasn't been told about the ban yet), received_on (missing, in the
 *   future or before the decision), too_late (after the last day the email about the ban gave),
 *   explanation (empty or too long), already_open.
 * Next: the appeals queue, then admin_decide_appeal().
 */
create function public.admin_record_appeal(target_user_id uuid, received_on date, explanation text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  statement public.statements_of_reasons;
  clean_explanation text := btrim(coalesce(explanation, ''));
  saved public.appeals;
begin
  -- Step 1: who may record it, and a live ban that the person was told about.
  if not public.may_send_banned_copy() then
    raise exception 'Only moderation and support staff can record an appeal.' using errcode = 'insufficient_privilege';
  end if;
  if (public.active_sanction(target_user_id, 'ban')).id is null then
    raise exception 'This account has no live ban.' using errcode = 'check_violation', hint = 'not_banned';
  end if;
  statement := public.ban_statement_of(target_user_id);
  if statement.id is null then
    raise exception 'The person was not told about the ban yet.' using errcode = 'check_violation', hint = 'not_told';
  end if;
  -- Step 2: the day the email arrived, in time (six months; the email about the ban names the last day).
  if admin_record_appeal.received_on is null
     or admin_record_appeal.received_on > (now() at time zone 'Europe/Bucharest')::date
     or admin_record_appeal.received_on < (statement.issued_at at time zone 'Europe/Bucharest')::date then
    raise exception 'Choose the day the email arrived.' using errcode = 'check_violation', hint = 'received_on';
  end if;
  if admin_record_appeal.received_on > (statement.appeal_until at time zone 'Europe/Bucharest')::date then
    raise exception 'The email arrived after the last day to appeal.' using errcode = 'check_violation', hint = 'too_late';
  end if;
  -- Step 3: the person's words, and one open appeal at a time.
  if clean_explanation = '' or char_length(clean_explanation) > 4000 then
    raise exception 'Paste the message, in at most 4,000 characters.' using errcode = 'check_violation', hint = 'explanation';
  end if;
  insert into public.appeals (reference, user_id, statement_id, explanation, original_decider_user_id,
    received_on, recorded_by_user_id)
  values ('A-' || lpad(nextval('public.appeal_reference_seq')::text, 6, '0'), target_user_id, statement.id,
    clean_explanation, public.decider_of_statement(statement), admin_record_appeal.received_on, (select auth.uid()))
  on conflict (statement_id) where status = 'open' do nothing
  returning * into saved;
  if saved.id is null then
    raise exception 'An appeal against this ban is already open.' using errcode = 'check_violation', hint = 'already_open';
  end if;
  -- Step 4: the staff log, without the person's words.
  perform public.log_staff_action('appeal.recorded', 'appeals', saved.id::text, target_user_id, null, null,
    jsonb_build_object('reference', saved.reference, 'statement', statement.reference, 'received_on', saved.received_on));
  return jsonb_build_object('reference', saved.reference);
end;
$$;

revoke execute on function public.admin_record_appeal(uuid, date, text) from public, anon;
grant execute on function public.admin_record_appeal(uuid, date, text) to authenticated;
comment on function public.admin_record_appeal(uuid, date, text) is
  'Staff: records an appeal against a ban that came by email (S1-E10-30; DSA art. 20).';


/* ---------- 3. The queue says how the appeal came and how the answer goes ---------- */

/**
 * appeal_needs_email: whether the person can only learn the outcome by email.
 *
 * Input: the appeal. Returns: true for an appeal that came by email, and for a person who was banned after
 * appealing on the site, because neither can sign in to read it. Internal.
 */
create function public.appeal_needs_email(target public.appeals)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target.recorded_by_user_id is not null
    or (public.active_sanction(target.user_id, 'ban')).id is not null;
$$;

revoke execute on function public.appeal_needs_email(public.appeals) from public, anon, authenticated;
comment on function public.appeal_needs_email(public.appeals) is
  'Internal: whether the outcome of an appeal must go by email, because the person can''t sign in (S1-E10-30).';

drop function public.admin_appeals_queue(public.appeal_status);

/**
 * admin_appeals_queue: appeals for staff, open ones oldest first, then decided ones newest first.
 * Inputs: status_filter (open, upheld, overturned; null for all).
 * Returns: one row per appeal the caller may see, with who may decide each and, since QA-7,
 *   whether the original decider decided it, whether the owner still has to review it and
 *   whether the caller (an owner) may mark it reviewed. Since S1-E10-30 also the day an appeal came by
 *   email, who recorded it, and answer_by: 'email' when the site emails the outcome, 'hand' when the
 *   account has no address any more, null when the person reads it on the site.
 * Errors: insufficient_privilege for anyone who doesn't decide appeals.
 */
create function public.admin_appeals_queue(status_filter public.appeal_status default null)
returns table (
  id uuid, reference text, status public.appeal_status, statement_reference text,
  statement_action public.statement_action, item_summary text, case_reference text,
  appellant_handle text, explanation text, created_at timestamptz, original_decider_handle text,
  may_decide boolean, decided_by_handle text, decided_at timestamptz, decision_note text,
  message_to_person text, decided_by_original_decider boolean, needs_owner_review boolean,
  may_mark_reviewed boolean, received_on date, recorded_by_handle text, answer_by text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_is_owner boolean;
begin
  -- Step 1: only staff who decide appeals.
  if not public.staff_may('appeals', 'act') then
    raise exception 'Only staff who decide appeals can see them.' using errcode = 'insufficient_privilege';
  end if;
  caller_is_owner := public.is_staff('owner');
  -- Step 2: the appeals the caller may see (safeguarding ones need that permission).
  return query
    select appeals.id, appeals.reference, appeals.status, statements_of_reasons.reference,
      statements_of_reasons.action, statements_of_reasons.item_summary, cases.reference,
      appellant.handle, appeals.explanation, appeals.created_at, original.handle,
      appeals.status = 'open' and (appeals.original_decider_user_id is distinct from (select auth.uid())
                                   or not public.another_appeals_decider_exists()),
      decider.handle, appeals.decided_at, appeals.decision_note, appeals.message_to_person,
      appeals.decided_by_original_decider,
      appeals.decided_by_original_decider and appeals.owner_reviewed_at is null,
      caller_is_owner and appeals.decided_by_original_decider and appeals.owner_reviewed_at is null,
      appeals.received_on, recorder.handle,
      case when appeals.status <> 'open' or not public.appeal_needs_email(appeals) then null
           when public.account_has_email(appeals.user_id) then 'email' else 'hand' end
    from public.appeals
    join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
    join public.profiles as appellant on appellant.id = appeals.user_id
    left join public.cases on cases.id = statements_of_reasons.case_id
    left join public.profiles as original on original.id = appeals.original_decider_user_id
    left join public.profiles as recorder on recorder.id = appeals.recorded_by_user_id
    left join public.profiles as decider on decider.id = appeals.decided_by_user_id
    where public.may_see_case(coalesce(cases.is_safeguarding, false))
      and (status_filter is null or appeals.status = status_filter)
    order by (appeals.status <> 'open'), case when appeals.status = 'open' then appeals.created_at end,
      appeals.decided_at desc;
end;
$$;

comment on function public.admin_appeals_queue(public.appeal_status) is
  'Staff: appeals, open ones oldest first, with who may decide each, the owner''s review and how the answer goes (S1-E10-07, QA-7, S1-E10-30).';
revoke execute on function public.admin_appeals_queue(public.appeal_status) from public, anon;
grant execute on function public.admin_appeals_queue(public.appeal_status) to authenticated;


/* ---------- 4. The outcome goes by email ---------- */

/**
 * admin_decide_appeal: a moderator upholds or overturns an appeal (S1-E10-07; DSA art. 20).
 * Inputs: target_appeal_id; outcome ('upheld' or 'overturned'); note_text (for the team);
 *   message_to_person (what the person reads, up to 4,000 characters).
 * Returns: true.
 * Errors: insufficient_privilege (no permission, can't see the case, or the original decider
 *   while someone else could decide); check_violation (decided already, or a missing field).
 * Since QA-7: when the original decider decides it (nobody else could), the appeal is marked
 *   decided_by_original_decider and the audit row says same_decider, for the owner to review.
 * Since S1-E10-30: a person who can't sign in gets the outcome by email.
 */
create or replace function public.admin_decide_appeal(
  target_appeal_id uuid,
  outcome public.appeal_status,
  note_text text,
  message_to_person text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  appeal public.appeals;
  statement public.statements_of_reasons;
  is_same_decider boolean;
  needs_email boolean;
begin
  -- Step 1: may decide appeals, may see this one, and it's open.
  select * into appeal from public.appeals where id = target_appeal_id for update;
  select * into statement from public.statements_of_reasons where id = appeal.statement_id;
  if appeal.id is null or not public.staff_may('appeals', 'act') or not public.may_see_case(coalesce(
      (select cases.is_safeguarding from public.cases where cases.id = statement.case_id), false)) then
    raise exception 'You can''t decide this appeal.' using errcode = 'insufficient_privilege';
  end if;
  if appeal.status <> 'open' then
    raise exception 'This appeal is already decided.' using errcode = 'check_violation';
  end if;
  -- Step 2: a different moderator where possible (criterion 2); otherwise the same one, marked.
  is_same_decider := appeal.original_decider_user_id = (select auth.uid());
  if is_same_decider and public.another_appeals_decider_exists() then
    raise exception 'You made this decision, so another moderator decides the appeal.' using errcode = 'insufficient_privilege';
  end if;
  if outcome not in ('upheld', 'overturned') or btrim(coalesce(note_text, '')) = ''
     or btrim(coalesce(admin_decide_appeal.message_to_person, '')) = ''
     or char_length(admin_decide_appeal.message_to_person) > 4000 then
    raise exception 'Choose upheld or overturned, and write a note and a message to the person.' using errcode = 'check_violation';
  end if;
  -- Step 3: an overturned decision is undone. Whether the person needs an email is asked first, because
  -- the ban may be gone afterwards.
  needs_email := public.appeal_needs_email(appeal);
  if outcome = 'overturned' then
    perform public.undo_decision_for_appeal(statement, appeal.reference);
  end if;
  -- Step 4: the appeal, the person told, the audit row (with same_decider, QA-7).
  update public.appeals set status = outcome, decided_by_user_id = (select auth.uid()), decided_at = now(),
    decision_note = btrim(note_text), message_to_person = btrim(admin_decide_appeal.message_to_person),
    decided_by_original_decider = coalesce(is_same_decider, false)
  where id = appeal.id;
  perform public.notify(appeal.user_id, 'appeal_decided', null,
    jsonb_build_object('appeal_id', appeal.id, 'statement_id', statement.id));
  if needs_email then
    perform public.queue_appeal_outcome(appeal);
  end if;
  perform public.log_staff_action('appeal.decided', 'appeals', appeal.id::text, appeal.user_id, btrim(note_text),
    jsonb_build_object('status', 'open'),
    jsonb_build_object('status', outcome, 'statement', statement.reference,
      'same_decider', coalesce(is_same_decider, false)));
  return true;
end;
$$;

/**
 * queue_appeal_outcome: queues the email with the outcome of an appeal.
 *
 * Input: the decided appeal, after its "appeal_decided" notification exists: the email carries that
 * notification's ID. Does nothing for an account without an address: staff answer from the mailbox, and
 * the queue told them so. Internal: admin_decide_appeal().
 */
create function public.queue_appeal_outcome(appeal public.appeals)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.email_outbox (user_id, delivery, notification_ids)
  select appeal.user_id, 'appeal_outcome', array[notifications.id]
  from public.notifications
  where notifications.appeal_id = appeal.id and notifications.kind = 'appeal_decided'
    and public.account_has_email(appeal.user_id)
  order by notifications.created_at desc limit 1;
$$;

revoke execute on function public.queue_appeal_outcome(public.appeals) from public, anon, authenticated;
comment on function public.queue_appeal_outcome(public.appeals) is
  'Internal: queues the email with the outcome of an appeal, for a person who can''t sign in (S1-E10-30).';

/**
 * appeal_outcome_email_items: what that email says.
 *
 * Input: the queued email. Returns: one item with appeal_outcome { reference, outcome, message (staff's
 * words), by_another_moderator (Terms, section 9), is_open (the account can be used again),
 * content_deleted_on (yyyy-mm-dd, when the content was deleted before; null otherwise) }, or an empty
 * list when the appeal is gone. Internal: email_worker_claim().
 */
create function public.appeal_outcome_email_items(queued public.email_outbox)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('kind', 'appeal_outcome', 'actors', '[]'::jsonb, 'actor_count', 0,
    'story', null, 'chapter', null, 'comment_excerpt', null,
    'appeal_outcome', jsonb_build_object(
      'reference', appeals.reference, 'outcome', appeals.status, 'message', appeals.message_to_person,
      'by_another_moderator', not appeals.decided_by_original_decider,
      'is_open', (public.active_sanction(appeals.user_id, 'ban')).id is null,
      'content_deleted_on', (
        select (max(deletions.content_deleted_at) at time zone 'Europe/Bucharest')::date
        from public.account_deletions as deletions where deletions.user_id = appeals.user_id)))), '[]'::jsonb)
  from public.notifications
  join public.appeals on appeals.id = notifications.appeal_id and appeals.status <> 'open'
  where notifications.id = any (queued.notification_ids);
$$;

revoke execute on function public.appeal_outcome_email_items(public.email_outbox) from public, anon, authenticated;
comment on function public.appeal_outcome_email_items(public.email_outbox) is
  'Internal: the outcome of an appeal for its email (S1-E10-30; DSA art. 20(5)).';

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
           -- The outcome of an appeal, also when it just ended the ban of a person who was leaving (S1-E10-30).
           or queued.delivery = 'appeal_outcome'
           -- A person who was already leaving when the ban came still gets the letters about it (S1-E13-11).
           or (queued.delivery in ('required', 'account_copy', 'account_deletion', 'account_deletion_parent')
               and (public.live_ban_with_copy(queued.user_id)).id is not null))
      and (users.email_confirmed_at is not null
           or queued.delivery in ('account_copy', 'account_deletion', 'account_deletion_parent', 'appeal_outcome'));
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
    elsif queued.delivery = 'appeal_outcome' then
      items := public.appeal_outcome_email_items(queued);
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
    is_always_sent := queued.delivery in
      ('required', 'account_copy', 'account_deletion', 'account_deletion_parent', 'appeal_outcome');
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


/* ---------- 5. The sign-in address waits for that email ---------- */

/**
 * banned_deletion_waits: why something of a banned account can't be deleted yet.
 *
 * Input: the banned account's user ID. Returns a list, empty when nothing waits:
 * - 'appeal': an open appeal; 'case': an open case; 'order': an authority's order keeps an item;
 * - 'notice': a notice about a child abuse image hasn't left yet; 'evidence': evidence about one is kept;
 * - 'email': a letter to this person is still on its way.
 * Internal: the nightly job and the staff page.
 */
create or replace function public.banned_deletion_waits(target_user_id uuid)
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
                          ('required', 'account_copy', 'account_deletion', 'account_deletion_parent', 'appeal_outcome'))
      then 'email' end], null);
$$;

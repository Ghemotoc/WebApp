-- S1-E10-34: an account that someone else used needs a new password before it is used again.
-- Asked by Nora (SAFETY), 23 Dec 2026. Follows S1-E10-29 (reversing a decision about a suspected sexual
-- image of a child, with the reason "someone else used the account").
--
-- Until now the message only asked the member to change the password, and the old one still worked, so the
-- other person could come back first. Now the same transaction that opens the account ends everything that
-- person could know or hold. The member chooses a new password through the email link ("Forgot the
-- password?"), which only works for whoever reads the account's mailbox, and gets the answer by email,
-- because nobody can log in to read it before that.
--
-- Where it comes in: carry_out_abuse_image_reversal(). Where it goes: Supabase Auth's tables, email_outbox
-- and server/notification-emails.ts. No new table and no new personal data. Database test 664.

/* ---------- 1. The old ways in ---------- */

/**
 * close_known_ways_in: ends every way to log in that another person may know or hold.
 *
 * Input: the member. Returns: nothing. What goes: the password, open sessions, links and codes already
 * sent, a change of email address that waits, passkeys, and every provider login without a confirmed address.
 * What stays: the account's email address, and a provider login that provider_email_verified_for_link()
 * confirms for it, because whoever controls that address can ask for the email link anyway.
 * Called by: carry_out_abuse_image_reversal(). A removed provider login tells the member by email through
 * notify_login_method_change() (S1-E2-09).
 */
create function public.close_known_ways_in(target_user_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- Step 1: the password, and an email change that the other person may have started. An empty password
  -- matches nothing in Supabase Auth, as for a closed account (erase_closed_account()).
  update auth.users
  set encrypted_password = '', recovery_token = '', confirmation_token = '', reauthentication_token = '',
      email_change = '', email_change_token_new = '', email_change_token_current = '',
      email_change_confirm_status = 0
  where users.id = target_user_id;
  -- Step 2: links and codes already sent, and log-ins that are half done.
  delete from auth.one_time_tokens where one_time_tokens.user_id = target_user_id;
  delete from auth.flow_state where flow_state.user_id = target_user_id;
  -- Step 3: passkeys and provider logins; it keeps only logins with a confirmed address.
  delete from auth.webauthn_credentials where webauthn_credentials.user_id = target_user_id;
  delete from public.identity_link_requests where identity_link_requests.user_id = target_user_id;
  delete from auth.identities
  where identities.user_id = target_user_id and identities.provider not in ('email', 'phone')
    and not public.provider_email_verified_for_link(identities.provider, target_user_id, identities.identity_data);
  -- Step 4: every open session; its refresh tokens go with it (on delete cascade).
  perform public.sign_out_everywhere(target_user_id);
end;
$$;
revoke execute on function public.close_known_ways_in(uuid) from public, anon, authenticated;
comment on function public.close_known_ways_in(uuid) is
  'Internal: ends the password, sessions, links, passkeys and unconfirmed logins of an account that someone else used (S1-E10-34).';


/* ---------- 2. The email with the answer ---------- */

alter table public.email_outbox drop constraint email_outbox_delivery_is_known;
alter table public.email_outbox add constraint email_outbox_delivery_is_known
  check (delivery in ('instant', 'daily', 'required', 'message', 'account_copy', 'account_deletion',
    'account_deletion_parent', 'appeal_outcome', 'decision_reversed'));

/**
 * queue_reversal_email: queues the email with the team's message about a reversed decision.
 *
 * Inputs: the member and the message's thread. Returns: nothing; without an email address nothing is
 * queued. Called by: tell_member_about_reversal(), when no appeal carries the answer.
 */
create function public.queue_reversal_email(target_user_id uuid, target_thread_id uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.email_outbox (user_id, delivery, notification_ids)
  select target_user_id, 'decision_reversed', array[notifications.id]
  from public.notifications
  where notifications.user_id = target_user_id and notifications.mail_thread_id = target_thread_id
    and public.account_has_email(target_user_id)
  order by notifications.created_at desc limit 1;
$$;
revoke execute on function public.queue_reversal_email(uuid, uuid) from public, anon, authenticated;
comment on function public.queue_reversal_email(uuid, uuid) is
  'Internal: queues the email about a reversed decision, for a member who needs a new password first (S1-E10-34).';

/**
 * reversal_email_items: what that email says, read when it is sent, so the queue holds no words.
 *
 * Input: the queued email. Returns: one item with the subject, the team's first message in the thread and
 * whether the account is open; an empty list when the message is gone, and then nothing is sent.
 * Called by: email_worker_claim(). Next: server/notification-emails.ts writes it.
 */
create function public.reversal_email_items(queued public.email_outbox)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('kind', 'decision_reversed', 'actors', '[]'::jsonb,
    'actor_count', 0, 'story', null, 'chapter', null, 'comment_excerpt', null,
    'decision_reversed', jsonb_build_object('subject', threads.subject, 'message', first_message.body,
      'is_open', (public.active_sanction(threads.user_id, 'ban')).id is null))), '[]'::jsonb)
  from public.notifications
  join public.moderator_mail_threads as threads on threads.id = notifications.mail_thread_id
  cross join lateral (
    select messages.body from public.moderator_mail_messages as messages
    where messages.thread_id = threads.id and messages.from_team
    order by messages.created_at limit 1) as first_message
  where notifications.id = any (queued.notification_ids) and notifications.user_id = queued.user_id;
$$;
revoke execute on function public.reversal_email_items(public.email_outbox) from public, anon, authenticated;
comment on function public.reversal_email_items(public.email_outbox) is
  'Internal: the message about a reversed decision for its email (S1-E10-34).';

/**
 * email_worker_claim: the email worker's due emails (S1-E7-02); S1-E10-34: the email about a reversed
 * decision is always sent. The rest is as before.
 * Inputs: the worker's key and how many. Returns: the claimed emails. Raises: insufficient_privilege.
 */
CREATE OR REPLACE FUNCTION public.email_worker_claim(worker_key text, batch_size integer DEFAULT 50)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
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
           -- The same for a reversed decision after which the member needs a new password (S1-E10-34).
           or queued.delivery in ('appeal_outcome', 'decision_reversed')
           -- A person who was already leaving when the ban came still gets the letters about it (S1-E13-11).
           or (queued.delivery in ('required', 'account_copy', 'account_deletion', 'account_deletion_parent')
               and (public.live_ban_with_copy(queued.user_id)).id is not null))
      and (users.email_confirmed_at is not null
           or queued.delivery in ('account_copy', 'account_deletion', 'account_deletion_parent', 'appeal_outcome',
             'decision_reversed'));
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
    elsif queued.delivery = 'decision_reversed' then
      items := public.reversal_email_items(queued);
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
      ('required', 'account_copy', 'account_deletion', 'account_deletion_parent', 'appeal_outcome',
       'decision_reversed');
    claimed := claimed || jsonb_build_object(
      'outbox_id', queued.id, 'to', recipient.email, 'language', coalesce(recipient.locale, 'ro'),
      'delivery', case when is_always_sent then 'required' else queued.delivery end, 'items', items,
      'unsubscribe_key', case when is_always_sent then null
                              else public.email_worker_unsubscribe_key(queued.user_id) end);
  end loop;
  perform public.email_worker_act_as(null, saved_claims);
  return claimed;
end;
$function$;


/* ---------- 3. The reversal uses them ---------- */

/**
 * answer_reversed_appeals: accepts the open appeals about the case with the member's text (S1-E10-29);
 * S1-E10-34: the answer also goes by email when the member needs a new password first.
 * Inputs: the reversal, the text. Returns: how many were open. Internal: tell_member_about_reversal().
 */
CREATE OR REPLACE FUNCTION public.answer_reversed_appeals(reversal abuse_image_reversals, member_text text)
 RETURNS integer
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  appeal public.appeals;
  answered integer := 0;
begin
  for appeal in
    select appeals.* from public.appeals
    join public.statements_of_reasons on statements_of_reasons.id = appeals.statement_id
    where statements_of_reasons.case_id = reversal.case_id and appeals.status = 'open'
    for update of appeals
  loop
    update public.appeals set status = 'overturned', decided_by_user_id = (select auth.uid()), decided_at = now(),
      decision_note = 'The decision was reversed on the case page.', message_to_person = member_text,
      decided_by_original_decider = coalesce(appeal.original_decider_user_id = (select auth.uid()), false)
    where id = appeal.id;
    perform public.notify(appeal.user_id, 'appeal_decided', null,
      jsonb_build_object('appeal_id', appeal.id, 'statement_id', appeal.statement_id));
    -- The account may still be closed for something else, or need a new password first (S1-E10-34), so the
    -- answer also goes by email then.
    if appeal.recorded_by_user_id is not null or reversal.account_opened is false
       or reversal.outcome = 'other_uploader' then
      perform public.queue_appeal_outcome(appeal);
    end if;
    answered := answered + 1;
  end loop;
  return answered;
end;
$function$;

/**
 * tell_member_about_reversal: the member's answer, in the appeal or as a message (S1-E10-29); S1-E10-34:
 * the message also goes by email when the member needs a new password first.
 * Input: the reversal, once it is carried out. Returns: nothing. Internal: carry_out_abuse_image_reversal().
 */
CREATE OR REPLACE FUNCTION public.tell_member_about_reversal(reversal abuse_image_reversals)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  member_text text := public.abuse_image_reversal_text(reversal);
  member_subject text;
  new_thread_id uuid;
begin
  delete from public.abuse_image_notices where case_id = reversal.case_id and sent_at is null;
  if public.answer_reversed_appeals(reversal, member_text) > 0 then
    return;
  end if;
  select public.words_in_language(texts.value, public.written_language_for(profiles.locale)) ->> 'subject'
    into member_subject
    from public.profiles, public.settings as texts
    where profiles.id = reversal.user_id and texts.key = 'abuse_image_reversal_texts';
  insert into public.moderator_mail_threads (reference, user_id, subject, status, statement_id)
  values ('M-' || lpad(nextval('public.moderator_mail_reference_seq')::text, 6, '0'), reversal.user_id,
    member_subject, 'waiting', (select statements_of_reasons.id from public.statements_of_reasons
      where statements_of_reasons.case_id = reversal.case_id
      order by statements_of_reasons.issued_at desc limit 1))
  returning id into new_thread_id;
  insert into public.moderator_mail_messages (thread_id, user_id, body, from_team)
  values (new_thread_id, (select auth.uid()), member_text, true);
  perform public.notify(reversal.user_id, 'moderator_mail_reply', null,
    jsonb_build_object('mail_thread_id', new_thread_id));
  -- The old password has ended, so the member can't read this in the app before they know it (S1-E10-34).
  if reversal.outcome = 'other_uploader' then
    perform public.queue_reversal_email(reversal.user_id, new_thread_id);
  end if;
end;
$function$;

/**
 * carry_out_abuse_image_reversal: does everything in one transaction, or nothing (S1-E10-29); S1-E10-34:
 * when someone else used the account, their ways in end before the member is told.
 * Inputs: the reversal, already checked and locked; whether the first decider confirms alone.
 * Raises: insufficient_privilege (not_picture_reviewer) and check_violation (police_first), as before.
 * Internal: the two functions staff call.
 */
CREATE OR REPLACE FUNCTION public.carry_out_abuse_image_reversal(reversal abuse_image_reversals, is_alone boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  -- Fixed words: the log can't be changed later, so it never repeats what staff typed.
  log_reason constant text := 'The decision about the picture was reversed.';
  found public.abuse_image_evidence;
  target public.cases;
begin
  -- Step 0: the police come first. A request to wait can't be written while this runs.
  perform 1 from public.abuse_image_notices where case_id = reversal.case_id for update;
  perform public.refuse_reversal_before_police(reversal.case_id, reversal.outcome);
  update public.abuse_image_reversals set (police_wait_until, police_wait_name, police_wait_reference) =
    (select notices.police_hold_until, notices.police_hold_name, notices.police_hold_reference
     from public.abuse_image_notices as notices where notices.case_id = reversal.case_id)
  where id = reversal.id;
  -- Step 1: the mark comes first, so the guards let the next steps through.
  update public.abuse_image_evidence set reversal_outcome = reversal.outcome, reversed_at = now()
    where case_id = reversal.case_id returning * into found;
  select * into target from public.cases where id = reversal.case_id for update;
  if target.status = 'open' then
    perform public.decide_case(target,
      case when reversal.outcome = 'not_abuse_image' then 'no_action' else 'remove' end::public.moderation_action,
      log_reason, null, null, false);
  end if;
  -- Step 2: the picture, the account and the record.
  update public.abuse_image_reversals set
    confirmed_by_user_id = (select auth.uid()), confirmed_at = now(), confirmed_alone = is_alone,
    picture_returned = reversal.outcome = 'not_abuse_image'
      and public.return_cleared_picture(found.picture_id, log_reason),
    account_opened = public.open_account_after_reversal(reversal.user_id, log_reason),
    -- A request to wait means that they know the case, also when nobody ticked the report.
    police_to_tell = public.is_reported_to_police(reversal.case_id) or police_wait_until is not null
  where id = reversal.id returning * into reversal;
  perform public.clear_abuse_image_record(found.id);
  -- Someone else used the account, so nothing they know or hold opens it again (S1-E10-34). Also when the
  -- account stays closed for something else: it may open later in another way.
  if reversal.outcome = 'other_uploader' then
    perform public.close_known_ways_in(reversal.user_id);
  end if;
  -- Step 3: the member, then the staff log: who, when and which case.
  perform public.tell_member_about_reversal(reversal);
  perform public.log_staff_action('safeguarding.decision_reversed', 'cases', reversal.case_id::text,
    reversal.user_id, log_reason, null,
    jsonb_build_object('case_reference', target.reference, 'outcome', reversal.outcome,
      'asked_by', reversal.asked_by_user_id, 'confirmed_alone', is_alone,
      'account_opened', reversal.account_opened, 'password_ended', reversal.outcome = 'other_uploader', 'police_to_tell', reversal.police_to_tell));
end;
$function$;


/* ---------- 4. What the member reads ---------- */

-- Only where staff left our first sentence: their own words stay. The link's name is the one on the log-in
-- page (auth.json, signIn.forgot).
update public.settings
set value = jsonb_set(value, '{en,change_password}', to_jsonb('The old password no longer works, so that nobody else can use the account. Choose a new one with “Forgot the password?” on the log-in page. Passkeys and logins with another email address, or one we couldn’t confirm, were removed too. They can be added again in Settings.'::text)),
    updated_at = now()
where key = 'abuse_image_reversal_texts'
  and value #>> '{en,change_password}' = 'Change the password now, so that nobody else can use the account.';
update public.settings
set value = jsonb_set(value, '{ro,change_password}', to_jsonb('Parola veche nu mai funcționează, ca nimeni altcineva să nu mai poată folosi contul. Alege una nouă cu „Ai uitat parola?” pe pagina de conectare. Au fost eliminate și cheile de acces și conectările cu altă adresă de email sau cu una pe care nu am putut-o confirma. Pot fi adăugate din nou din Setări.'::text)),
    updated_at = now()
where key = 'abuse_image_reversal_texts'
  and value #>> '{ro,change_password}' = 'Schimbă parola acum, ca nimeni altcineva să nu mai poată folosi contul.';

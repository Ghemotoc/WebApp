/*
 * S1-E13-14: the email about a ban gives the reasons (Laura, LEGAL, and Vera, PRIVACY, 23 Dec 2026).
 *
 * Why: the law asks us to give the reasons together with the decision (DSA art. 17). The email about a
 * ban sent the person to Notifications, which a banned person can't open. And staff could ban without
 * writing anything for the person, so the statement of reasons had no facts.
 *
 * What it does:
 * 1. A ban needs a message to the person. The database refuses it, so no page can forget it.
 * 2. The email about a ban holds the statement of reasons itself.
 * There is no switch: the law applies to the live site today.
 *
 * Privacy (Vera, 23 Dec 2026): the email never quotes a private message or a note, and never what is
 * illegal to share. It goes to a confirmed address only, and says nothing about who reported.
 * The site never bans anyone by itself today. A step that does so later passes a fixed text with the
 * facts, or the database refuses it.
 * Test: supabase/tests/database/618-ban-email-reasons.test.sql.
 */

/* ---------- 1. A ban needs a message to the person ---------- */

/**
 * admin_apply_sanction: warns, suspends, bans or pauses the reports of an account (S1-E10-06). As
 * before, plus: a ban without a message to the person is refused (S1-E13-14).
 * Inputs: the account, the kind, days (for a suspension), the case it comes from, the staff note
 *   and the message to the person. Returns: the sanction's ID.
 * Errors: insufficient_privilege (role, or hint staff_account); check_violation (a built-in staff
 *   role, no note, a live sanction of that kind, or hint person_message_missing).
 * Where it fits: case decisions and api/userManagement.ts → here → issue_statement_of_reasons(). A ban
 *   from a case passes the message only for this check: the case's own statement holds it.
 */
create or replace function public.admin_apply_sanction(
  target_user_id uuid,
  wanted_kind public.sanction_kind,
  days integer default null,
  source_case_id uuid default null,
  note_text text default null,
  message_to_person text default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  new_sanction public.sanctions;
  target_email text;
  hash text;
begin
  -- Step 1: may act, and never on a staff account (staff powers are removed first, S1-E2-07a).
  if not public.staff_may('user_sanctions', 'act') then
    raise exception 'Only moderation staff can apply a sanction.' using errcode = 'insufficient_privilege';
  end if;
  if exists (select 1 from public.staff_roles where staff_roles.user_id = target_user_id) then
    raise exception 'A staff account can''t be sanctioned; remove its role first.' using errcode = 'check_violation';
  end if;
  -- A custom role or a staff address with no role: only the owner (S1-E2-25).
  if public.is_any_staff_account(target_user_id) and not public.is_staff('owner') then
    raise exception 'Only the owner can act on a staff account.'
      using errcode = 'insufficient_privilege', hint = 'staff_account';
  end if;
  if btrim(coalesce(note_text, '')) = '' then
    raise exception 'Write a note with the sanction.' using errcode = 'check_violation';
  end if;
  -- A ban needs the reason in words for the person: they get it by email (S1-E13-14; DSA art. 17(3)(b)).
  if wanted_kind = 'ban' and btrim(coalesce(message_to_person, '')) = '' then
    raise exception 'Write the reason for the person.'
      using errcode = 'check_violation', hint = 'person_message_missing';
  end if;
  -- Step 2: one live sanction of a kind at a time (a warning is only a record, so any number).
  if wanted_kind <> 'warning' and (public.active_sanction(target_user_id, wanted_kind)).id is not null then
    raise exception 'This account already has a live % .', wanted_kind using errcode = 'check_violation';
  end if;
  -- Step 3: the row.
  insert into public.sanctions (user_id, kind, case_id, applied_by_user_id, note, ends_at)
  values (target_user_id, wanted_kind, source_case_id, (select auth.uid()), btrim(note_text),
          public.sanction_end(wanted_kind, days))
  returning * into new_sanction;
  -- Step 4: a ban reaches Supabase Auth, ends every session and blocks the email (Q7, Q8).
  if wanted_kind = 'ban' then
    update auth.users set banned_until = now() + interval '100 years' where users.id = target_user_id
      returning users.email into target_email;
    perform public.sign_out_everywhere(target_user_id);
    hash := public.banned_email_hash(target_email);
    if hash is not null then
      insert into public.banned_email_hashes (email_hash, sanction_id) values (hash, new_sanction.id)
        on conflict (email_hash) do nothing;
    end if;
  end if;
  -- Step 5: the audit row, in the same transaction.
  perform public.log_staff_action(
    'sanction.applied', 'sanctions', new_sanction.id::text, target_user_id, btrim(note_text),
    null,
    jsonb_build_object('kind', wanted_kind, 'ends_at', new_sanction.ends_at, 'case_id', source_case_id,
                       'email_blocked', hash is not null)
  );
  -- Step 6: outside a case, the statement of reasons (S1-E10-04); a case sends its own.
  if source_case_id is null then
    perform public.issue_statement_of_reasons(target_user_id,
      case wanted_kind when 'warning' then 'warn' when 'suspension' then 'suspend'
        when 'ban' then 'ban' else 'reporting_pause' end::public.statement_action,
      'terms', 'community_rules', message_to_person,
      jsonb_build_object('sanction_id', new_sanction.id, 'item_type', 'profile', 'item_id', target_user_id,
        'restriction_ends_at', new_sanction.ends_at));
  end if;
  return new_sanction.id;
end;
$$;

/**
 * decide_case: the steps every case decision shares: the decision row, carrying the action out,
 * the statement of reasons, closing the case and its reports, and the audit row (S1-E10-03a, 04,
 * 06, 08; restrict from QA-9). As before, plus: a ban needs the message to the person (S1-E13-14).
 *
 * Inputs: the case row, the action, the staff note, the message to the person, the suspension
 * length and whether to send a statement of reasons. Returns nothing.
 * Errors: whatever the action's own function raises (a sanction on staff, for example).
 * Who calls it: admin_decide_case() and the other deciding functions (picture checks, copied work).
 */
create or replace function public.decide_case(
  target public.cases,
  chosen_action public.moderation_action,
  note_text text,
  message_to_person text,
  suspension_days integer,
  send_statement boolean
) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  sanction_id uuid;
  case_ground record;
begin
  -- Step 1: the decision row.
  insert into public.case_actions (case_id, user_id, action, note)
  values (target.id, (select auth.uid()), chosen_action, btrim(note_text));
  -- Step 2: carry the action out (S1-E10-06, S1-E10-08, QA-9). A sanction from a case gets no
  -- statement of its own: the case's statement covers it.
  if chosen_action in ('warn', 'suspend', 'ban') then
    sanction_id := public.admin_apply_sanction(target.user_id,
      case chosen_action when 'warn' then 'warning' when 'suspend' then 'suspension' else 'ban' end::public.sanction_kind,
      suspension_days, target.id, note_text, message_to_person);
  elsif chosen_action in ('hide', 'remove') then
    perform public.moderate_item(target.item_type, target.item_id, target.user_id,
      case chosen_action when 'hide' then 'hidden' else 'removed' end::public.moderated_state, target.id, note_text);
  elsif chosen_action = 'restrict' then
    -- A restricted story still opens from a link but leaves every list (S1-E11-08); the case
    -- note is the reason staff see on the story's admin page (the column allows 1,000 characters).
    insert into public.story_restrictions (user_id, story_id, restricted_by_user_id, reason)
    values (target.user_id, target.item_id, (select auth.uid()), left(btrim(note_text), 1000));
  elsif chosen_action = 'public_note' then
    perform public.add_copied_work_note(target);
  end if;
  -- Step 3: the statement of reasons (S1-E10-04), stored with the case.
  if chosen_action <> 'no_action' and send_statement then
    select * into case_ground from public.statement_ground_for_case(target);
    perform public.issue_statement_of_reasons(target.user_id, chosen_action::text::public.statement_action,
      case_ground.ground, case_ground.ground_key, message_to_person,
      jsonb_build_object('case_id', target.id, 'sanction_id', sanction_id, 'item_type', target.item_type,
        'item_id', target.item_id, 'automated_detection', target.source = 'picture_check',
        'restriction_ends_at', (select sanctions.ends_at from public.sanctions where sanctions.id = sanction_id)));
  end if;
  -- Step 4: the case and its reports; marking it decided tells the owner and the reporters.
  update public.cases set status = 'decided', decision = chosen_action, decided_at = now(),
    decided_by_user_id = (select auth.uid())
  where id = target.id;
  update public.reports set closed_at = now() where case_id = target.id and closed_at is null;
  -- Step 5: the audit row, in the same transaction.
  perform public.log_staff_action(
    'case.decided', 'cases', target.id::text, target.user_id, btrim(note_text),
    jsonb_build_object('status', 'open', 'tier', target.tier, 'top_reason', target.top_reason),
    jsonb_build_object('status', 'decided', 'action', chosen_action, 'suspension_days', suspension_days,
      'statement_sent', chosen_action <> 'no_action' and send_statement)
  );
end;
$$;

/**
 * close_account_for_abuse_image: as in S1-E10-18: the statement of reasons waits with the notice about
 * the picture. The words for the person are passed on, so a ban without them is refused here too
 * (S1-E13-14).
 *
 * Returns false when there is nothing to close: a staff account (its role goes first), an account
 * already closed, or a caller without the right to close accounts.
 */
create or replace function public.close_account_for_abuse_image(found_case public.cases, note_text text, account_message text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.staff_roles where staff_roles.user_id = found_case.user_id)
     or (public.active_sanction(found_case.user_id, 'ban')).id is not null
     or not public.staff_may('user_sanctions', 'act') then
    return false;
  end if;
  -- The ban deletes the sessions, so the addresses are kept first. A match by the picture check is
  -- confirmed here, by the person who closes the account; a second call changes nothing (S1-E10-23).
  perform public.keep_abuse_image_addresses(abuse_image_evidence.id)
    from public.abuse_image_evidence where abuse_image_evidence.case_id = found_case.id;
  perform public.admin_apply_sanction(found_case.user_id, 'ban', null, found_case.id, note_text, account_message);
  perform public.hold_abuse_image_notice(found_case, null, account_message);
  return true;
end;
$$;

/* ---------- 2. The email holds the reasons ---------- */

/**
 * ban_reasons_json: the reasons for a ban, for the email about it.
 *
 * The email gives them itself, because a banned person can't sign in to read the statement of reasons
 * (DSA art. 17(1) to (4); Laura, 23 Dec 2026). A child image case has no statement until its notice may
 * leave (S1-E10-18), so this never tells more than the notice does.
 * Input: the statement's reference ("S-000012"). Returns: statement_json(), without the summary when it
 *   would quote a private message or note (Vera, 23 Dec 2026), or words that are illegal to share. Null
 *   without a statement. Internal.
 */
create function public.ban_reasons_json(statement_reference text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.statement_json(statements)
    || case when statements.item_type in ('message', 'space_join_note', 'class_point_note', 'class_teacher_note')
                 or (statements.ground_key in ('child_sexual_content', 'terrorism', 'authority_order')
                     and statements.item_type not in ('profile', 'story', 'chapter', 'picture'))
            then jsonb_build_object('item_summary', null) else '{}'::jsonb end
  from public.statements_of_reasons as statements
  where statements.reference = statement_reference;
$$;

/**
 * with_ban_notice: puts the reasons into the email about a ban.
 *
 * Inputs: the recipient; the email's notifications (email_worker_items()).
 * Returns: the same list, where the first notification about a ban has the reasons under "ban_reasons".
 *   Unchanged after the ban ended: then the person signs in and reads the decision there.
 * Internal: email_worker_claim().
 */
create function public.with_ban_notice(target_user_id uuid, items jsonb)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  ban_position integer;
  reasons jsonb;
begin
  -- Step 1: the notification about the ban, while that ban stands.
  select (listed.position - 1)::integer into ban_position
  from jsonb_array_elements(items) with ordinality as listed(entry, position)
  where listed.entry ->> 'kind' = 'moderation_decision'
    and (listed.entry ->> 'decision' = 'ban' or listed.entry #>> '{statement,action}' = 'ban')
  order by listed.position limit 1;
  if ban_position is null or (public.active_sanction(target_user_id, 'ban')).id is null then
    return items;
  end if;
  -- Step 2: its statement of reasons, when there is one.
  reasons := public.ban_reasons_json(items -> ban_position #>> '{statement,reference}');
  if reasons is null then
    return items;
  end if;
  return jsonb_set(items, array[ban_position::text, 'ban_reasons'], reasons);
end;
$$;

/**
 * email_worker_claim: hands the due emails to our email server (S1-E7-02, IDEAS-2, INACTIVE-2).
 *
 * New in S1-E13-14: an email about a ban holds the reasons (with_ban_notice()).
 * Inputs: the worker key; how many at most. Returns: the emails as JSON.
 * Raises: insufficient_privilege for a wrong key.
 * Called by: server/notification-emails.ts.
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
      and (profiles.deleted_at is null or public.is_account_closed_email(queued))
      and users.email_confirmed_at is not null;
    -- The recipient's own view: blocks, ratings and moderation as on their Notifications page.
    perform public.email_worker_act_as(queued.user_id);
    if queued.delivery = 'message' then
      items := public.message_email_items(queued);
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
    claimed := claimed || jsonb_build_object(
      'outbox_id', queued.id, 'to', recipient.email, 'language', coalesce(recipient.locale, 'ro'),
      'delivery', queued.delivery, 'items', items,
      'unsubscribe_key', case when queued.delivery = 'required' then null
                              else public.email_worker_unsubscribe_key(queued.user_id) end);
  end loop;
  perform public.email_worker_act_as(null, saved_claims);
  return claimed;
end;
$$;

/* ---------- 3. Who may call what ---------- */

comment on function public.ban_reasons_json(text) is 'Internal: the reasons for a ban, for the email about it (S1-E13-14; DSA art. 17).';
comment on function public.with_ban_notice(uuid, jsonb) is 'Internal: puts the reasons into the email about a ban (S1-E13-14).';

revoke execute on function public.ban_reasons_json(text) from public, anon, authenticated;
revoke execute on function public.with_ban_notice(uuid, jsonb) from public, anon, authenticated;

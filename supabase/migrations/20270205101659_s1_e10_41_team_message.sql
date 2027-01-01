/*
 * S1-E10-41: staff can send a person a message on a safeguarding case that ends without action.
 *
 * What it adds (SAFETY wrote the story, PRIVACY the rules for keeping the words, 1 January 2027):
 * 1. case_messages holds the words, in this one place, for 90 days. The row goes at once when the
 *    person deletes the message or the account. No client reads the table.
 * 2. admin_decide_case() saves the message with "No action". The person then hears "You have a
 *    message from the team" in place of the notice about a decision. It is no statement of reasons.
 * 3. my_team_message() and delete_my_team_message() are the person's own.
 * 4. The case keeps that a message went, when and by whom (case_actions.sent_message).
 * 5. The person's own data copy holds the message. A copy for a parent never does.
 * Who calls it: the decision form on a case, and the Inbox.
 * Tested in: supabase/tests/database/753-team-message.test.sql.
 */

/* ---------- 1. Where the words live ---------- */

create table public.case_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles (id) on delete cascade,
  case_id uuid not null unique references public.cases (id) on delete cascade,
  words text not null check (char_length(btrim(words)) between 1 and 4000),
  created_at timestamptz not null default now()
);
comment on table public.case_messages is
  'kind: user_action; the words of a message from the team to a person, for 90 days (S1-E10-41). user_id is the person who gets it. The person reads them through my_team_message(), nobody else.';
create index case_messages_user_id_idx on public.case_messages (user_id);
create index case_messages_created_at_idx on public.case_messages (created_at);
alter table public.case_messages enable row level security;
revoke all on public.case_messages from public, anon, authenticated;
-- The policy below names authenticated, so the grant matches it (test 003); it lets no row through.
grant select on public.case_messages to authenticated;
create policy case_messages_no_client on public.case_messages for select to authenticated using (false);
comment on policy case_messages_no_client on public.case_messages is
  'Nobody reads the table itself: the person reads their message through my_team_message() (S1-E10-41).';

alter table public.case_actions add column sent_message boolean not null default false;
comment on column public.case_actions.sent_message is
  'Whether the person got a message with this decision, never its words (S1-E10-41).';
grant select (sent_message) on public.case_actions to authenticated;

/* ---------- 2. Sending it ---------- */

-- The staff log rows that only safeguarding staff may read.
create function public.safeguarding_log_actions() returns text[]
language sql immutable set search_path = '' as $$
  select array['case.message_sent', 'data_request.message_left_out'];
$$;
comment on function public.safeguarding_log_actions() is
  'The actions in the staff log that only staff with the safeguarding permission see, because they tell about one person''s safety (PRIVACY, 1 January 2027; S1-E10-41).';

create function public.save_case_message(target public.cases, message_words text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  -- Step 1: the safeguarding permission to act, more than seeing the case.
  perform public.require_safeguarding();
  -- Step 2: the words, in this one place.
  insert into public.case_messages (user_id, case_id, words) values (target.user_id, target.id, btrim(message_words));
  -- Step 3: the staff log says that a message went, and holds no word of it.
  perform public.log_staff_action('case.message_sent', 'cases', target.id::text, target.user_id);
end;
$$;
comment on function public.save_case_message(public.cases, text) is
  'Internal: saves the message of a safeguarding case and logs that it went, without its words. Refuses staff without the safeguarding permission (S1-E10-41).';
revoke all on function public.save_case_message(public.cases, text) from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.admin_decide_case(target_case_id uuid, chosen_action moderation_action, note_text text, suspension_days integer DEFAULT NULL::integer, message_to_person text DEFAULT NULL::text, kept_text_id uuid DEFAULT NULL::uuid, kept_text_quote text DEFAULT NULL::text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  target public.cases;
  quoted public.case_kept_texts;
begin
  -- Step 1: may act, and may see this case.
  select * into target from public.cases where id = target_case_id for update;
  if target.id is null or not public.may_see_case(target.is_safeguarding) or not public.staff_may('moderation', 'act') then
    raise exception 'You can''t decide this case.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a note is required; a decided case stays decided; a public note goes on a story or a
  -- chapter only.
  if btrim(coalesce(note_text, '')) = '' then
    raise exception 'Write a note with the decision.' using errcode = 'check_violation';
  end if;
  if char_length(coalesce(message_to_person, '')) > 4000 then
    raise exception 'The message to the person is too long.' using errcode = 'check_violation';
  end if;
  if target.status <> 'open' then
    raise exception 'This case is already decided.' using errcode = 'check_violation';
  end if;
  if chosen_action = 'public_note' and target.item_type not in ('story', 'chapter') then
    raise exception 'A public note goes on a story or a chapter only.' using errcode = 'check_violation';
  end if;
  -- Step 2b: a suspected abuse image goes through its own step, which holds the notice back until
  -- the police report (S1-E10-18); deciding it here would tell the uploader at once.
  if chosen_action <> 'no_action' and exists (
      select 1 from public.abuse_image_evidence where abuse_image_evidence.case_id = target.id) then
    raise exception 'Use Sexual image of a minor on this case.' using errcode = 'check_violation',
      hint = 'use_abuse_image_step';
  end if;
  -- Step 3: restrict (QA-9) is for a story readers can still see, and not already restricted.
  if chosen_action = 'restrict' then
    perform public.require_story_restrictable_by_case(target);
  end if;
  -- Step 3b (S1-E10-40): the earlier words the decision is about, checked before anything happens.
  if kept_text_id is not null or btrim(coalesce(kept_text_quote, '')) <> '' then
    quoted := public.require_quote_of_kept_text(target, chosen_action, kept_text_id, kept_text_quote);
  end if;
  -- Step 4 (S1-E18-04): a ban on a case whose text a machine translated waits for a second yes; the
  -- account is suspended meanwhile. False says that the case is still open.
  if chosen_action = 'ban' and not public.ban_has_second_yes(target, note_text, message_to_person) then
    return false;
  end if;
  -- Any other decision ends that suspension, so it can't outlive the question.
  if chosen_action <> 'ban' then
    perform public.end_ban_hold(target);
  end if;
  -- Step 4b (S1-E10-41): a kind message on a safeguarding case that ends without action. Saved first,
  -- so the decision below tells the person about the message and not about a decision.
  if chosen_action = 'no_action' and target.is_safeguarding and btrim(coalesce(message_to_person, '')) <> '' then
    -- Never beside a record of a suspected abuse image: its own step decides when the person hears (S1-E10-18).
    if exists (select 1 from public.abuse_image_evidence where abuse_image_evidence.case_id = target.id) then
      raise exception 'This case sends no message here.' using errcode = 'check_violation',
        hint = 'use_abuse_image_step';
    end if;
    perform public.save_case_message(target, message_to_person);
  end if;
  -- Step 5: the shared steps, with the statement of reasons.
  perform public.decide_case(target, chosen_action, note_text, message_to_person, suspension_days, true);
  -- Step 6 (S1-E10-40): the case's statement of reasons names those words and their day.
  if quoted.id is not null then
    update public.statements_of_reasons
    set kept_text_at = quoted.kept_at, kept_text_words = btrim(kept_text_quote)
    where statements_of_reasons.case_id = target.id;
  end if;
  return true;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.decide_case(target cases, chosen_action moderation_action, note_text text, message_to_person text, suspension_days integer, send_statement boolean)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  sanction_id uuid;
  case_ground record;
begin
  -- Step 1: the decision row.
  insert into public.case_actions (case_id, user_id, action, note, sent_message)
  values (target.id, (select auth.uid()), chosen_action, btrim(note_text),
    -- S1-E10-41: that a message went, never its words.
    exists (select 1 from public.case_messages where case_messages.case_id = target.id));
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
    -- A restricted story still opens from a link but leaves every list (S1-E11-08). The reason names the
    -- case, where staff read the note; the note is in one place only (S1-E10-31).
    insert into public.story_restrictions (user_id, story_id, restricted_by_user_id, reason)
    values (target.user_id, target.item_id, (select auth.uid()), public.case_restriction_reason(target.reference));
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
$function$
;

CREATE OR REPLACE FUNCTION public.notify_case_decided()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  reporter_id uuid;
  statement_id uuid;
  has_message boolean;
begin
  if new.status = 'decided' and old.status is distinct from 'decided' then
    -- Step 0 (S1-E10-41): a message from the team takes the place of the notice about a decision.
    has_message := exists (select 1 from public.case_messages where case_messages.case_id = new.id);
    if has_message then
      perform public.notify(new.user_id, 'team_message', null, jsonb_build_object('case_id', new.id));
    end if;
    -- Step 1: the owner, with the newest statement stored with the case. A removal order that
    -- forbids telling the uploader (TCO art. 11(3); S1-E10-09) leaves them with no statement and
    -- no notification. A picture removed as a sexual image of a minor tells them later: the notice
    -- waits for the police report (abuse_image_notices, S1-E10-18).
    select statements_of_reasons.id into statement_id from public.statements_of_reasons
    where statements_of_reasons.case_id = new.id order by statements_of_reasons.issued_at desc limit 1;
    if not has_message and not (new.source = 'authority_order' and new.decision <> 'no_action' and statement_id is null)
       and not exists (select 1 from public.abuse_image_notices
                       where abuse_image_notices.case_id = new.id and abuse_image_notices.picture_message is not null) then
      perform public.notify(new.user_id, 'moderation_decision', null,
        jsonb_build_object('case_id', new.id, 'decision', new.decision, 'statement_id', statement_id));
    end if;
    -- Step 2: each reporter once.
    for reporter_id in
      select distinct reports.user_id from public.reports
      where reports.case_id = new.id and reports.user_id <> new.user_id
    loop
      perform public.notify(reporter_id, 'report_outcome', null,
        jsonb_build_object('case_id', new.id, 'decision', new.decision));
    end loop;
  end if;
  return null;
end;
$function$
;

CREATE OR REPLACE FUNCTION public.notify(recipient_id uuid, notification_kind notification_kind, actor_id uuid, about jsonb, group_key text DEFAULT NULL::text, group_window interval DEFAULT NULL::interval)
 RETURNS void
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  grouped public.notifications;
begin
  -- Step 1: never one's own action, never across a block.
  if recipient_id is null or recipient_id = actor_id then
    return;
  end if;
  if actor_id is not null and exists (
      select 1 from public.blocks
      where (blocks.user_id = recipient_id and blocks.blocked_user_id = actor_id)
         or (blocks.user_id = actor_id and blocks.blocked_user_id = recipient_id)) then
    return;
  end if;
  -- Step 2: a fresh grouped row takes the new person instead of a new row.
  if notify.group_key is not null then
    select * into grouped from public.notifications
    where notifications.user_id = recipient_id and notifications.group_key = notify.group_key
      and notifications.created_at > now() - group_window
    order by notifications.created_at desc limit 1
    for update;
    if grouped.id is not null then
      if actor_id = any (grouped.actor_user_ids) then
        return;
      end if;
      update public.notifications set
        actor_user_ids = (array[actor_id] || grouped.actor_user_ids)[1:50],
        actor_count = grouped.actor_count + 1,
        read_at = null,
        updated_at = now()
      where notifications.id = grouped.id;
      return;
    end if;
  end if;
  -- Step 3: a new row; a decision, an appeal's outcome or a staff change can't be switched off
  -- (DSA art. 17, 20; S1-E11-08), nor can a data request's notice (GDPR art. 12; S1-E11-09) or
  -- the alert that staff opened an uploaded picture (ADMIN-2e2a).
  insert into public.notifications (user_id, kind, actor_user_ids, actor_count, story_id, chapter_id,
    comment_id, case_id, decision, statement_id, appeal_id, mail_thread_id, space_id, change_request_id,
    story_revision_id, data_request_id, landing_page_id, live_session_id, forum_thread_id, first_reader_item_id, group_key, is_required)
  values (recipient_id, notification_kind,
    case when actor_id is null then '{}'::uuid[] else array[actor_id] end,
    case when actor_id is null then 0 else 1 end,
    (about ->> 'story_id')::uuid, (about ->> 'chapter_id')::uuid, (about ->> 'comment_id')::uuid,
    (about ->> 'case_id')::uuid, (about ->> 'decision')::public.moderation_action,
    (about ->> 'statement_id')::uuid, (about ->> 'appeal_id')::uuid, (about ->> 'mail_thread_id')::uuid,
    (about ->> 'space_id')::uuid, (about ->> 'change_request_id')::uuid,
    (about ->> 'story_revision_id')::uuid, (about ->> 'data_request_id')::uuid,
    (about ->> 'landing_page_id')::uuid, (about ->> 'live_session_id')::uuid,
    (about ->> 'forum_thread_id')::uuid, (about ->> 'first_reader_item_id')::uuid, notify.group_key,
    notification_kind in ('moderation_decision', 'team_message', 'appeal_decided', 'customisation_change_requested',
                          'story_changed_by_staff', 'data_request_confirm',
                          'data_request_extended', 'data_request_copy_ready', 'picture_opened_by_staff'));
end;
$function$
;

CREATE OR REPLACE FUNCTION public.email_delivery_for(target_user_id uuid, kind notification_kind)
 RETURNS text
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select case
    when kind in ('moderation_decision', 'team_message', 'login_method_added', 'login_method_removed', 'class_archived',
                  'data_request_confirm', 'data_request_extended', 'data_request_copy_ready',
                  'picture_opened_by_staff', 'waitlist_admitted',
                  'account_unused_month', 'account_unused_week',
                  'account_unused_nudge', 'account_unused_closed') then 'required'
    else coalesce(
      (select settings.delivery from public.notification_email_settings as settings
       where settings.user_id = target_user_id
         -- BOOKS B06: "story finished" follows the reader's choice for new chapters, and so does
         -- a new book in a followed series (PREMIUM-2d).
         and settings.kind = case when email_delivery_for.kind in ('story_completed', 'series_new_book')
                                  then 'new_chapter'::public.notification_kind
                                  else email_delivery_for.kind end)::text,
      -- Design books S5: no instant email by default for a teenager; one digest a day instead.
      case
        when public.default_email_delivery(kind) = 'instant'
             and public.is_under_18_or_unknown(target_user_id) then 'daily'
        else public.default_email_delivery(kind)::text
      end)
  end;
$function$
;

CREATE OR REPLACE FUNCTION public.notification_category(kind notification_kind)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case kind
    when 'new_chapter' then 'stories'
    when 'new_follower' then 'follows'
    when 'moderation_decision' then 'staff'
    when 'team_message' then 'staff'
    when 'report_outcome' then 'staff'
    when 'appeal_decided' then 'staff'
    when 'moderator_mail_reply' then 'staff'
    when 'tag_rejected' then 'staff'
    when 'age_check_decided' then 'staff'
    when 'age_check_18_invite' then 'staff'
    when 'parental_consent_agreed' then 'staff'
    when 'parental_consent_withdrawn' then 'staff'
    when 'login_method_added' then 'staff'
    when 'login_method_removed' then 'staff'
    when 'teacher_check_decided' then 'staff'
    when 'teacher_badge_removed' then 'staff'
    when 'data_export_ready' then 'staff'
    when 'stories_export_ready' then 'staff'
    when 'reading_reminder' then 'staff'
    when 'space_join_request' then 'follows'
    when 'space_join_approved' then 'follows'
    when 'customisation_change_requested' then 'staff'
    when 'certificate_issued' then 'staff'
    when 'class_archived' then 'staff'
    when 'story_changed_by_staff' then 'staff'
    when 'profile_changed_by_staff' then 'staff'
    when 'data_request_confirm' then 'staff'
    when 'data_request_extended' then 'staff'
    when 'data_request_copy_ready' then 'staff'
    when 'picture_opened_by_staff' then 'staff'
    when 'landing_entries_open' then 'stories'
    when 'live_session_soon' then 'stories'
    when 'rank_reached' then 'stories'
    when 'space_handover_offered' then 'follows'
    when 'space_moderator_invited' then 'follows'
    when 'story_featured' then 'stories'
    when 'spotlight_consent_agreed' then 'staff'
    when 'spotlight_consent_withdrawn' then 'staff'
    when 'waitlist_admitted' then 'staff'
    when 'home_comment_invited' then 'staff'
    when 'account_unused_month' then 'staff'
    when 'account_unused_week' then 'staff'
    when 'account_unused_nudge' then 'staff'
    when 'account_unused_closed' then 'staff'
    when 'class_competition_won' then 'staff'
    when 'class_competition_results' then 'staff'
    when 'class_readers_choice' then 'staff'
    when 'comments_resumed' then 'stories'
    when 'story_completed' then 'stories'
    when 'series_new_book' then 'stories'
    when 'first_reader_invited' then 'stories'
    when 'first_reader_answered' then 'replies'
    else 'replies'
  end;
$function$
;

CREATE OR REPLACE FUNCTION public.admin_case_support_contacts(target_case_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  target public.cases;
  person_country text;
  shown_country text;
  -- The contacts that help a young person in danger.
  wanted_kinds text[] := array['child_helpline', 'emergency', 'crisis_youth', 'police_online_child'];
begin
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.may_see_case(target.is_safeguarding) then
    raise exception 'You can''t see this case.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the person's country, or null when the account has none.
  select nullif(btrim(profiles.country_code), '') into person_country
  from public.profiles where profiles.id = target.user_id;
  shown_country := person_country;
  -- Step 2: with no contact of these kinds there, the international directories (ZZ), and the gap
  -- is counted for staff when we know the country.
  if not exists (
    select 1 from public.safety_contacts
    where safety_contacts.country_code = person_country and safety_contacts.kind::text = any (wanted_kinds)
  ) then
    if person_country is not null then
      perform public.note_safety_contact_gap(person_country);
    end if;
    shown_country := 'ZZ';
    -- INHOPE, the second directory, is where to report child sexual abuse material.
    wanted_kinds := array['child_helpline', 'csam_hotline'];
  end if;
  -- Step 3: the contacts, in the order of the list.
  return jsonb_build_object(
    'country_code', person_country,
    -- S1-E10-41: the ready message is written in the person's own language.
    'language', (select profiles.locale from public.profiles where profiles.id = target.user_id),
    'is_fallback', shown_country = 'ZZ',
    'contacts', coalesce((
      select jsonb_agg(jsonb_build_object('kind', safety_contacts.kind, 'label', safety_contacts.label,
          'phone_number', safety_contacts.phone_number, 'link', safety_contacts.link,
          'opening_hours', safety_contacts.opening_hours, 'note', safety_contacts.note)
        order by safety_contacts.kind, safety_contacts.position)
      from public.safety_contacts
      where safety_contacts.country_code = shown_country
        and safety_contacts.kind::text = any (wanted_kinds)), '[]'::jsonb));
end;
$function$
;

drop function public.admin_case_actions(uuid);
CREATE FUNCTION public.admin_case_actions(target_case_id uuid)
 RETURNS TABLE(action moderation_action, note text, staff_handle text, created_at timestamp with time zone, sent_message boolean)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not exists (select 1 from public.cases where id = target_case_id and public.may_see_case(is_safeguarding)) then
    raise exception 'You can''t see this case.' using errcode = 'insufficient_privilege';
  end if;
  return query
    select case_actions.action, case_actions.note, staff.handle, case_actions.created_at, case_actions.sent_message
    from public.case_actions
    join public.profiles as staff on staff.id = case_actions.user_id
    where case_actions.case_id = target_case_id
    order by case_actions.created_at;
end;
$function$
;
comment on function public.admin_case_actions(uuid) is
  'Staff who may see the case: its decisions, who took them and whether a message went to the person (S1-E10-03a, S1-E10-41).';
revoke all on function public.admin_case_actions(uuid) from public, anon;
grant execute on function public.admin_case_actions(uuid) to authenticated;

/* ---------- 3. The person reads it and deletes it ---------- */

create function public.my_team_message(target_notification_id uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('words', case_messages.words, 'sent_at', case_messages.created_at)
  from public.notifications
  join public.case_messages on case_messages.case_id = notifications.case_id
    and case_messages.user_id = notifications.user_id
  where notifications.id = target_notification_id and notifications.kind = 'team_message'
    and notifications.user_id = (select auth.uid());
$$;
comment on function public.my_team_message(uuid) is
  'The signed-in person''s own message from the team, by its notification, or null once it is gone (S1-E10-41).';
revoke all on function public.my_team_message(uuid) from public, anon;
grant execute on function public.my_team_message(uuid) to authenticated;

create function public.delete_my_team_message(target_notification_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  deleted_case_id uuid;
begin
  -- Step 1: the notification, only the person's own.
  delete from public.notifications
  where notifications.id = target_notification_id and notifications.kind = 'team_message'
    and notifications.user_id = (select auth.uid())
  returning notifications.case_id into deleted_case_id;
  -- Step 2: the words, for good.
  delete from public.case_messages
  where case_messages.case_id = deleted_case_id and case_messages.user_id = (select auth.uid());
end;
$$;
comment on function public.delete_my_team_message(uuid) is
  'The signed-in person deletes a message from the team, words and notification. Nothing happens for somebody else''s (S1-E10-41).';
revoke all on function public.delete_my_team_message(uuid) from public, anon;
grant execute on function public.delete_my_team_message(uuid) to authenticated;

/* ---------- 4. 90 days ---------- */

create function public.purge_old_case_messages() returns integer
language plpgsql security definer set search_path = '' as $$
declare
  removed integer;
begin
  -- Step 1: the notifications, which would open nothing any more.
  delete from public.notifications using public.case_messages
  where notifications.kind = 'team_message' and notifications.case_id = case_messages.case_id
    and case_messages.created_at < now() - interval '90 days';
  -- Step 2: the words.
  delete from public.case_messages where case_messages.created_at < now() - interval '90 days';
  get diagnostics removed = row_count;
  return removed;
end;
$$;
comment on function public.purge_old_case_messages() is
  'Internal, nightly (pg_cron): deletes the messages from the team that are older than 90 days, with their notifications (PRIVACY, 1 January 2027; S1-E10-41).';
revoke all on function public.purge_old_case_messages() from public, anon, authenticated;
select cron.schedule('purge-old-case-messages', '37 3 * * *', 'select public.purge_old_case_messages()');

/* ---------- 5. The staff log ---------- */

CREATE OR REPLACE FUNCTION public.audit_log_rows(action_prefix text, staff_handle text, target_user_id uuid, from_date date, to_date date, row_limit integer, row_offset integer)
 RETURNS SETOF audit_log_row
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select
    log.id,
    log.created_at,
    actor.handle,
    log.action,
    log.target_type,
    log.target_id,
    target.handle,
    left(log.target_user_id::text, 8),
    log.reason,
    log.before_values,
    log.after_values,
    log.actor,
    left(log.user_id::text, 8)
  from public.audit_log as log
  -- A left join, because a system row has nobody behind it.
  left join public.profiles as actor on actor.id = log.user_id
  left join public.profiles as target on target.id = log.target_user_id
  where (action_prefix is null or log.action like action_prefix || '%')
    and (staff_handle is null
         or actor.handle_skeleton = public.username_skeleton(btrim(staff_handle, ' @')))
    and (target_user_id is null or log.target_user_id = target_user_id)
    and (from_date is null or log.created_at >= from_date::timestamptz)
    and (to_date is null or log.created_at < (to_date + 1)::timestamptz)
    -- S1-E10-41: only safeguarding staff see that a person got a message, or what a copy left out.
    and (log.action <> all (public.safeguarding_log_actions()) or public.staff_may('safeguarding', 'view'))
  order by log.created_at desc, log.id desc
  limit row_limit offset row_offset;
$function$
;

drop policy audit_log_select_admin on public.audit_log;
create policy audit_log_select_admin on public.audit_log for select to authenticated
  using ((select public.staff_may('audit_log', 'view'))
    and (action <> all (public.safeguarding_log_actions()) or (select public.staff_may('safeguarding', 'view'))));
comment on policy audit_log_select_admin on public.audit_log is
  'Allows owner and admin, in a staff session, to read the audit log; nobody else (architecture 1.8.3). Rows about one person''s safety need the safeguarding permission too (S1-E10-41).';

/* ---------- 6. Data copies and deleted accounts ---------- */

CREATE OR REPLACE FUNCTION public.data_export_tables()
 RETURNS TABLE(table_name text, is_included boolean, why_left_out text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  values
    ('account_deletions', true, null),
    ('account_last_used', true, null),
    ('age_check_attempts', true, null),
    ('age_check_sessions', false, 'a short-lived link to a Yoti session, deleted once the result is stored; the result is in the account part'),
    ('age_proof_files', false, 'a proof-of-age document is deleted as soon as staff decide; only the result is kept, and it is in the account part'),
    ('age_proof_guardian_links', false, 'holds a parent''s or guardian''s email and a link token, not the member''s own data; deleted with the account'),
    ('appeals', true, null),
    ('blocks', true, null),
    ('canva_connections', false, 'holds the keys to the person''s own Canva account, which must never leave the server'),
    ('case_messages', true, null),
    ('certificates', true, null),
    ('chapter_embeds', true, null),
    ('chapter_likes', true, null),
    ('chapter_moves', true, null),
    ('chapter_plan_characters', true, null),
    ('chapter_plans', true, null),
    ('chapter_revisions', true, null),
    ('chapter_scenes', true, null),
    ('chapters', true, null),
    ('class_chapter_opens', true, null),
    ('class_competition_criteria', true, null),
    ('class_competition_entrants', true, null),
    ('class_competition_results', true, null),
    ('class_competition_scores', true, null),
    ('class_competitions', true, null),
    ('class_criteria_templates', true, null),
    ('class_point_gifts', true, null),
    ('class_teacher_points', true, null),
    ('comment_downvotes', true, null),
    ('comment_reactions', true, null),
    ('comments', true, null),
    ('customisation_change_requests', true, null),
    ('consents', true, null),
    ('conversation_members', true, null),
    ('contest_entries', true, null),
    ('conversations', true, null),
    ('email_outbox', false, 'copies of notifications waiting to be emailed; the notifications themselves are included'),
    ('email_unsubscribe_keys', false, 'a secret key for the one-click unsubscribe link'),
    ('finished_thanks', true, null),
    ('first_reader_answers', true, null),
    ('first_reader_copies', true, null),
    ('first_readers', true, null),
    ('follows_series', true, null),
    ('follows_stories', true, null),
    ('follows_users', true, null),
    ('forum_post_revisions', true, null),
    ('forum_posts', true, null),
    ('forum_read_marks', true, null),
    ('forum_post_votes', true, null),
    ('forum_thread_follows', true, null),
    ('forum_thread_reads', true, null),
    ('forum_threads', true, null),
    ('historical_document_acceptances', true, null),
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('kept_sketches', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
    ('member_hints', true, null),
    ('member_last_active', true, null),
    ('messages', true, null),
    ('moderator_mail_messages', true, null),
    ('moderator_mail_threads', true, null),
    ('notification_email_settings', true, null),
    ('notifications', true, null),
    ('parental_consents', true, null),
    ('picture_checks', true, null),
    ('quote_cards', true, null),
    ('rate_limit_events', false, 'a security counter kept for two days'),
    ('reading_goals', true, null),
    ('reading_habits', true, null),
    ('reading_list_stories', true, null),
    ('reading_lists', true, null),
    ('reading_minutes', true, null),
    ('reading_positions', true, null),
    ('reading_preferences', true, null),
    ('reading_settings', true, null),
    ('remembered_places', true, null),
    ('report_detail_requests', true, null),
    ('reports', true, null),
    ('space_join_notes', true, null),
    ('space_members', true, null),
    ('space_moderation_log', true, null),
    ('space_blocks', true, null),
    ('spaces', true, null),
    ('statements_of_reasons', true, null),
    ('stories', true, null),
    ('story_archives', false, 'the stories of a closed account, kept for their writer; a person who brings them back gets them as their own stories'),
    ('story_bible_entries', true, null),
    ('story_bible_sections', true, null),
    ('story_character_fields', true, null),
    ('story_character_relationships', true, null),
    ('story_characters', true, null),
    ('story_events', true, null),
    ('story_ideas', true, null),
    ('story_likes', true, null),
    ('story_marketing', true, null),
    ('story_plan_acts', true, null),
    ('story_plans', true, null),
    ('story_series', true, null),
    ('story_series_stories', true, null),
    ('story_series_item_uses', true, null),
    ('joined_tag_stories', false, 'which stories had a tag before it was joined into another one; the file lists the tags each story has now'),
    ('story_tags', true, null),
    ('teacher_checks', true, null),
    ('topic_follows', true, null),
    ('username_approvals', false, 'a moderator''s note that a name was refused by mistake; the name itself is in the profile'),
    ('waitlist_entries', true, null),
    ('writer_spotlights', true, null),
    ('writing_days', true, null),
    ('writing_habits', true, null),
    ('writer_ranks', false, 'worked out from the person''s published chapters, which are in the export; the rank itself shows on the profile');
$$
;

CREATE OR REPLACE FUNCTION public.account_deletion_rules()
 RETURNS TABLE(table_name text, action text, step integer, why text)
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $$
  values
    ('account_deletions', 'kept', 0, 'the record that the account was deleted, with no personal data in it'),
    ('account_last_used', 'delete', 1, null),
    ('age_check_attempts', 'delete', 1, null),
    ('age_check_sessions', 'delete', 1, null),
    ('age_proof_files', 'delete', 1, 'the files themselves leave Storage through the sweep (storage_files_to_sweep())'),
    ('age_proof_guardian_links', 'delete', 1, null),
    ('appeals', 'kept', 0, 'a moderation record, kept as long as its statement of reasons and case (docs/retention.md)'),
    ('blocks', 'own_step', 0, 'deleted both ways: who the person blocked and who blocked them'),
    ('canva_connections', 'delete', 1, null),
    ('certificates', 'delete', 1, null),
    ('chapter_embeds', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_likes', 'delete', 1, null),
    ('chapter_moves', 'delete', 1, null),
    ('chapter_plan_characters', 'delete', 1, null),
    ('chapter_plans', 'delete', 2, null),
    ('chapter_revisions', 'own_step', 0, 'deleted with their chapter, unless the chapter is kept for a case'),
    ('chapter_scenes', 'delete', 1, null),
    ('chapters', 'own_step', 0, 'deleted unless under an open case'),
    ('class_chapter_opens', 'delete', 1, null),
    ('class_competition_criteria', 'delete', 2, null),
    ('class_competition_entrants', 'delete', 1, null),
    ('class_competition_results', 'delete', 1, null),
    ('class_competition_scores', 'delete', 1, null),
    ('class_competitions', 'delete', 3, null),
    ('class_criteria_templates', 'delete', 1, null),
    ('class_point_gifts', 'delete', 1, null),
    ('class_teacher_points', 'delete', 1, null),
    ('comment_downvotes', 'delete', 1, null),
    ('comment_reactions', 'delete', 1, null),
    ('comments', 'own_step', 0, 'deleted unless under an open case; one with replies keeps its place, with its words erased'),
    ('customisation_change_requests', 'delete', 1, null),
    ('consents', 'kept', 0, 'proof of what the person agreed to (GDPR art. 7(1)); how long after deletion is OPEN for the lawyer'),
    ('conversation_members', 'own_step', 0, 'marked deleted for the person, so the chat goes once the other person deletes it too'),
    ('contest_entries', 'delete', 1, null),
    ('conversations', 'kept', 0, 'the other person''s chat; removed by the chat clean-up once they delete it (S1-E9-04)'),
    ('email_outbox', 'delete', 1, null),
    ('email_unsubscribe_keys', 'delete', 1, null),
    ('exports', 'delete', 1, null),
    ('finished_thanks', 'delete', 1, null),
    ('first_reader_answers', 'own_step', 0, 'deleted both ways, unless a report holds them (S1-E3-24)'),
    ('first_reader_copies', 'own_step', 0, 'deleted unless a report holds the copy (S1-E3-24)'),
    ('first_readers', 'own_step', 0, 'deleted both ways: whom the person shared with and who shared with them'),
    ('follows_series', 'delete', 1, null),
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'earlier versions are deleted with the account, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'kept, shown as "Deleted account" (Robert, 16 Oct 2026, Q47); one the person or staff had already taken down loses its words, unless under an open case'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'kept, its starter shown as "Deleted account" (Q47); one already taken down, with nobody else''s posts, is deleted unless under an open case'),
    ('historical_document_acceptances', 'delete', 1, null),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('kept_sketches', 'delete', 1, null),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_hints', 'delete', 1, null),
    ('member_last_active', 'delete', 1, null),
    ('messages', 'own_step', 0, 'the person''s own messages are deleted, unless reported and still held (S1-E9-02)'),
    ('moderator_mail_messages', 'kept', 0, 'a moderation record, purged a year after the thread was last updated (docs/retention.md)'),
    ('moderator_mail_threads', 'kept', 0, 'a moderation record, purged a year after it was last updated (docs/retention.md)'),
    ('notification_email_settings', 'delete', 1, null),
    ('case_messages', 'delete', 1, null),
    ('notifications', 'delete', 1, null),
    ('parental_consents', 'delete', 1, null),
    ('picture_checks', 'own_step', 0, 'deleted unless a case or an authority''s order keeps the picture'),
    ('quote_cards', 'delete', 1, null),
    ('rate_limit_events', 'delete', 1, null),
    ('reading_goals', 'delete', 1, null),
    ('reading_habits', 'delete', 1, null),
    ('reading_list_stories', 'delete', 1, null),
    ('reading_lists', 'delete', 2, null),
    ('reading_minutes', 'delete', 1, null),
    ('reading_positions', 'delete', 1, null),
    ('reading_preferences', 'delete', 1, null),
    ('reading_settings', 'delete', 1, null),
    ('remembered_places', 'delete', 1, null),
    ('report_detail_requests', 'kept', 0, 'part of a report, kept as long as the report and its case (docs/retention.md)'),
    ('reports', 'kept', 0, 'a moderation record, kept as long as its case (docs/retention.md, OPEN)'),
    ('space_join_notes', 'delete', 1, null),
    ('space_members', 'delete', 1, null),
    ('space_blocks', 'kept', 0, 'keeps the space safe after the moderator who blocked leaves, shown as a deleted account; deleted with the space or with the blocked account'),
    ('space_moderation_log', 'kept', 0, 'a record of moderation in the space, kept while the space exists, the moderator shown as a deleted account'),
    ('spaces', 'kept', 0, 'the space stays for its members, its owner shown as a deleted account (a question for Robert, FORUMS-2a)'),
    ('statements_of_reasons', 'kept', 0, 'a moderation record, kept 6 months after the decision and as long as its case (DSA art. 17)'),
    ('stories', 'own_step', 0, 'deleted unless the story or one of its chapters is under an open case'),
    ('story_archives', 'kept', 0, 'the archive of an unused account''s stories, kept story_archive_years so the writer can bring them back (ARCHIVE-1)'),
    ('story_bible_entries', 'delete', 1, null),
    ('story_bible_sections', 'delete', 2, null),
    ('story_character_fields', 'delete', 1, null),
    ('story_character_relationships', 'delete', 1, null),
    ('story_characters', 'delete', 2, null),
    ('story_events', 'delete', 1, null),
    ('story_ideas', 'delete', 1, null),
    ('story_likes', 'delete', 1, null),
    ('story_marketing', 'delete', 1, null),
    ('story_plan_acts', 'delete', 2, null),
    ('story_plans', 'delete', 3, null),
    ('story_series', 'delete', 2, null),
    ('story_series_stories', 'delete', 1, null),
    ('story_series_item_uses', 'delete', 1, null),
    ('joined_tag_stories', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('story_tags', 'own_step', 0, 'deleted with their story, unless the story is kept for a case'),
    ('teacher_checks', 'delete', 1, null),
    ('topic_follows', 'delete', 1, null),
    ('username_approvals', 'delete', 1, null),
    ('waitlist_entries', 'delete', 1, null),
    ('writer_ranks', 'delete', 1, null),
    ('writer_spotlights', 'delete', 1, null),
    ('writing_days', 'delete', 1, null),
    ('writing_habits', 'delete', 1, null);
$$
;

create function public.export_without_team_messages(tables jsonb) returns jsonb
language sql immutable set search_path = '' as $$
  select (tables - 'case_messages') || jsonb_build_object(
    'notifications', coalesce((
      select jsonb_agg(listed.entry order by listed.position)
      from jsonb_array_elements(tables -> 'notifications') with ordinality as listed(entry, position)
      where listed.entry ->> 'kind' is distinct from 'team_message'), '[]'::jsonb));
$$;
comment on function public.export_without_team_messages(jsonb) is
  'Internal: the tables of a data copy without the messages from the team and their notifications. The whole group goes, because an empty one would say that there was no message (S1-E10-41).';
revoke all on function public.export_without_team_messages(jsonb) from public, anon, authenticated;

CREATE OR REPLACE FUNCTION public.admin_data_request_export(target_request_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  request public.data_requests := public.admin_data_request_copy_target(target_request_id);
  tables jsonb;
begin
  perform public.log_staff_action('data_request.copy_read', 'data_requests', request.id::text,
    request.user_id, null, null, null);
  -- Step 2 (S1-E10-41): a parent's copy leaves a message from the team out, and so does a copy that
  -- somebody without the safeguarding permission makes. What was left out is logged for that staff only.
  tables := public.export_tables_of(request.user_id);
  if request.goes_to_parent or not public.staff_may('safeguarding', 'act') then
    if jsonb_array_length(tables -> 'case_messages') > 0 then
      perform public.log_staff_action('data_request.message_left_out', 'data_requests', request.id::text,
        request.user_id, case when request.goes_to_parent then 'goes_to_parent' else 'made_without_permission' end);
    end if;
    tables := public.export_without_team_messages(tables);
  end if;
  return jsonb_build_object(
    'format', 'data-export/1',
    'made_at', now(),
    'user_id', request.user_id,
    'account', public.export_account_of(request.user_id),
    'library', public.export_library_of(request.user_id),
    'tables', tables);
end;
$function$
;
comment on function public.admin_data_request_export(uuid) is
  'Staff read a data request''s person''s data, as my_data_export() gives it, logged. A parent''s copy leaves out a message from the team (S1-E11-09, S1-E10-41).';

create function public.admin_data_request_left_out(target_request_id uuid) returns text
language sql stable security definer set search_path = '' as $$
  select audit_log.reason from public.audit_log
  where audit_log.action = 'data_request.message_left_out'
    and audit_log.target_type = 'data_requests' and audit_log.target_id = target_request_id::text
    and public.staff_may('data_requests', 'act') and public.staff_may('safeguarding', 'view')
  order by audit_log.created_at desc
  limit 1;
$$;
comment on function public.admin_data_request_left_out(uuid) is
  'Staff with the safeguarding permission, on a data request: why a message from the team was left out of its copy (goes_to_parent, made_without_permission). Null for everybody else, and when nothing was left out (PRIVACY, 1 January 2027; S1-E10-41).';
revoke all on function public.admin_data_request_left_out(uuid) from public, anon;
grant execute on function public.admin_data_request_left_out(uuid) to authenticated;

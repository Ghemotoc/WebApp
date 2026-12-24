-- Safety for each new language, part 2 (story S1-E18-04): a moderator can have a reported text
-- translated by a machine, and a ban that follows needs a second yes.
--
-- What it does, top to bottom:
--   1. two switches, both off: case_translation, and case_translation_safeguarding for cases about
--      children's safety. They stay off until the privacy lead approves a service, its agreement is
--      signed and the Privacy notice names it (GDPR art. 13 and 28);
--   2. a case remembers that its text was translated and who first asked for a ban, and when;
--   3. case_translation_parts(): the texts of a case, cut to what a decision needs, without names;
--   4. admin_case_translation(), admin_case_texts_to_translate() and admin_mark_case_translated(): what
--      the case page and our server call. No translation is stored;
--   5. the second yes: ban_has_second_yes() suspends the account and tells the person at once; a second
--      moderator confirms the ban, or the same one after 24 hours while there is only one;
--   6. a statement of reasons says when a machine translated the text (DSA art. 17(3)(c));
--   7. a language may open without a moderator who reads it once case_translation is on.
--
-- Who calls it: the case page (src/features/moderation/) and server/translate-case.ts.

/* ---------- 1. The switches ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('case_translation', false, false,
   'Translate button on a case page (S1-E18-04). Needs first: the privacy lead''s yes to the service, its agreement and a line in the Privacy notice.'),
  ('case_translation_safeguarding', false, false,
   'The same button on cases about children''s safety (S1-E18-04). Needs its own yes, and case_translation on.')
on conflict (key) do nothing;

/* ---------- 2. What a case remembers ---------- */

alter table public.cases
  add column translated_at timestamptz,
  add column ban_asked_by_user_id uuid references public.profiles (id),
  add column ban_asked_at timestamptz,
  add constraint cases_ban_asked_fields_go_together
    check ((ban_asked_by_user_id is null) = (ban_asked_at is null));

comment on column public.cases.translated_at is
  'When a machine last translated the case''s text for a moderator; the translation itself is never stored (S1-E18-04).';
comment on column public.cases.ban_asked_by_user_id is
  'The moderator who first chose a ban on a translated case; a second yes closes the account (S1-E18-04).';
comment on column public.cases.ban_asked_at is
  'When that first choice was made. The same moderator may confirm it 24 hours later, while there is only one (S1-E18-04).';

create index cases_ban_asked_by_user_id_fk_idx on public.cases (ban_asked_by_user_id);

alter table public.statements_of_reasons
  add column machine_translated boolean not null default false;

comment on column public.statements_of_reasons.machine_translated is
  'True when a machine translated the text for the moderator, which the statement then says (DSA art. 17(3)(c); S1-E18-04).';

/* ---------- 3. The texts ---------- */

/**
 * One text of a case, cut to a length.
 *
 * Inputs: its kind (title, text, message, report or appeal), its words, whether these are the reported
 *   words, and the longest length.
 * Returns: {kind, text, is_reported, is_cut}, or null when there are no words.
 * Who calls it: the functions below.
 */
create function public.case_translation_part(
  part_kind text, words text, is_reported boolean, longest integer
)
returns jsonb
language sql
immutable
set search_path = ''
as $$
  select case when btrim(coalesce(words, '')) <> '' then jsonb_build_object(
    'kind', part_kind,
    'text', left(btrim(words), longest),
    'is_reported', is_reported,
    'is_cut', char_length(btrim(words)) > longest) end;
$$;

comment on function public.case_translation_part(text, text, boolean, integer) is
  'One text of a case for the Translate button, cut to a length; null when there are no words (S1-E18-04).';
revoke all on function public.case_translation_part(text, text, boolean, integer) from public, anon, authenticated;

/**
 * The part of a long text around the words somebody reported.
 *
 * Inputs: the whole text and the reported passage, or null.
 * Returns: up to 1,500 characters on each side of the passage; the whole text when there is no passage
 *   or it isn't in the text any more.
 * Who calls it: case_item_parts().
 */
create function public.text_around_passage(whole_text text, passage text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when coalesce(passage, '') = '' or strpos(whole_text, passage) = 0 then whole_text
    else substr(whole_text, greatest(strpos(whole_text, passage) - 1500, 1),
      least(strpos(whole_text, passage) - 1, 1500) + char_length(passage) + 1500)
  end;
$$;

comment on function public.text_around_passage(text, text) is
  'The part of a long text around the reported passage, 1,500 characters on each side (S1-E18-04).';
revoke all on function public.text_around_passage(text, text) from public, anon, authenticated;

/**
 * The words of the reported item itself, in the order a page shows them.
 *
 * Input: the case.
 * Returns: one row for each text: {kind, text, is_reported, is_cut} with its place. A private message
 *   comes with the five before it, without usernames: the service needs the words, not who wrote them
 *   (GDPR art. 5(1)(c)). A picture has no words.
 * Who calls it: case_translation_parts().
 */
create function public.case_item_parts(target public.cases)
returns table (place integer, part jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  with content as (
    select coalesce(public.case_item_content(target), '{}'::jsonb) as item
  ),
  -- The passage a reader selected when reporting copied work.
  passage as (
    select reports.reported_passage as words from public.reports
    where reports.case_id = target.id and reports.reported_passage is not null
    order by reports.created_at limit 1
  ),
  chat as (
    select message.value as item, message.ordinality
    from content, jsonb_array_elements(coalesce(content.item -> 'context', '[]'::jsonb))
      with ordinality as message
    where target.item_type = 'message'
    order by message.ordinality desc limit 6
  )
  -- A private message and the ones just before it.
  select 100 + chat.ordinality::integer,
    public.case_translation_part('message', chat.item ->> 'text', (chat.item ->> 'is_reported')::boolean, 2000)
  from chat
  union all
  -- Everything else: the named texts of the item. A name of a person (handle, pen name) stays out.
  select field.place,
    public.case_translation_part(field.kind,
      public.text_around_passage(content.item ->> field.key, (select passage.words from passage)), true, 4000)
  from content
  cross join (values (1, 'title', 'title'), (2, 'name', 'title'), (3, 'headline', 'text'), (4, 'blurb', 'text'),
    (5, 'bio', 'text'), (6, 'description', 'text'), (7, 'rules', 'text'), (8, 'text', 'text'))
    as field (place, key, kind)
  where target.item_type not in ('message', 'picture')
    and jsonb_typeof(content.item -> field.key) = 'string'
  union all
  -- A character sheet or a competition's criteria: their words, each on its own line, without IDs,
  -- addresses and the like.
  select 20, public.case_translation_part('text', string_agg(leaf.words, E'\n'), true, 4000)
  from (
    select value #>> '{}' as words
    from content
    cross join (values ('text'), ('rules'), ('criteria')) as field (key)
    cross join jsonb_path_query(content.item -> field.key, 'strict $.** ? (@.type() == "string")') as value
    where target.item_type not in ('message', 'picture')
      and jsonb_typeof(content.item -> field.key) in ('object', 'array')
  ) as leaf
  where leaf.words !~ '^(https?://\S*|[0-9a-f-]{36}|[a-z_]+|[0-9T:.+ -]+)$';
$$;

comment on function public.case_item_parts(public.cases) is
  'The words of the reported item for the Translate button, without usernames (S1-E18-04).';
revoke all on function public.case_item_parts(public.cases) from public, anon, authenticated;

/**
 * Every text of a case that a moderator may have translated: the item, what reporters wrote and the
 * words of an open appeal ("In an appeal, the member may explain the words, and staff translate them
 * again").
 *
 * Input: the case.
 * Returns: a list of {kind, text, is_reported, is_cut}; empty when there is nothing to translate.
 * Who calls it: admin_case_translation() and admin_case_texts_to_translate().
 */
create function public.case_translation_parts(target public.cases)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(parts.part order by parts.place, parts.written_at), '[]'::jsonb)
  from (
    select item.place, null::timestamptz as written_at, item.part from public.case_item_parts(target) as item
    union all
    -- The newest five notes of reporters, never who wrote them.
    (select 200, reports.created_at, public.case_translation_part('report', reports.details, false, 1000)
     from public.reports where reports.case_id = target.id and reports.details is not null
     order by reports.created_at desc limit 5)
    union all
    select 300, appeals.created_at, public.case_translation_part('appeal', appeals.explanation, false, 4000)
    from public.appeals
    join public.statements_of_reasons as statements on statements.id = appeals.statement_id
    left join public.sanctions on sanctions.id = statements.sanction_id
    where appeals.status = 'open' and target.id in (statements.case_id, sanctions.case_id)
  ) as parts
  where parts.part is not null;
$$;

comment on function public.case_translation_parts(public.cases) is
  'Every text of a case a moderator may have translated: the item, the notes of reporters and an open appeal (S1-E18-04).';
revoke all on function public.case_translation_parts(public.cases) from public, anon, authenticated;

/* ---------- 4. What the case page and the server call ---------- */

/**
 * Whether a case is about children's safety, so its text leaves only with the second switch.
 *
 * Input: the case.
 * Returns: true for a safeguarding case, a report of child sexual content or a threat to a minor, and a
 *   case with the record of a suspected abuse image.
 * Who calls it: may_translate_case().
 */
create function public.is_child_safety_case(target public.cases)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target.is_safeguarding
    or coalesce(target.top_reason in ('child_sexual_content', 'threat_to_minor'), false)
    or exists (select 1 from public.reports where reports.case_id = target.id
               and reports.reason in ('child_sexual_content', 'threat_to_minor'))
    or exists (select 1 from public.abuse_image_evidence where abuse_image_evidence.case_id = target.id);
$$;

comment on function public.is_child_safety_case(public.cases) is
  'Whether a case is about the safety of children; its text leaves only with case_translation_safeguarding on (S1-E18-04).';
revoke all on function public.is_child_safety_case(public.cases) from public, anon, authenticated;

/**
 * Whether the signed-in moderator may have this case translated now.
 *
 * Input: the case.
 * Returns: true for a moderator who may see and decide it, with the switches on.
 * Who calls it: the three functions below.
 */
create function public.may_translate_case(target public.cases)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target.id is not null
    and public.staff_may('moderation', 'act') and public.may_see_case(target.is_safeguarding)
    and public.is_feature_enabled('case_translation')
    and (not public.is_child_safety_case(target) or public.is_feature_enabled('case_translation_safeguarding'));
$$;

comment on function public.may_translate_case(public.cases) is
  'Whether the signed-in moderator may have this case translated now (S1-E18-04).';
revoke all on function public.may_translate_case(public.cases) from public, anon, authenticated;

/**
 * Whether the signed-in moderator may give the second yes to a ban on this case.
 *
 * Input: the case, with ban_asked_at set.
 * Returns: true for another moderator; for the one who asked, true after 24 hours while there is no other
 *   (the same question appeals ask: another_appeals_decider_exists()).
 * Who calls it: admin_case_translation() and ban_has_second_yes().
 */
create function public.may_confirm_ban(target public.cases)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select target.ban_asked_at is not null and (
    target.ban_asked_by_user_id <> (select auth.uid())
    or (target.ban_asked_at <= now() - interval '24 hours' and not public.another_appeals_decider_exists()));
$$;

comment on function public.may_confirm_ban(public.cases) is
  'Whether the signed-in moderator may give the second yes to a ban on a translated case (S1-E18-04).';
revoke all on function public.may_confirm_ban(public.cases) from public, anon, authenticated;

/**
 * What the case page shows about translating: the button, whether it was used, and the wait for a second
 * yes. It reads no words, so nothing is logged.
 *
 * Input: the case's ID.
 * Returns: {is_offered, translated_at, ban_asked_at, may_confirm_ban, needs_another_moderator}.
 * Errors: insufficient_privilege for anyone who may not see the case.
 * Who calls it: src/features/moderation/api/caseTranslation.ts.
 */
create function public.admin_case_translation(target_case_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  target public.cases;
begin
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.may_see_case(target.is_safeguarding) then
    raise exception 'You can''t see this case.' using errcode = 'insufficient_privilege';
  end if;
  return jsonb_build_object(
    'is_offered', public.may_translate_case(target)
      and jsonb_array_length(public.case_translation_parts(target)) > 0,
    'translated_at', target.translated_at,
    'ban_asked_at', case when target.status = 'open' then target.ban_asked_at end,
    'may_confirm_ban', public.may_confirm_ban(target),
    'needs_another_moderator', coalesce(target.ban_asked_by_user_id = (select auth.uid()), false)
      and public.another_appeals_decider_exists());
end;
$$;

comment on function public.admin_case_translation(uuid) is
  'What the case page shows about translating and a waiting ban; no words of the case (S1-E18-04).';
revoke all on function public.admin_case_translation(uuid) from public, anon, authenticated;
grant execute on function public.admin_case_translation(uuid) to authenticated;

/**
 * The texts our server sends to the translation service, for one press of the button.
 *
 * Input: the case's ID.
 * Returns: the list of case_translation_parts().
 * Errors: insufficient_privilege when this moderator may not have it translated now (role, session,
 *   safeguarding permission or a switch that is off).
 * Who calls it: server/translate-case.ts, with the moderator's own sign-in.
 */
create function public.admin_case_texts_to_translate(target_case_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases;
begin
  select * into target from public.cases where id = target_case_id;
  if target.id is null or not public.may_translate_case(target) then
    raise exception 'You can''t have this case translated.' using errcode = 'insufficient_privilege';
  end if;
  -- Words of a member leave for a service, so the log says who asked and for which case, never the words.
  perform public.log_staff_action('sensitive_read.case_translation', 'cases', target.id::text, target.user_id);
  return public.case_translation_parts(target);
end;
$$;

comment on function public.admin_case_texts_to_translate(uuid) is
  'The texts our server sends to the translation service, logged as a sensitive read (S1-E18-04).';
revoke all on function public.admin_case_texts_to_translate(uuid) from public, anon, authenticated;
grant execute on function public.admin_case_texts_to_translate(uuid) to authenticated;

/**
 * Remembers that a translation of the case is about to be shown, so a ban asks for a second yes and the
 * notice says that a machine translated the text.
 *
 * Input: the case's ID.
 * Returns: when.
 * Errors: insufficient_privilege as above. The server shows no translation when this fails.
 * Who calls it: server/translate-case.ts.
 */
create function public.admin_mark_case_translated(target_case_id uuid)
returns timestamptz
language plpgsql
security definer
set search_path = ''
as $$
declare
  target public.cases;
begin
  select * into target from public.cases where id = target_case_id for update;
  if target.id is null or not public.may_translate_case(target) then
    raise exception 'You can''t have this case translated.' using errcode = 'insufficient_privilege';
  end if;
  update public.cases set translated_at = now() where id = target.id;
  return now();
end;
$$;

comment on function public.admin_mark_case_translated(uuid) is
  'Remembers that a case was translated: a ban then needs a second yes and the notice says it (S1-E18-04).';
revoke all on function public.admin_mark_case_translated(uuid) from public, anon, authenticated;
grant execute on function public.admin_mark_case_translated(uuid) to authenticated;

/* ---------- 5. The second yes ---------- */

/**
 * Suspends the account of a translated case until the ban is confirmed, and tells the person at once,
 * with the reason and the way to appeal (DSA art. 17).
 *
 * Inputs: the case, the moderator's note and the message to the person.
 * Returns: nothing. An account that is suspended already stays so, and gets no second notice.
 * Errors: check_violation with the hint person_message_missing, and those of admin_apply_sanction().
 * Who calls it: ban_has_second_yes().
 */
create function public.hold_ban(target public.cases, note_text text, message_to_person text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  hold_id uuid;
  case_ground record;
begin
  -- Step 1: the reason in words, asked for now and not at the second yes.
  if btrim(coalesce(message_to_person, '')) = '' then
    raise exception 'Write the reason for the person.'
      using errcode = 'check_violation', hint = 'person_message_missing';
  end if;
  update public.cases set ban_asked_by_user_id = (select auth.uid()), ban_asked_at = now() where id = target.id;
  if (public.active_sanction(target.user_id, 'suspension')).id is not null then
    return;
  end if;
  -- Step 2: the longest suspension. The decision on the case ends or replaces it.
  hold_id := public.admin_apply_sanction(target.user_id, 'suspension', 30, target.id, note_text, message_to_person);
  -- Step 3: the notice, without the case: a case's own notice goes out only when it is decided.
  select * into case_ground from public.statement_ground_for_case(target);
  perform public.issue_statement_of_reasons(target.user_id, 'suspend', case_ground.ground, case_ground.ground_key,
    message_to_person, jsonb_build_object('sanction_id', hold_id, 'item_type', target.item_type,
      'item_id', target.item_id, 'automated_detection', target.source = 'picture_check',
      'restriction_ends_at', (select sanctions.ends_at from public.sanctions where sanctions.id = hold_id)));
end;
$$;

comment on function public.hold_ban(public.cases, text, text) is
  'The first yes to a ban on a translated case: suspends the account and tells the person at once (S1-E18-04; DSA art. 17).';
revoke all on function public.hold_ban(public.cases, text, text) from public, anon, authenticated;

/**
 * Whether a ban on this case may go ahead now. A machine can mistake one word for another, so a ban on a
 * translated case needs a second yes (the safety conditions for new languages, 23 Dec 2026).
 *
 * Inputs: the case, the note and the message to the person.
 * Returns: true for a case nobody had translated, and for the second yes; false when this was the first
 *   yes, which suspended the account.
 * Errors: check_violation with the hint second_yes_too_early when the same moderator confirms too soon
 *   or another one is there to do it.
 * Who calls it: admin_decide_case(). "Sexual image of a minor" has its own step and never waits here.
 */
create function public.ban_has_second_yes(target public.cases, note_text text, message_to_person text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  -- The first yes counts even if the switch went off since: the question is still open.
  if target.translated_at is null and target.ban_asked_at is null then
    return true;
  end if;
  if target.ban_asked_at is null then
    perform public.hold_ban(target, note_text, message_to_person);
    return false;
  end if;
  if not public.may_confirm_ban(target) then
    raise exception 'Somebody else confirms this ban, or the same person after 24 hours.'
      using errcode = 'check_violation', hint = 'second_yes_too_early';
  end if;
  return true;
end;
$$;

comment on function public.ban_has_second_yes(public.cases, text, text) is
  'Whether a ban on this case may go ahead: always on a case nobody had translated, else at the second yes (S1-E18-04).';
revoke all on function public.ban_has_second_yes(public.cases, text, text) from public, anon, authenticated;

/**
 * Ends the suspension that waited for a second yes, when the case is decided another way.
 *
 * Input: the case, still open. An open case has no other suspension of its own.
 * Returns: nothing.
 * Who calls it: admin_decide_case().
 */
create function public.end_ban_hold(target public.cases)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  hold_id uuid;
begin
  if target.ban_asked_at is null then
    return;
  end if;
  select sanctions.id into hold_id from public.sanctions
  where sanctions.case_id = target.id and sanctions.kind = 'suspension' and sanctions.lifted_at is null
    and sanctions.ends_at > now();
  if hold_id is not null then
    perform public.admin_lift_sanction(hold_id, 'The case was decided without a ban.');
  end if;
end;
$$;

comment on function public.end_ban_hold(public.cases) is
  'Ends the suspension that waited for a second yes when the case is decided another way (S1-E18-04).';
revoke all on function public.end_ban_hold(public.cases) from public, anon, authenticated;

-- The same function as before with step 4 added.
create or replace function public.admin_decide_case(target_case_id uuid, chosen_action public.moderation_action, note_text text, suspension_days integer default null, message_to_person text default null) returns boolean
language plpgsql security definer
set search_path = ''
as $$
declare
  target public.cases;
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
    raise exception 'Use "Sexual image of a minor" on this case.' using errcode = 'check_violation',
      hint = 'use_abuse_image_step';
  end if;
  -- Step 3: "restrict" (QA-9) is for a story readers can still see, and not already restricted.
  if chosen_action = 'restrict' then
    perform public.require_story_restrictable_by_case(target);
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
  -- Step 5: the shared steps, with the statement of reasons.
  perform public.decide_case(target, chosen_action, note_text, message_to_person, suspension_days, true);
  return true;
end;
$$;

/* ---------- 6. The notice says it ---------- */

/**
 * Marks a statement of reasons when a machine translated the text of its case (DSA art. 17(3)(c)).
 *
 * When: before a statement is stored, from issue_statement_of_reasons().
 * Returns: the row, with machine_translated set.
 */
create function public.statements_mark_machine_translation()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  new.machine_translated := new.machine_translated or exists (
    select 1 from public.cases
    where cases.translated_at is not null
      and cases.id = coalesce(new.case_id,
        (select sanctions.case_id from public.sanctions where sanctions.id = new.sanction_id)));
  return new;
end;
$$;

comment on function public.statements_mark_machine_translation() is
  'Marks a statement of reasons when a machine translated the text of its case (DSA art. 17(3)(c); S1-E18-04).';
revoke all on function public.statements_mark_machine_translation() from public, anon, authenticated;

create trigger statements_mark_machine_translation
  before insert on public.statements_of_reasons
  for each row execute function public.statements_mark_machine_translation();

-- The same function as before with machine_translated added; the site and the ban email read it.
create or replace function public.statement_json(target public.statements_of_reasons) returns jsonb
language sql stable security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'reference', target.reference,
    'action', target.action,
    'item_type', target.item_type,
    'item_summary', target.item_summary,
    'facts', target.facts,
    'ground', target.ground,
    'ground_key', target.ground_key,
    'automated_detection', target.automated_detection,
    'automated_decision', target.automated_decision,
    'machine_translated', target.machine_translated,
    'restriction_ends_at', target.restriction_ends_at,
    'ban_can_end', target.action = 'ban' and public.is_feature_enabled('banned_account_rights'),
    'appeal_until', target.appeal_until,
    'can_challenge', target.appeal_until > now(),
    'can_appeal', target.appeal_until > now()
      and not exists (select 1 from public.appeals where appeals.statement_id = target.id and appeals.status = 'open'),
    'appeal', (select jsonb_build_object('reference', appeals.reference, 'status', appeals.status,
                 'created_at', appeals.created_at, 'decided_at', appeals.decided_at,
                 'message', appeals.message_to_person)
               from public.appeals where appeals.statement_id = target.id
               order by appeals.created_at desc limit 1),
    'issued_at', target.issued_at,
    'case_reference', (select cases.reference from public.cases where cases.id = target.case_id));
$$;

/* ---------- 7. Opening a language ---------- */

-- The same function as before with step 2 changed.
create or replace function public.admin_set_language_status(language_code text, new_status public.language_status) returns public.language_status
language plpgsql security definer
set search_path = ''
as $$
declare
  target public.languages;
  moderator_count integer;
  missing_count integer;
begin
  perform public.require_settings_staff();
  select * into target from public.languages where code = language_code for update;
  if target.id is null then
    raise exception 'There is no such language.' using errcode = 'no_data_found';
  end if;
  -- Step 1: Romanian and English stay open: every screen is written in them. MARKETS-2a: the
  -- Nordic interface languages (sv, da, nb) open and close like any other.
  if target.is_interface and target.code in ('ro', 'en') and new_status <> 'open' then
    raise exception 'The interface is in this language, so it stays open.' using errcode = 'check_violation', hint = 'interface_language';
  end if;
  -- Step 2: criterion 2: a language opens only with a moderator who reads it, or once moderators can
  -- have a reported text translated on the case page (S1-E18-04).
  select moderators into moderator_count from public.language_moderator_counts() where code = language_code;
  if new_status <> 'closed' and coalesce(moderator_count, 0) = 0
     and not public.is_feature_enabled('case_translation') then
    raise exception 'No moderator who reads this language is on the rota yet.' using errcode = 'check_violation', hint = 'no_moderator';
  end if;
  -- Step 3 (S1-E18-16): an interface language opens only when every approved tag, genre and mood
  -- has a name in it. The count goes with the refusal, so the page can say how many are missing.
  if new_status = 'open' and target.status <> 'open' and target.is_interface then
    select count(*) into missing_count from public.names_missing_in(target.code) where not is_waiting;
    if missing_count > 0 then
      raise exception '% names are missing in this language.', missing_count
        using errcode = 'check_violation', hint = 'names_missing', detail = missing_count::text;
    end if;
    -- Step 4 (S1-E18-04): and only with its word lists, its help numbers and checked report texts.
    perform public.require_language_safety(target.code);
  end if;
  update public.languages set status = new_status where id = target.id;
  perform public.log_staff_action('settings.language_status', 'languages', target.code, null, null,
    jsonb_build_object('status', target.status), jsonb_build_object('status', new_status));
  return new_status;
end;
$$;


/**
 * s1_e10_40_statement_names_the_words: a decision about an earlier text says which words it is about.
 *
 * Story: S1-E10-40, part 2 (Laura, LEGAL, 26 Dec 2026; DSA art. 17(3)(b): the statement of reasons
 * gives the facts we relied on). When the text changed after the report, the moderator can pick the
 * words the decision is about from the text the case kept (part 1). The person then reads "This
 * decision is about your text as it was on ...", on the site and in the email about a ban.
 *
 * What it changes: two columns on statements_of_reasons, two more optional inputs on
 * admin_decide_case(), and new versions of statement_json() and ban_reasons_json(). No row changes.
 * Never quoted: a private message (Vera, PRIVACY, 23 Dec 2026: the other person's details can be in
 * it), words that are illegal to repeat (child sexual abuse, terrorism, an authority's order) and any
 * words in a safeguarding case (Nora, SAFETY, 26 Dec 2026: the letter must not show which words we
 * have). The moderator describes those in the message, or only names the rule.
 * Test: supabase/tests/database/703-report-keeps-the-text.test.sql, part 6b.
 */

alter table public.statements_of_reasons
  add column kept_text_at timestamptz,
  add column kept_text_words text,
  add constraint statements_of_reasons_kept_text_is_whole check (
    (kept_text_at is null) = (kept_text_words is null)
    and (kept_text_words is null or char_length(kept_text_words) between 1 and 1000));
comment on column public.statements_of_reasons.kept_text_at is
  'When the case kept the text the decision is about; null when the decision is about the text of now (S1-E10-40).';
comment on column public.statements_of_reasons.kept_text_words is
  'The person''s own words the decision is about, as the case kept them (S1-E10-40; DSA art. 17(3)(b)).';

/* ---------- 1. The check ---------- */

/**
 * require_quote_of_kept_text: the kept text a moderator quotes from, or an error.
 *
 * @param target - the case
 * @param chosen_action - the decision; "No action" sends no statement, so it quotes nothing
 * @param kept_text_id - which kept version
 * @param quote - the words; spaces and line breaks don't have to match
 * @returns the kept text
 * Errors: check_violation with the hint quote_not_allowed (no statement, a private message, a case
 *   about the safety of a child or words that are illegal to repeat) or quote_not_found (the words are not in that text, or are too long).
 */
create function public.require_quote_of_kept_text(
  target public.cases, chosen_action public.moderation_action, kept_text_id uuid, quote text)
returns public.case_kept_texts
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  kept public.case_kept_texts;
  -- A line break and three spaces count as one space, on both sides.
  plain_quote text := btrim(regexp_replace(coalesce(quote, ''), '\s+', ' ', 'g'));
begin
  -- Step 1: may these words be repeated at all?
  if chosen_action = 'no_action' or target.item_type = 'message' or public.is_child_safety_case(target)
     or (select ground.ground_key from public.statement_ground_for_case(target) as ground)
        in ('child_sexual_content', 'terrorism', 'authority_order') then
    raise exception 'Describe these words in the message instead of quoting them.'
      using errcode = 'check_violation', hint = 'quote_not_allowed';
  end if;
  -- Step 2: the version belongs to this case, and the words stand in one of its lines.
  select * into kept from public.case_kept_texts
  where case_kept_texts.id = require_quote_of_kept_text.kept_text_id and case_kept_texts.case_id = target.id;
  if kept.id is null or char_length(btrim(coalesce(quote, ''))) not between 1 and 1000 or not exists (
      select 1 from jsonb_array_elements(kept.words) as line
      where position(plain_quote in regexp_replace(line ->> 'words', '\s+', ' ', 'g')) > 0) then
    raise exception 'These words are not in the text that was reported.'
      using errcode = 'check_violation', hint = 'quote_not_found';
  end if;
  return kept;
end;
$$;
comment on function public.require_quote_of_kept_text(public.cases, public.moderation_action, uuid, text) is
  'Internal: checks the words a decision quotes from the text a case kept (S1-E10-40).';
revoke all on function public.require_quote_of_kept_text(public.cases, public.moderation_action, uuid, text)
  from public, anon, authenticated;

/* ---------- 2. The decision ---------- */

/**
 * admin_decide_case: a moderator decides an open case (S1-E10-03a).
 *
 * As before, with two more inputs that may be left out (S1-E10-40): kept_text_id, the kept version, and
 * kept_text_quote, the words in it that the decision is about. The old version is dropped first,
 * because two versions with optional inputs would leave the database unsure which one is meant.
 */
drop function public.admin_decide_case(uuid, public.moderation_action, text, integer, text);
create function public.admin_decide_case(
  target_case_id uuid, chosen_action public.moderation_action, note_text text, suspension_days integer default null, message_to_person text default null,
  kept_text_id uuid default null, kept_text_quote text default null)
returns boolean
language plpgsql security definer
set search_path to ''
as $$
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
$$;
comment on function public.admin_decide_case(uuid, public.moderation_action, text, integer, text, uuid, text) is
  'Moderators decide an open case; the action is carried out, the statement of reasons sent and the reporters told. It can name the earlier words the decision is about (S1-E10-03a, S1-E10-04, S1-E10-06, S1-E10-40).';
revoke all on function public.admin_decide_case(uuid, public.moderation_action, text, integer, text, uuid, text)
  from public, anon;
grant execute on function public.admin_decide_case(uuid, public.moderation_action, text, integer, text, uuid, text)
  to authenticated;

/* ---------- 3. What the person reads ---------- */

/**
 * statement_json: one statement of reasons as the screens draw it, never a user ID (S1-E10-04). New: the
 * earlier words the decision is about (S1-E10-40).
 */
create or replace function public.statement_json(target public.statements_of_reasons)
returns jsonb
language sql stable security definer
set search_path to ''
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
    -- The earlier words the decision is about, and their day (S1-E10-40); null on most statements.
    'kept_text_at', target.kept_text_at,
    'kept_text_words', target.kept_text_words,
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

/**
 * ban_reasons_json: the reasons for a ban, for the email about it (S1-E13-14). New: the email leaves out
 * the quoted words wherever it leaves out what the decision is about (S1-E10-40).
 */
create or replace function public.ban_reasons_json(statement_reference text)
returns jsonb
language sql stable security definer
set search_path to ''
as $$
  select public.statement_json(statements)
    || case when statements.item_type in ('message', 'space_join_note', 'class_point_note', 'class_teacher_note')
                 or (statements.ground_key in ('child_sexual_content', 'terrorism', 'authority_order')
                     and statements.item_type not in ('profile', 'story', 'chapter', 'picture'))
            then jsonb_build_object('item_summary', null,
              -- What the email may not name, it may not quote either (S1-E10-40).
              'kept_text_at', null, 'kept_text_words', null) else '{}'::jsonb end
  from public.statements_of_reasons as statements
  where statements.reference = statement_reference;
$$;

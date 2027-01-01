/*
 * S1-E10-44: the daily totals say if a report waits.
 *
 * platform_totals() gets one more question, "reports_waiting". Its answer holds two values, each yes or
 * no: urgent_report_waiting and report_late. It is counted at the moment of the question and never stored,
 * in no table and no log: platform_total_calls keeps only the time and the question, as for every other
 * one (SAFETY, PRIVACY and SECURITY, 1 January 2027). platform_total_answers and its list of questions
 * don't change.
 * What it changes: the list of platform_total_calls, platform_totals() and one new internal function.
 * Tested in: supabase/tests/database/662-platform-totals.test.sql.
 */

/* ---------- 1. The list of questions a call may name ---------- */

alter table public.platform_total_calls
  drop constraint platform_total_calls_question_known,
  add constraint platform_total_calls_question_known check (
    question in ('members', 'works', 'constant_writers', 'database_size', 'night_jobs', 'reports_waiting'));

/* ---------- 2. The answer ---------- */

/*
 * platform_total_reports_waiting(): whether a report waits for the staff, as two yes or no values.
 *
 * - urgent_report_waiting: a case with a deadline of an hour or a day is open, or a message from the
 *   public form that is as urgent waits without a case.
 * - report_late: any other open case is past its deadline, or any other message from the public form has
 *   waited without a case for more than 7 days.
 * Returns: {"urgent_report_waiting": false, "report_late": false}, and nothing else: no number, no
 * reference, no kind of report and no person.
 * Who may call it: only platform_totals(), after the key, the switch and the daily limit. Errors: it
 * catches none, because an error is not a "no" (SECURITY, 1 January 2027).
 */
create function public.platform_total_reports_waiting()
returns jsonb
language sql stable security definer set search_path = ''
as $$
  with waiting_cases as (
    -- Step 1: every open case, of any kind.
    select cases.tier in ('one_hour', 'same_day') as is_urgent, cases.deadline_at
    from public.cases
    where cases.status = 'open'
  ),
  waiting_notices as (
    -- Step 2: the messages from the public form without a case. They have no deadline of their own.
    select notices.received_at,
      notices.kind = 'removal_order' or coalesce(notices.reason in (
        'child_sexual_content', 'threat_to_minor', 'self_harm', 'terrorism'), false) as is_urgent
    from public.public_notices as notices
    where notices.case_id is null and notices.closed_at is null
  )
  -- Step 3: two answers, each yes or no.
  select jsonb_build_object(
    'urgent_report_waiting',
      exists (select 1 from waiting_cases where is_urgent)
      or exists (select 1 from waiting_notices where is_urgent),
    'report_late',
      exists (select 1 from waiting_cases where not is_urgent and deadline_at < now())
      or exists (select 1 from waiting_notices where not is_urgent and received_at < now() - interval '7 days'));
$$;
comment on function public.platform_total_reports_waiting() is
  'Internal: the answer to "reports_waiting": two yes or no values, counted when asked and never stored (S1-E10-44).';
revoke all on function public.platform_total_reports_waiting() from public, anon, authenticated;

/* ---------- 3. The door ---------- */

/*
 * platform_totals(): as before (S1-E1-17), with the question "reports_waiting". It is the only one that is
 * counted while the caller waits; every other answer is read from the stored rows.
 *
 * Input: the name of a question. Returns: {"status", "question", "counted_at", "answer"}, or a status alone:
 * refused, unknown_question, limit_reached or not_ready.
 * Who may call it: a visitor who isn't signed in and sends the key in a header. Errors: none of its own.
 */
create or replace function public.platform_totals(question_name text)
returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  daily_limit constant integer := 200;
  day_start timestamptz := public.romania_today()::timestamp at time zone 'Europe/Bucharest';
  newest public.platform_total_answers;
begin
  -- Step 1: the key, before anything else.
  if not public.platform_totals_key_matches() or not public.is_feature_enabled('platform_totals') then
    return jsonb_build_object('status', 'refused');
  end if;

  -- Step 2: only names from the list.
  if question_name is null or question_name not in (
    'members', 'works', 'constant_writers', 'database_size', 'night_jobs', 'reports_waiting') then
    return jsonb_build_object('status', 'unknown_question');
  end if;

  -- Step 3: the daily limit. One call at a time, so two together can't both be number 200.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('platform_totals'));
  if (select count(*) from public.platform_total_calls where called_at >= day_start) >= daily_limit then
    return jsonb_build_object('status', 'limit_reached');
  end if;
  insert into public.platform_total_calls (question) values (question_name);

  -- Step 4: whether a report waits is counted now and never stored (S1-E10-44).
  if question_name = 'reports_waiting' then
    return jsonb_build_object('status', 'ok', 'question', question_name,
      'counted_at', now(), 'answer', public.platform_total_reports_waiting());
  end if;

  -- Step 5: a count that is switched off again is not given out from an older row either.
  if question_name = 'constant_writers' and not public.is_feature_enabled('constant_writers_count') then
    return jsonb_build_object('status', 'not_ready', 'question', question_name);
  end if;

  -- Step 6: the newest answer, with the moment it was counted. A night that failed gives the last one.
  select * into newest from public.platform_total_answers as answers
  where answers.question = question_name order by answers.counted_on desc limit 1;
  if newest.question is null then
    return jsonb_build_object('status', 'not_ready', 'question', question_name);
  end if;
  return jsonb_build_object('status', 'ok', 'question', newest.question,
    'counted_at', newest.counted_at, 'answer', newest.answer);
end;
$$;
comment on function public.platform_totals(text) is
  'One total from a fixed list, for a caller with the key in a request header; stored, except whether a report waits, which is counted when asked (S1-E1-17, S1-E10-44).';

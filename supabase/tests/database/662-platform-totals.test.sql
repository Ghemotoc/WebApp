-- S1-E1-17: a short list of totals, read with a key.
-- Run by `supabase test db`. Everything is rolled back.
-- What it proves (the conditions of the SECURITY and PRIVACY threads, 23 Dec 2026):
-- - no Vault key, a short Vault key, no header, an empty header, a wrong key and a switch that is
--   off all give the same refusal, and none of them writes a line;
-- - only a visitor who isn't signed in may run the function, and nobody but the server may run its
--   helpers or read its two tables;
-- - a name outside the list is refused, 200 calls a day are answered, and the 201st isn't;
-- - 1 to 4 reads "fewer than 5", in the stored row too, and 0 reads 0;
-- - constant writers wait for their own switch, count words above 0 in 3 of 4 weeks, and leave out
--   staff and test accounts;
-- - a second night run keeps the day's answer; the jobs' list never holds an error text;
-- - writing days older than 400 days go for a writer who stopped;
-- - whether a report waits is two yes or no values, counted when asked and stored nowhere (S1-E10-44).
begin;

create extension if not exists pgtap with schema extensions;

select plan(75);

-- Calls the function as a visitor who isn't signed in, with this key in the header (null: none).
create function pg_temp.ask(question text, given_key text) returns jsonb language plpgsql as $$
declare
  answer jsonb;
begin
  perform set_config('request.headers', case when given_key is null then '{}'
    else jsonb_build_object('x-platform-totals-key', given_key)::text end, true);
  set local role anon;
  answer := public.platform_totals(question);
  reset role;
  return answer;
end;
$$;
create function pg_temp.set_switch(flag text, turned_on boolean) returns void language sql as $$
  update public.feature_flags set is_enabled = turned_on where key = flag;
$$;
-- The test key, 64 characters like 32 random bytes in hex.
create function pg_temp.right_key() returns text language sql immutable as $$ select repeat('4f', 32); $$;
create function pg_temp.store_key(new_key text) returns void language plpgsql as $$
begin
  delete from vault.secrets where name = 'platform_totals_key';
  if new_key is not null then
    perform vault.create_secret(new_key, 'platform_totals_key');
  end if;
end;
$$;
create function pg_temp.refused() returns jsonb language sql immutable as $$ select '{"status": "refused"}'::jsonb; $$;

-- 1. Both switches are off after the change goes live, and the jobs then count nothing.
select is((select array_agg(is_enabled) from public.feature_flags
           where key in ('platform_totals', 'constant_writers_count')), array[false, false],
  'both switches are off at first');
select is((select count(*)::integer from public.feature_flags
           where key in ('platform_totals', 'constant_writers_count') and is_public), 0,
  'neither switch is public');
select is(public.count_platform_totals(), 0, 'with the switch off the night job counts nothing');
select is(public.count_platform_sizes(), 0, 'with the switch off the hourly job counts nothing');

-- 2. Every way of not having the key gives the same refusal.
select pg_temp.set_switch('platform_totals', true);
select pg_temp.store_key(null);
select is(pg_temp.ask('members', pg_temp.right_key()), pg_temp.refused(), 'no key in the Vault: refused');
select is(pg_temp.ask('members', null), pg_temp.refused(), 'no key in the Vault and none in the call: refused');
select pg_temp.store_key('short');
select is(pg_temp.ask('members', 'short'), pg_temp.refused(), 'a key that is too short to be safe opens nothing');
select pg_temp.store_key(pg_temp.right_key());
select is(pg_temp.ask('members', null), pg_temp.refused(), 'a call without the header is refused');
select is(pg_temp.ask('members', ''), pg_temp.refused(), 'a call with an empty header is refused');
select is(pg_temp.ask('members', repeat('5f', 32)), pg_temp.refused(), 'a call with a wrong key is refused');
select is(pg_temp.ask('no such thing', repeat('5f', 32)), pg_temp.refused(),
  'without the key a call doesn''t learn whether a name is on the list');
select set_config('request.headers', '', true);
select is(public.platform_totals('members'), pg_temp.refused(), 'a call with no headers at all is refused');
select pg_temp.set_switch('platform_totals', false);
select is(pg_temp.ask('members', pg_temp.right_key()), pg_temp.refused(), 'with the switch off the right key is refused too');
select is((select count(*)::integer from public.platform_total_calls), 0, 'no refused call wrote a line');
select pg_temp.set_switch('platform_totals', true);

-- 3. The right key: a name from the list only, and "not ready" before the first count.
select is(pg_temp.ask('regular_posters', pg_temp.right_key()) ->> 'status', 'unknown_question',
  'a name outside the list is refused');
select is(pg_temp.ask('select 1', pg_temp.right_key()) ->> 'status', 'unknown_question', 'SQL is refused');
select is(pg_temp.ask(null, pg_temp.right_key()) ->> 'status', 'unknown_question', 'no name is refused');
select is((select count(*)::integer from public.platform_total_calls), 0, 'a name outside the list is not written down');
select is(pg_temp.ask('members', pg_temp.right_key()), '{"status": "not_ready", "question": "members"}'::jsonb,
  'before the first count the answer is "not ready"');
select is((select array_agg(question) from public.platform_total_calls), array['members'],
  'allowed: platform_total_calls_no_client: only a call with the key writes a line, with the question');

-- 4. Small numbers.
select is(public.few_as_words(0), '0'::jsonb, '0 reads 0');
select is(public.few_as_words(1), '"fewer than 5"'::jsonb, '1 reads "fewer than 5"');
select is(public.few_as_words(4), '"fewer than 5"'::jsonb, '4 reads "fewer than 5"');
select is(public.few_as_words(5), '5'::jsonb, '5 reads 5');

-- 5. Members who count: two seed personas become real members, the others stay test accounts.
update auth.users set raw_app_meta_data = raw_app_meta_data - 'seed_persona'
where id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000002',
             '00000000-0000-4000-8000-000000000009');
delete from public.writing_days;
create temporary table last_full_day as select public.romania_today() - 1 as day;
insert into public.writing_days (user_id, day, words)
select member.id::uuid, last_full_day.day - member.days_ago, member.words
from last_full_day, (values
  -- Three weeks of the last four, with the first and the last day of the 28.
  ('00000000-0000-4000-8000-000000000001', 0, 120),
  ('00000000-0000-4000-8000-000000000001', 8, 40),
  ('00000000-0000-4000-8000-000000000001', 27, 1),
  -- Three weeks, but the words of one day were taken away again.
  ('00000000-0000-4000-8000-000000000002', 1, 50),
  ('00000000-0000-4000-8000-000000000002', 9, 50),
  ('00000000-0000-4000-8000-000000000002', 16, 0),
  -- An admin and a test account that wrote every week.
  ('00000000-0000-4000-8000-000000000009', 1, 50),
  ('00000000-0000-4000-8000-000000000009', 9, 50),
  ('00000000-0000-4000-8000-000000000009', 16, 50),
  ('00000000-0000-4000-8000-000000000007', 1, 50),
  ('00000000-0000-4000-8000-000000000007', 9, 50),
  ('00000000-0000-4000-8000-000000000007', 16, 50)) as member(id, days_ago, words);
select is(public.constant_writer_count((select day from last_full_day)), 1::bigint,
  'one member wrote in three of four weeks; words taken away, staff and test accounts don''t count');
update public.writing_days set words = 30
where user_id = '00000000-0000-4000-8000-000000000002' and words = 0;
select is(public.constant_writer_count((select day from last_full_day)), 2::bigint,
  'words above 0 in the third week make a constant writer');
update public.writing_days set day = day - 1
where user_id = '00000000-0000-4000-8000-000000000001' and words = 1;
select is(public.constant_writer_count((select day from last_full_day)), 1::bigint,
  'a day 29 days back is outside the four weeks');

-- 6. The night job, first without the switch for constant writers.
select is(public.count_platform_totals(), 2, 'the night job stores members and works');
select is((select count(*)::integer from public.platform_total_answers where question = 'constant_writers'), 0,
  'no count of writers is kept before its switch is on');
select is(pg_temp.ask('constant_writers', pg_temp.right_key()) ->> 'status', 'not_ready',
  'constant writers answer "not ready" before their switch is on');
select is(pg_temp.ask('members', pg_temp.right_key()) #>> '{answer,total}', 'fewer than 5',
  'allowed: platform_total_answers_no_client: a call with the key reads the answer; two members read "fewer than 5"');
select is((select answer ->> 'total' from public.platform_total_answers where question = 'members'), 'fewer than 5',
  'the stored row holds the words too, never the exact number');
select set_eq(
  $$ select jsonb_object_keys(pg_temp.ask('works', pg_temp.right_key()) -> 'answer') $$,
  array['by_members', 'new_7_days', 'new_30_days', 'classics'], 'works answers with four totals only');
select pg_temp.set_switch('constant_writers_count', true);
select is(public.count_platform_totals(), 1, 'a second run stores only what the day doesn''t have yet');
select is(pg_temp.ask('constant_writers', pg_temp.right_key()) -> 'answer', '{"total": "fewer than 5"}'::jsonb,
  'constant writers answer with one total and nothing else');
select pg_temp.set_switch('constant_writers_count', false);
select is(pg_temp.ask('constant_writers', pg_temp.right_key()) ->> 'status', 'not_ready',
  'a count that is switched off again is not given out from an older row');
update public.platform_total_answers set answer = '{"total": 99}' where question = 'members';
select public.count_platform_totals();
select is(pg_temp.ask('members', pg_temp.right_key()) #>> '{answer,total}', '99',
  'the answer stays the same all day, also when the job runs again');

-- 7. Sizes and jobs. A failed run whose error text holds a value from a row.
insert into cron.job_run_details (jobid, runid, status, return_message, start_time, username)
select jobid, -1, 'failed', 'ERROR: canceling statement due to statement timeout secret-value', now() - interval '1 day', current_user
from cron.job where jobname = 'count-daily-metrics';
select is(public.count_platform_sizes(), 2, 'the hourly job stores sizes and jobs');
select is(jsonb_array_length(pg_temp.ask('database_size', pg_temp.right_key()) #> '{answer,largest_tables}'), 10,
  'database size names the ten largest tables');
select ok((pg_temp.ask('database_size', pg_temp.right_key()) #>> '{answer,total_bytes}')::bigint > 0,
  'database size gives the total');
select ok(pg_temp.ask('night_jobs', pg_temp.right_key()) -> 'answer' @>
  '[{"job": "count-daily-metrics", "failures_7_days": 1, "ran_out_of_time": true}]'::jsonb,
  'a job that failed says how often and that it ran out of time');
select unalike(pg_temp.ask('night_jobs', pg_temp.right_key())::text, '%secret-value%', 'the error text never leaves the database');

-- 8. Two hundred calls a day.
delete from public.platform_total_calls;
insert into public.platform_total_calls (question) select 'works' from generate_series(1, 199);
select is(pg_temp.ask('works', pg_temp.right_key()) ->> 'status', 'ok', 'call 200 of the day is answered');
select is(pg_temp.ask('works', pg_temp.right_key()), '{"status": "limit_reached"}'::jsonb, 'call 201 is not');
update public.platform_total_calls set called_at = now() - interval '25 hours';
select is(pg_temp.ask('works', pg_temp.right_key()) ->> 'status', 'ok', 'the next day starts again');

-- 9. Old rows go, with the switch off too.
select pg_temp.set_switch('platform_totals', false);
insert into public.platform_total_answers (question, counted_on, answer)
values ('members', public.romania_today() - 91, '{}');
update public.platform_total_calls set called_at = now() - interval '91 days';
select public.count_platform_totals();
select is((select count(*)::integer from public.platform_total_calls)
  + (select count(*)::integer from public.platform_total_answers where counted_on < public.romania_today() - 90), 0,
  'answers and lines older than 90 days are deleted');
insert into public.writing_days (user_id, day, words) values
  ('00000000-0000-4000-8000-000000000003', public.romania_today() - 401, 10),
  ('00000000-0000-4000-8000-000000000003', public.romania_today() - 400, 10);
select is(public.purge_old_writing_days(), 1, 'a writer who stopped loses only the days older than 400');

-- 10. One door, and nothing else.
select is((select array_agg(roles.name order by roles.name) from (values ('anon'), ('authenticated')) as roles(name)
           where has_function_privilege(roles.name, 'public.platform_totals(text)', 'execute')), array['anon'],
  'only a visitor who isn''t signed in may ask');
select is_empty($$
  select roles.name, functions.name from (values ('anon'), ('authenticated')) as roles(name),
    (values ('few_as_words(bigint)'), ('platform_total_members(date)'), ('platform_total_works(date)'),
      ('constant_writer_count(date)'), ('platform_total_database_size()'), ('platform_total_night_jobs()'),
      ('count_platform_totals()'), ('count_platform_sizes()'), ('purge_old_writing_days()'),
      ('platform_totals_key_matches()'), ('platform_total_reports_waiting()')) as functions(name)
  where has_function_privilege(roles.name, 'public.' || functions.name, 'execute') $$,
  'nobody but the server runs the helper functions');
select is_empty($$
  select roles.name, tables.name, rights.name from (values ('anon'), ('authenticated')) as roles(name),
    (values ('platform_total_answers')) as tables(name),
    (values ('select'), ('insert'), ('update'), ('delete')) as rights(name)
  where has_table_privilege(roles.name, 'public.' || tables.name, rights.name) $$,
  'denied: platform_total_answers_no_client: no client reads or writes the table');
select is_empty($$
  select roles.name, tables.name, rights.name from (values ('anon'), ('authenticated')) as roles(name),
    (values ('platform_total_calls')) as tables(name),
    (values ('select'), ('insert'), ('update'), ('delete')) as rights(name)
  where has_table_privilege(roles.name, 'public.' || tables.name, rights.name) $$,
  'denied: platform_total_calls_no_client: no client reads or writes the table');
select is((select count(*)::integer from cron.job where jobname in
  ('count-platform-totals', 'count-platform-sizes', 'purge-old-writing-days')), 3, 'the three jobs are planned');

-- 11. Whether a report waits (S1-E10-44): the answer as two words, and one open case or message at a time.
select pg_temp.set_switch('platform_totals', true);
delete from public.platform_total_calls;
create function pg_temp.waiting() returns text language sql as $$
  select concat_ws(', ',
    case when (counted.answer ->> 'urgent_report_waiting')::boolean then 'urgent' end,
    case when (counted.answer ->> 'report_late')::boolean then 'late' end)
  from (select pg_temp.ask('reports_waiting', pg_temp.right_key()) -> 'answer' as answer) as counted;
$$;
-- Leaves exactly one open case of this tier, with this long until its deadline, and no message.
create function pg_temp.one_case(wanted_tier public.case_tier, time_left interval) returns void language plpgsql as $$
begin
  delete from public.public_notices;
  update public.cases set status = 'decided', decision = 'no_action', decided_at = now(),
    decided_by_user_id = '00000000-0000-4000-8000-000000000009';
  update public.cases set status = 'open', decision = null, decided_at = null, decided_by_user_id = null,
    item_type = 'profile', source = 'report', is_safeguarding = false, tier = wanted_tier, deadline_at = now() + time_left
  where cases.id = (select id from public.cases order by reference limit 1);
end;
$$;
-- Leaves one message from the public form without a case, and one open case that isn't urgent or late.
create function pg_temp.one_notice(wanted_reason text, waited interval) returns void language plpgsql as $$
begin
  perform pg_temp.one_case('seven_days', interval '1 day');
  insert into public.public_notices (kind, reason, content_url, explanation, notifier_name, notifier_email,
    authority_name, good_faith_confirmed, reference, received_at)
  values (case when wanted_reason is null then 'removal_order' else 'notice' end,
    wanted_reason::public.report_reason, '/s/sample', 'A sample.', 'Sam Sample', 'sam@example.test',
    case when wanted_reason is null then 'A sample office' end, true, 'N-662', now() - waited);
end;
$$;
select pg_temp.one_case('two_days', interval '1 hour');
select is(pg_temp.ask('reports_waiting', pg_temp.right_key()),
  jsonb_build_object('status', 'ok', 'question', 'reports_waiting', 'counted_at', now(),
    'answer', '{"urgent_report_waiting": false, "report_late": false}'::jsonb),
  'the answer is two yes or no values with the moment of the question, and nothing else');
select pg_temp.one_case('one_hour', interval '1 hour');
select is(pg_temp.waiting(), 'urgent', 'an open case with an hour to decide is urgent');
select pg_temp.one_case('same_day', interval '20 hours');
select is(pg_temp.waiting(), 'urgent', 'an open case with a day to decide is urgent');
update public.cases set is_safeguarding = true where status = 'open';
select is(pg_temp.waiting(), 'urgent', 'the answer is the same for every kind of case');
select pg_temp.one_case('same_day', interval '-1 hour');
select is(pg_temp.waiting(), 'urgent', 'an urgent case past its deadline stays urgent and isn''t called late too');
update public.cases set status = 'decided', decision = 'no_action', decided_at = now(),
  decided_by_user_id = '00000000-0000-4000-8000-000000000009' where status = 'open';
select is(pg_temp.waiting(), '', 'a decided case doesn''t wait');
select pg_temp.one_case('two_days', interval '-1 minute');
select is(pg_temp.waiting(), 'late', 'any other open case past its deadline is late');
select pg_temp.one_case('seven_days', interval '-1 minute');
select is(pg_temp.waiting(), 'late', 'also one that had seven days');
select pg_temp.one_case('same_day', interval '20 hours');
update public.cases set item_type = 'picture', source = 'picture_check' where status = 'open';
select is(pg_temp.waiting(), 'urgent', 'an open case about a picture is urgent as well');
select pg_temp.one_notice(null, interval '1 minute');
select is(pg_temp.waiting(), 'urgent', 'a removal order without a case is urgent');
select pg_temp.one_notice('child_sexual_content', interval '1 minute');
select is(pg_temp.waiting(), 'urgent', 'so is a message with the first urgent reason');
select pg_temp.one_notice('threat_to_minor', interval '1 minute');
select is(pg_temp.waiting(), 'urgent', 'the second');
select pg_temp.one_notice('self_harm', interval '1 minute');
select is(pg_temp.waiting(), 'urgent', 'the third');
select pg_temp.one_notice('terrorism', interval '8 days');
select is(pg_temp.waiting(), 'urgent', 'and the fourth, also after a week');
update public.public_notices set closed_at = now();
select is(pg_temp.waiting(), '', 'a closed message doesn''t wait');
select pg_temp.one_notice('spam', interval '6 days 23 hours');
select is(pg_temp.waiting(), '', 'any other message has 7 days');
select pg_temp.one_notice('spam', interval '7 days 1 minute');
select is(pg_temp.waiting(), 'late', 'after 7 days without a case it is late');
update public.public_notices set case_id = (select id from public.cases where status = 'open');
select is(pg_temp.waiting(), '', 'a message with a case waits with its case');
select is((select count(*)::integer from public.platform_total_answers where question = 'reports_waiting'), 0,
  'the answer is stored nowhere');
select is((select array_agg(distinct question) from public.platform_total_calls), array['reports_waiting'],
  'a call leaves only its time and its question');
select is(pg_temp.ask('reports_waiting', repeat('5f', 32)), pg_temp.refused(), 'without the key the question is refused');
select pg_temp.set_switch('platform_totals', false);
select is(pg_temp.ask('reports_waiting', pg_temp.right_key()), pg_temp.refused(), 'with the switch off it is refused too');
select pg_temp.set_switch('platform_totals', true);
-- The count is replaced by one that fails, only inside this test.
create or replace function public.platform_total_reports_waiting() returns jsonb
language plpgsql stable security definer set search_path = '' as $$ begin raise exception 'The sample count fails.'; end; $$;
select throws_ok($$ select pg_temp.ask('reports_waiting', pg_temp.right_key()) $$, 'The sample count fails.',
  'a count that fails is an error, never a no');

select * from finish();
rollback;

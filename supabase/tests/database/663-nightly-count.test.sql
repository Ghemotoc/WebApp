-- S1-E15-11: the nightly count finishes every night.
-- Run by `supabase test db`. Everything is rolled back.
begin;
select plan(7);

-- A missed day between two counted ones is counted, and counted only once.
delete from public.daily_metrics;
select is(public.count_missing_daily_metrics(), 0, 'a database never counted has nothing to fill');
select public.compute_daily_metrics((now() at time zone 'Europe/Bucharest')::date - 3);
select is(public.count_missing_daily_metrics(), 2, 'the two days with no numbers are counted');
select is(
  (select count(distinct metric_date)::integer from public.daily_metrics where metric = 'chapter_reads'),
  3, 'every day since the first count now has numbers');
select is(public.count_missing_daily_metrics(), 0, 'a second run finds nothing missing');

select ok(not has_function_privilege('authenticated', 'public.count_missing_daily_metrics()', 'execute'),
  'a member cannot start a recount');
select ok(not has_function_privilege('anon', 'public.count_missing_daily_metrics()', 'execute'),
  'a visitor cannot start a recount');

select matches((select command from cron.job where jobname = 'count-daily-metrics'),
  'statement_timeout = ''15min''.*run_daily_metrics', 'the night job has its own longer time limit');

select * from finish();
rollback;

-- S1-E1-17: a short list of totals, read with a key.
--
-- What it is for: the team asks a question from a fixed list and gets a total back: how many members
-- and works there are, how many writers write often, how big the database is and which jobs failed.
-- Nobody has to run SQL by hand for that. An answer never holds a name, an ID, an address or a text.
--
-- How it works:
--   pg_cron count-platform-totals (04:37 UTC)  -> count_platform_totals()  members, works, constant_writers
--   pg_cron count-platform-sizes (every hour)  -> count_platform_sizes()   database_size, night_jobs
--        both store one row per question and day in platform_total_answers
--   a call with the key -> platform_totals(question_name) reads the newest stored row, nothing else
--
-- A call never counts anything itself, so it is quick, two calls at the same moment get the same
-- answer, and the short time limit of the visitor role can't be reached.
--
-- Rules it follows (SECURITY and PRIVACY threads, 23 Dec 2026):
--   - the key comes in a request header of its own and is checked before anything else;
--   - every refusal without the right key looks the same, writes nothing and doesn't count as a call;
--   - 1 to 4 people, or works of people, read "fewer than 5", also in the stored answer;
--   - 200 calls a day; one line per call with the time and the question, never an address;
--   - switched off by `platform_totals`; the count of writers has a switch of its own,
--     `constant_writers_count`, which goes on once the Privacy notice names it.
-- By hand after the merge: docs/runbooks/platform-totals.md. Tests: 662-platform-totals.test.sql.

/* ---------- 1. The two switches, both off ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description) values
  ('platform_totals', false, false,
   'While on, the team can read a short list of totals with a key, and the jobs that count them run. Needs the Vault key platform_totals_key (docs/runbooks/platform-totals.md, S1-E1-17).'),
  ('constant_writers_count', false, false,
   'While on, a nightly job counts the writers who wrote in at least 3 of the last 4 weeks and keeps only the total. Turn it on only once Privacy notice 1.3 is live (S1-E1-17).')
on conflict (key) do nothing;

/* ---------- 2. The stored answers and the call log ---------- */

create table public.platform_total_answers (
  question text not null,
  -- The Romanian day the answer belongs to, like the other daily totals.
  counted_on date not null,
  -- Numbers, dates, yes or no, and names of our own tables and jobs.
  answer jsonb not null,
  counted_at timestamptz not null default now(),
  -- One answer per question and day, also when two jobs run together.
  constraint platform_total_answers_pkey primary key (question, counted_on),
  constraint platform_total_answers_question_known check (
    question in ('members', 'works', 'constant_writers', 'database_size', 'night_jobs'))
);

comment on table public.platform_total_answers is
  'kind: platform. One stored total per question and day, never about a person; kept 90 days (S1-E1-17).';

create table public.platform_total_calls (
  id uuid not null default gen_random_uuid(),
  question text not null,
  called_at timestamptz not null default now(),
  constraint platform_total_calls_pkey primary key (id),
  constraint platform_total_calls_question_known check (
    question in ('members', 'works', 'constant_writers', 'database_size', 'night_jobs'))
);

comment on table public.platform_total_calls is
  'kind: platform. When a total was asked for and which one, never by whom or from where; kept 90 days (S1-E1-17).';

-- The limit of 200 calls a day counts today's lines.
create index platform_total_calls_by_time on public.platform_total_calls (called_at);

alter table public.platform_total_answers enable row level security;
alter table public.platform_total_calls enable row level security;

-- Who: nobody. Why: the answers leave only through platform_totals(), behind its key. The
-- policy names the server's role and not a member's, because no visitor or member gets any right on
-- the table, not even one that returns nothing.
create policy platform_total_answers_no_client on public.platform_total_answers
  for select to service_role using (false);
-- Who: nobody. Why: the call log is only for the daily limit and for a look by hand.
create policy platform_total_calls_no_client on public.platform_total_calls
  for select to service_role using (false);

comment on policy platform_total_answers_no_client on public.platform_total_answers is
  'Allows nobody: an answer leaves only through platform_totals(), behind its key (S1-E1-17).';
comment on policy platform_total_calls_no_client on public.platform_total_calls is
  'Allows nobody: the call log is for the daily limit only (S1-E1-17).';

revoke all on table public.platform_total_answers from public, anon, authenticated;
revoke all on table public.platform_total_calls from public, anon, authenticated;

/* ---------- 3. What each question answers ---------- */

/**
 * few_as_words: a count that could point at a person, made safe to pass on.
 * Input: the count. Returns: 0 as 0, 1 to 4 as the words "fewer than 5", else the number.
 * Where it fits: every count of people or of their works goes through it before it is stored.
 */
create or replace function public.few_as_words(total bigint)
returns jsonb
language sql immutable security definer set search_path = ''
as $$
  select case when total between 1 and 4 then to_jsonb('fewer than 5'::text)
              else to_jsonb(coalesce(total, 0)) end;
$$;

comment on function public.few_as_words(bigint) is
  'Internal: a count as a number, or "fewer than 5" for 1 to 4 (S1-E1-17).';

/**
 * platform_total_members: members in total and new in the last 7 and 30 days.
 * Input: today's Romanian date. Uses counted_members(), the one rule for who counts as a member.
 */
create or replace function public.platform_total_members(today date)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'total', public.few_as_words(count(*)),
    'new_7_days', public.few_as_words(count(*) filter (where members.joined_on > today - 7)),
    'new_30_days', public.few_as_words(count(*) filter (where members.joined_on > today - 30)))
  from public.counted_members() as members;
$$;

comment on function public.platform_total_members(date) is
  'Internal: the answer to "members", totals only (S1-E1-17).';

/**
 * platform_total_works: works by members, new ones in 7 and 30 days, and classics.
 * Input: today's Romanian date. Uses the same rules as the growth graphs on the staff pages.
 * Classics are no person's activity, so their number is given as it is.
 */
create or replace function public.platform_total_works(today date)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'by_members', public.few_as_words(count(*)),
    'new_7_days', public.few_as_words(count(*) filter (where works.published_on > today - 7)),
    'new_30_days', public.few_as_words(count(*) filter (where works.published_on > today - 30)),
    'classics', (select coalesce(sum(days.total), 0) from public.growth_days() as days
                 where days.measure = 'classics'))
  from public.counted_member_works() as works;
$$;

comment on function public.platform_total_works(date) is
  'Internal: the answer to "works", totals only (S1-E1-17).';

/**
 * constant_writer_count: how many members wrote in at least 3 of the last 4 weeks, published or not
 * (Robert, 23 Dec 2026). A week is a block of seven days that ends on last_day.
 * Input: the last day to look at. Returns: one exact number, for server code only; whoever shows
 * it passes it through few_as_words() first.
 * Privacy (PRIVACY thread, 23 Dec 2026): the words are only compared with 0, the result is one
 * total, never split and never written on an account. It is the one place that counts constant
 * writers, so a staff page that shows them later reads it too.
 */
create or replace function public.constant_writer_count(last_day date)
returns bigint
language sql stable security definer set search_path = ''
as $$
  with writers as (
    select writing_days.user_id
    from public.writing_days
    where writing_days.words > 0
      and writing_days.day between last_day - 27 and last_day
    group by writing_days.user_id
    having count(distinct (last_day - writing_days.day) / 7) >= 3
  )
  select count(*) from writers
  join public.counted_members() as members on members.member_id = writers.user_id;
$$;

comment on function public.constant_writer_count(date) is
  'Internal: how many members wrote in at least 3 of the last 4 weeks; one total (S1-E1-17).';

/**
 * platform_total_database_size: the size of the database, its ten largest tables of ours and how
 * long the longest work running now has been going, in whole minutes. No text of that work.
 */
create or replace function public.platform_total_database_size()
returns jsonb
language sql stable security definer set search_path = ''
as $$
  with table_sizes as (
    select tables.relname as table_name, pg_catalog.pg_total_relation_size(tables.oid) as bytes
    from pg_catalog.pg_class as tables
    join pg_catalog.pg_namespace as schemas on schemas.oid = tables.relnamespace
    where schemas.nspname = 'public' and tables.relkind = 'r'
  ),
  largest as (
    select table_name, bytes from table_sizes order by bytes desc, table_name limit 10
  )
  select jsonb_build_object(
    'total_bytes', pg_catalog.pg_database_size(pg_catalog.current_database()),
    -- What isn't in our own tables: files' records, sign-ins, the job history.
    'other_bytes', pg_catalog.pg_database_size(pg_catalog.current_database())
      - (select sum(bytes) from table_sizes),
    'largest_tables', (select jsonb_agg(jsonb_build_object('table', table_name, 'bytes', bytes)
                                        order by bytes desc, table_name) from largest),
    'longest_running_minutes', (
      select coalesce(floor(max(extract(epoch from now() - work.query_start)) / 60), 0)::integer
      from pg_catalog.pg_stat_activity as work
      where work.state = 'active' and work.backend_type = 'client backend'
        and work.pid <> pg_catalog.pg_backend_pid()));
$$;

comment on function public.platform_total_database_size() is
  'Internal: the answer to "database_size": bytes, table names and minutes (S1-E1-17).';

/**
 * platform_total_night_jobs: for each scheduled job, how often it failed in 7 days, when last, and
 * whether it ran out of time. Never the error text: that can hold a value from a row.
 */
create or replace function public.platform_total_night_jobs()
returns jsonb
language sql stable security definer set search_path = ''
as $$
  with failures as (
    select runs.jobid, count(*) as failed_runs, max(runs.start_time) as last_failure,
      bool_or(coalesce(runs.return_message, '') ilike '%statement timeout%') as ran_out_of_time
    from cron.job_run_details as runs
    where runs.status = 'failed' and runs.start_time > now() - interval '7 days'
    group by runs.jobid
  )
  select coalesce(jsonb_agg(jsonb_build_object(
    'job', jobs.jobname,
    'failures_7_days', coalesce(failures.failed_runs, 0),
    'last_failure', failures.last_failure,
    'ran_out_of_time', coalesce(failures.ran_out_of_time, false)) order by jobs.jobname), '[]'::jsonb)
  from cron.job as jobs
  left join failures on failures.jobid = jobs.jobid;
$$;

comment on function public.platform_total_night_jobs() is
  'Internal: the answer to "night_jobs": names, counts and dates, never an error text (S1-E1-17).';

/* ---------- 4. The jobs that store the answers ---------- */

/**
 * count_platform_totals: the nightly job. Deletes old answers and old lines of the call log, then
 * stores today's members, works and, with its own switch on, constant writers.
 * Returns: how many answers it stored; 0 with the switch off. A second run on the same day keeps
 * the first answer, so everyone who asks that day gets the same number.
 */
create or replace function public.count_platform_totals()
returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  today date := public.romania_today();
  step_count integer;
  stored integer := 0;
begin
  -- Step 1: 90 days are enough to look back; this runs with the switch off too (docs/retention.md).
  delete from public.platform_total_answers where counted_on < today - 90;
  delete from public.platform_total_calls where called_at < now() - interval '90 days';

  -- Step 2: nothing is counted for a list that is switched off.
  if not public.is_feature_enabled('platform_totals') then
    return 0;
  end if;

  -- Step 3: members and works.
  insert into public.platform_total_answers (question, counted_on, answer) values
    ('members', today, public.platform_total_members(today)),
    ('works', today, public.platform_total_works(today))
  on conflict (question, counted_on) do nothing;
  get diagnostics step_count = row_count;
  stored := stored + step_count;

  -- Step 4: constant writers up to yesterday, the last full day. Nothing is counted or kept before
  -- the Privacy notice says so (GDPR art. 13(3); PRIVACY thread, 23 Dec 2026).
  if public.is_feature_enabled('constant_writers_count') then
    insert into public.platform_total_answers (question, counted_on, answer) values
      ('constant_writers', today, jsonb_build_object(
        'total', public.few_as_words(public.constant_writer_count(today - 1))))
    on conflict (question, counted_on) do nothing;
    get diagnostics step_count = row_count;
    stored := stored + step_count;
  end if;
  return stored;
end;
$$;

comment on function public.count_platform_totals() is
  'Nightly: stores the totals of members, works and constant writers, and deletes old ones (S1-E1-17).';

/**
 * count_platform_sizes: the hourly job. Stores the size of the database and the state of the jobs;
 * each hour replaces the day's row, because these two count no person (SECURITY thread, 23 Dec 2026).
 * Returns: how many answers it stored; 0 with the switch off.
 */
create or replace function public.count_platform_sizes()
returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  today date := public.romania_today();
begin
  if not public.is_feature_enabled('platform_totals') then
    return 0;
  end if;
  insert into public.platform_total_answers (question, counted_on, answer) values
    ('database_size', today, public.platform_total_database_size()),
    ('night_jobs', today, public.platform_total_night_jobs())
  on conflict (question, counted_on)
  do update set answer = excluded.answer, counted_at = excluded.counted_at;
  return 2;
end;
$$;

comment on function public.count_platform_sizes() is
  'Hourly: stores the size of the database and the state of the scheduled jobs (S1-E1-17).';

/**
 * purge_old_writing_days: deletes every writer's days older than 400. count_writing_day() does the
 * same for a writer who writes again; this one also reaches a writer who stopped, as the Privacy
 * notice promises (PRIVACY thread, 23 Dec 2026). Returns: how many rows it deleted.
 */
create or replace function public.purge_old_writing_days()
returns integer
language plpgsql security definer set search_path = ''
as $$
declare
  removed integer;
begin
  delete from public.writing_days where writing_days.day < public.romania_today() - 400;
  get diagnostics removed = row_count;
  return removed;
end;
$$;

comment on function public.purge_old_writing_days() is
  'Job: deletes writing days older than 400 days, for every writer (S1-E1-17).';

/* ---------- 5. The one door ---------- */

/**
 * platform_totals_key_matches: whether the request carries the right key, in the header
 * x-platform-totals-key. Compares the sha256 of both values, never the values.
 * Returns: true or false, never null. False when the Vault has no key or one that is too short to
 * be 32 random bytes (64 characters as hex, 43 as base64), and when the header is missing or empty.
 */
create or replace function public.platform_totals_key_matches()
returns boolean
language plpgsql stable security definer set search_path = ''
as $$
declare
  expected_key text;
  given_key text := nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-platform-totals-key';
begin
  select secrets.decrypted_secret into expected_key
  from vault.decrypted_secrets as secrets where secrets.name = 'platform_totals_key';
  -- A comparison with null gives null, so both sides are checked before they are compared.
  if expected_key is null or length(expected_key) < 43 or given_key is null or given_key = '' then
    return false;
  end if;
  return sha256(convert_to(given_key, 'UTF8')) = sha256(convert_to(expected_key, 'UTF8'));
end;
$$;

comment on function public.platform_totals_key_matches() is
  'Internal: checks the key in the request header against the Vault key platform_totals_key (S1-E1-17).';

/**
 * platform_totals: the newest stored answer to one question of the list.
 * Input: question_name, one of members, works, constant_writers, database_size, night_jobs.
 * Returns {"status": ...}:
 *   refused           no key, a wrong key, or the switch is off: always the same words, nothing stored
 *   unknown_question  the key is right and the name is not on the list; nothing stored
 *   limit_reached     200 calls were already answered today (Romanian time)
 *   not_ready         nothing is counted yet, or the count's own switch is off
 *   ok                with question, counted_at and answer
 * It raises nothing for these: an error would undo the line in the call log.
 * Where it fits: called at the database's public address by a visitor who isn't signed in, with the
 * key in a header. It has no rights to give: it reads two tables of its own.
 */
create or replace function public.platform_totals(question_name text)
returns jsonb
language plpgsql volatile security definer set search_path = ''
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
    'members', 'works', 'constant_writers', 'database_size', 'night_jobs') then
    return jsonb_build_object('status', 'unknown_question');
  end if;

  -- Step 3: the daily limit. One call at a time, so two together can't both be number 200.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('platform_totals'));
  if (select count(*) from public.platform_total_calls where called_at >= day_start) >= daily_limit then
    return jsonb_build_object('status', 'limit_reached');
  end if;
  insert into public.platform_total_calls (question) values (question_name);

  -- Step 4: a count that is switched off again is not given out from an older row either.
  if question_name = 'constant_writers' and not public.is_feature_enabled('constant_writers_count') then
    return jsonb_build_object('status', 'not_ready', 'question', question_name);
  end if;

  -- Step 5: the newest answer, with the moment it was counted. A night that failed gives the last one.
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
  'One stored total from a fixed list, for a caller with the key in a request header (S1-E1-17).';

/* ---------- 6. Who may run what ---------- */

-- Everything is closed first, then the one door is opened for a visitor who isn't signed in. A
-- member's session gets nothing here.
revoke all on function public.few_as_words(bigint) from public, anon, authenticated;
revoke all on function public.platform_total_members(date) from public, anon, authenticated;
revoke all on function public.platform_total_works(date) from public, anon, authenticated;
revoke all on function public.constant_writer_count(date) from public, anon, authenticated;
revoke all on function public.platform_total_database_size() from public, anon, authenticated;
revoke all on function public.platform_total_night_jobs() from public, anon, authenticated;
revoke all on function public.count_platform_totals() from public, anon, authenticated;
revoke all on function public.count_platform_sizes() from public, anon, authenticated;
revoke all on function public.purge_old_writing_days() from public, anon, authenticated;
revoke all on function public.platform_totals_key_matches() from public, anon, authenticated;
revoke all on function public.platform_totals(text) from public, anon, authenticated;
grant execute on function public.platform_totals(text) to anon;

/* ---------- 7. The schedule ---------- */

-- After count-daily-metrics (04:07 UTC). Each job has its own time limit, set as its own statement:
-- a limit set inside a function doesn't apply to the statement already running.
select cron.schedule('count-platform-totals', '37 4 * * *',
  $job$set statement_timeout = '10min'; select public.count_platform_totals();$job$);
select cron.schedule('count-platform-sizes', '43 * * * *',
  $job$set statement_timeout = '2min'; select public.count_platform_sizes();$job$);
select cron.schedule('purge-old-writing-days', '21 4 * * *', 'select public.purge_old_writing_days();');

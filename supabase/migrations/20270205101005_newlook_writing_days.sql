-- Writing days and milestones on the Writers' hub, Home and in Settings (boards A01, A03, J34).
--
-- Board A03 of the website new look draws "Writing days" in the side column: "3 of 4 writing
-- days this week", the week as seven boxes (a tick on a day with words, a ring on today), "A
-- missed day costs nothing." and the writing month under it ("closes in 10 days", the meter,
-- "6,240 of 15,000 words · 42% of the goal"); then "Milestones this month" as text marks with
-- their dates ("First 5,000 words · 9 Nov", the next one says "next") and "Text marks only, no
-- badges to collect." Board A01 draws the same week in Home's "This week" card. The handover's
-- Features tab (6 and 7): the week is against the member's own target, set in Settings; from 18
-- an optional streak with two rest days a week that never resets to zero, and no streak under 18;
-- milestones are text marks with the month, never badges. Board A10 lets a writer pick the
-- month's goal: 5,000, 15,000 or 50,000 words, changed any time.
--
-- Robert (5 Dec 2026, 17:03 UTC): every feature the boards show is built, and staff can arrange
-- it, so two flags switch the week and the milestones, from Staff › Hub.
--
-- What it adds:
--   writing_habits                     the member's own target, month goal and streak choice
--   feature flags writing_days and writing_milestones (on by default)
--   writing_run_length(days, last)     internal: a run of writing days, two rest days a week
--   writing_run_of(writer, today)      internal: the running streak, or the last run, never 0
--   writing_milestones_of(writer, ...) internal: this month's milestones and the day each came
--   my_writing_days()                  members: the week, the month, the streak and milestones
--   save_writing_habit(...)            members: keep the target, the goal and the streak choice
--   admin_set_writing_feature_shown()  staff: switch the week or the milestones, logged
--   data_export_tables() and account_deletion_rules() redefined with writing_habits
-- Who calls it: src/features/hub/api/writingDays.ts. Tests: 476-writing-days.test.sql.

-- Step 1: the member's choices. One row per member, made on the first save.
create table public.writing_habits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references public.profiles (id) on delete cascade,
  days_per_week smallint,
  month_goal integer not null default 15000,
  shows_streak boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- Handover Features tab, 6: a target of 1 to 7 writing days a week, or none.
  constraint writing_habits_days_per_week_range check (days_per_week is null or days_per_week between 1 and 7),
  -- Board A10: "Pick 5,000, 15,000 or 50,000 words."
  constraint writing_habits_month_goal_known check (month_goal in (5000, 15000, 50000))
);

comment on table public.writing_habits is
  'kind: user_action
A writer''s private writing days choices: the weekly target of writing days, the writing month''s goal and whether a streak shows (from 18 only). Personal data: the person''s own targets; nobody else reads them (NEWLOOK-3c, boards A01, A03, J34).';

comment on column public.writing_habits.days_per_week is 'The weekly target of writing days, 1 to 7, or null for none.';
comment on column public.writing_habits.month_goal is 'The writing month''s goal in words: 5,000, 15,000 or 50,000 (board A10).';
comment on column public.writing_habits.shows_streak is 'Whether the member asked to see a streak; only members 18 and over may (handover Features tab, 6).';

-- The owner never changes (architecture 1.6: the user ID is permanent).
create trigger writing_habits_refuse_user_id_change before update on public.writing_habits
  for each row execute function public.refuse_user_id_change('user_id');

create trigger writing_habits_set_updated_at before update on public.writing_habits
  for each row execute function public.set_updated_at();

alter table public.writing_habits enable row level security;

-- writing_habits_select_own: the member reads their own choices; nobody else, staff included.
create policy writing_habits_select_own on public.writing_habits
  for select to authenticated
  using (user_id = (select auth.uid()));

comment on policy writing_habits_select_own on public.writing_habits is
  'The member reads their own writing days choices; nobody else (NEWLOOK-3c). Changes go through save_writing_habit().';

grant select on public.writing_habits to authenticated;

-- Step 2: the staff switches, on from the start like the rest of the hub.
insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('writing_days', true, true,
   'While on, the Writers'' hub and Home show the week of writing days against the member''s own target, and Settings offers the target (boards A01, A03, J34; NEWLOOK-3c). Staff switch it in Staff › Hub.'),
  ('writing_milestones', true, true,
   'While on, the Writers'' hub shows Milestones this month as text marks with their dates (board A03; NEWLOOK-3c). Staff switch it in Staff › Hub.')
on conflict (key) do nothing;

-- Step 3: the run of writing days.
-- writing_run_length: how many writing days run back from a day, where up to two days without
-- words in each Monday-to-Sunday week don't break the run (handover Features tab, 6: "two rest
-- days a week"). Rest days aren't counted, only days with words.
-- Inputs: the days with words, and the day the walk starts on. Returns: the count (0 or more).
-- Errors: none. Where it fits: writing_run_of() calls it.
create or replace function public.writing_run_length(written date[], last_day date)
returns integer
language plpgsql
immutable
set search_path = ''
as $$
declare
  day_in_question date := last_day;
  run integer := 0;
  week_monday date;
  counted_week date;
  rests_this_week integer := 0;
begin
  loop
    -- A run can't reach further back than the 400 days writing_days keeps.
    exit when day_in_question < last_day - 400;
    -- Each Monday-to-Sunday week has its own two rest days.
    week_monday := day_in_question - (extract(isodow from day_in_question)::integer - 1);
    if counted_week is distinct from week_monday then
      counted_week := week_monday;
      rests_this_week := 0;
    end if;
    if day_in_question = any (written) then
      run := run + 1;
    elsif rests_this_week < 2 then
      -- A rest day: the run carries on past it, but it isn't counted.
      rests_this_week := rests_this_week + 1;
    else
      exit;
    end if;
    day_in_question := day_in_question - 1;
  end loop;
  return run;
end;
$$;

comment on function public.writing_run_length(date[], date) is
  'Internal: the writing days in a run back from a day, two rest days a week allowed (NEWLOOK-3c; handover Features tab, 6).';

revoke all on function public.writing_run_length(date[], date) from public;

-- writing_run_of: the streak a member 18 or over may choose to see. It is the run still going
-- (today is still open, so the walk starts yesterday until today has words), and when that run
-- has ended it is the last run, so the number never drops back to zero (handover Features tab:
-- "no streak that resets to zero").
-- Inputs: the writer and today (Romania time). Returns: jsonb { days, is_running }.
-- Errors: none. Where it fits: my_writing_days().
create or replace function public.writing_run_of(writer_id uuid, today date)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  written date[];
  running integer;
  last_written date;
begin
  -- Step 1: the days with words that a run could reach.
  select coalesce(array_agg(writing_days.day), '{}'), max(writing_days.day) into written, last_written
  from public.writing_days
  where writing_days.user_id = writer_id and writing_days.words > 0
    and writing_days.day between today - 800 and today;
  -- Step 2: the run still going, from today when it has words, else from yesterday.
  running := public.writing_run_length(written,
    case when today = any (written) then today else today - 1 end);
  if running > 0 then
    return jsonb_build_object('days', running, 'is_running', true);
  end if;
  -- Step 3: no run going: the last one, counted back from its last day with words.
  if last_written is null then
    return jsonb_build_object('days', 0, 'is_running', false);
  end if;
  return jsonb_build_object('days', public.writing_run_length(written, last_written), 'is_running', false);
end;
$$;

comment on function public.writing_run_of(uuid, date) is
  'Internal: the writer''s running streak (two rest days a week allowed), or the last run once it has ended, never reset to zero (NEWLOOK-3c).';

revoke all on function public.writing_run_of(uuid, date) from public;

-- Step 4: this month's milestones (board A03, "Milestones this month").
-- writing_milestones_of: the four marks of the month and the day each was reached, or null.
-- First 5,000 words (left out when the goal is 5,000 itself), 10 notes on one chapter (notes from
-- other members on one of the writer's chapters, still up), the first contest entry that stands,
-- and the month's goal. Dates are Romania time, like writing_days.
-- Inputs: the writer, the month's first day and the goal. Returns: jsonb [{ key, words?, reached_on }].
-- Errors: none. Where it fits: my_writing_days().
create or replace function public.writing_milestones_of(writer_id uuid, month_start date, goal integer)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with running_words as (
    -- The month's words added up day by day.
    select writing_days.day,
           sum(writing_days.words) over (order by writing_days.day) as words_so_far
    from public.writing_days
    where writing_days.user_id = writer_id and writing_days.day >= month_start
  ),
  chapter_notes as (
    -- Each note from someone else on one of the writer's chapters, numbered per chapter.
    select (comments.created_at at time zone 'Europe/Bucharest')::date as noted_on,
           row_number() over (partition by comments.chapter_id order by comments.created_at) as place
    from public.comments
    join public.chapters on chapters.id = comments.chapter_id
    where chapters.user_id = writer_id and comments.user_id <> writer_id
      and comments.deleted_at is null
      and (comments.created_at at time zone 'Europe/Bucharest')::date >= month_start
  ),
  marks as (
    select 1 as position, 'first_5000' as key, 5000 as words,
           (select min(running_words.day) from running_words where running_words.words_so_far >= 5000) as reached_on
    where goal <> 5000
    union all
    select 2, 'notes_10', null,
           (select min(chapter_notes.noted_on) from chapter_notes where chapter_notes.place = 10)
    union all
    select 3, 'contest_entry', null,
           (select min((contest_entries.entered_at at time zone 'Europe/Bucharest')::date)
            from public.contest_entries
            where contest_entries.user_id = writer_id and contest_entries.status = 'valid'
              and (contest_entries.entered_at at time zone 'Europe/Bucharest')::date >= month_start)
    union all
    select 4, 'goal', goal,
           (select min(running_words.day) from running_words where running_words.words_so_far >= goal)
  )
  select jsonb_agg(jsonb_build_object(
           'key', marks.key, 'words', marks.words,
           'reached_on', to_char(marks.reached_on, 'YYYY-MM-DD')) order by marks.position)
  from marks;
$$;

comment on function public.writing_milestones_of(uuid, date, integer) is
  'Internal: the writer''s milestones this month (First 5,000 words, 10 notes on one chapter, first contest entry, the goal) and the day each was reached (NEWLOOK-3c, board A03).';

revoke all on function public.writing_milestones_of(uuid, date, integer) from public;

-- Step 5: what the member sees.
-- my_writing_days: the caller's writing days, writing month, streak and milestones.
-- Inputs: none (the caller from the session).
-- Returns: jsonb { today, is_week_shown, are_milestones_shown, days_per_week, month_goal,
--   can_show_streak, shows_streak, week: [{ day, wrote }] Monday first,
--   streak: { days, is_running } or null, month: { start, last_day, words, goal },
--   milestones: [{ key, words, reached_on }] or null }.
-- Errors: insufficient_privilege when nobody is signed in.
-- Where it fits: the Writing days box and the milestones on /hub, This week on Home, Settings.
create or replace function public.my_writing_days()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
  today date := public.romania_today();
  week_monday date;
  month_start date := date_trunc('month', public.romania_today())::date;
  habit public.writing_habits;
  goal integer;
  may_show_streak boolean;
begin
  if caller_id is null then
    raise exception 'Log in to see the writing days.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: the member's choices, or the defaults before the first save.
  select * into habit from public.writing_habits where writing_habits.user_id = caller_id;
  goal := coalesce(habit.month_goal, 15000);
  -- Step 2: a streak only from 18 (handover Features tab, 6: "no streak under 18").
  may_show_streak := not public.is_under_18_or_unknown(caller_id);
  week_monday := today - (extract(isodow from today)::integer - 1);
  return jsonb_build_object(
    'today', to_char(today, 'YYYY-MM-DD'),
    'is_week_shown', public.is_feature_enabled('writing_days'),
    'are_milestones_shown', public.is_feature_enabled('writing_milestones'),
    'days_per_week', habit.days_per_week,
    'month_goal', goal,
    'can_show_streak', may_show_streak,
    'shows_streak', may_show_streak and coalesce(habit.shows_streak, false),
    -- Step 3: Monday to Sunday, each with whether it has new words.
    'week', (select jsonb_agg(jsonb_build_object(
        'day', to_char(days.day, 'YYYY-MM-DD'),
        'wrote', coalesce(writing_days.words, 0) > 0) order by days.day)
      from generate_series(week_monday, week_monday + 6, interval '1 day') as days (day)
      left join public.writing_days
        on writing_days.user_id = caller_id and writing_days.day = days.day::date),
    'streak', case when may_show_streak and coalesce(habit.shows_streak, false)
                   then public.writing_run_of(caller_id, today) end,
    -- Step 4: the writing month against the member's own goal.
    'month', jsonb_build_object(
      'start', to_char(month_start, 'YYYY-MM-DD'),
      'last_day', to_char((month_start + interval '1 month' - interval '1 day')::date, 'YYYY-MM-DD'),
      'words', (select least(coalesce(sum(writing_days.words), 0), 2000000000)::integer
                from public.writing_days
                where writing_days.user_id = caller_id and writing_days.day >= month_start),
      'goal', goal),
    'milestones', case when public.is_feature_enabled('writing_milestones')
                       then public.writing_milestones_of(caller_id, month_start, goal) end);
end;
$$;

comment on function public.my_writing_days() is
  'The caller''s writing days this week against their target, the writing month against their goal, the streak (18 and over, by choice) and this month''s milestones, from their own activity only (NEWLOOK-3c; boards A01, A03).';

revoke all on function public.my_writing_days() from public;
grant execute on function public.my_writing_days() to authenticated;

-- save_writing_habit: keep the member's weekly target, month goal and streak choice.
-- Inputs: days a week (1 to 7, or null for none), the goal (5,000, 15,000 or 50,000) and whether
-- to show a streak. Returns: nothing.
-- Errors: insufficient_privilege when signed out or when a member under 18 asks for a streak;
-- check_violation for a target or goal outside the choices.
-- Where it fits: Settings › Reading and look › Writing days (board J34).
create or replace function public.save_writing_habit(
  wanted_days_per_week smallint, wanted_month_goal integer, wanted_shows_streak boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  caller_id uuid := (select auth.uid());
begin
  -- Step 1: a signed-in member, and a staff account doesn't write (CLAUDE.md, staff view-only).
  if caller_id is null or public.is_staff_account(caller_id) then
    raise exception 'Log in to change the writing days.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: the choices the screen offers, and no streak under 18.
  if wanted_days_per_week is not null and wanted_days_per_week not between 1 and 7 then
    raise exception 'Pick 1 to 7 writing days a week, or none.' using errcode = 'check_violation';
  end if;
  if wanted_month_goal is null or wanted_month_goal not in (5000, 15000, 50000) then
    raise exception 'Pick 5,000, 15,000 or 50,000 words.' using errcode = 'check_violation';
  end if;
  if coalesce(wanted_shows_streak, false) and public.is_under_18_or_unknown(caller_id) then
    raise exception 'Streaks are for members 18 and over.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 3: one row per member, made on the first save.
  insert into public.writing_habits (user_id, days_per_week, month_goal, shows_streak)
  values (caller_id, wanted_days_per_week, wanted_month_goal, coalesce(wanted_shows_streak, false))
  on conflict (user_id) do update
    set days_per_week = excluded.days_per_week,
        month_goal = excluded.month_goal,
        shows_streak = excluded.shows_streak;
end;
$$;

comment on function public.save_writing_habit(smallint, integer, boolean) is
  'Keeps the caller''s weekly target of writing days, the writing month''s goal and the streak choice (18 and over only) (NEWLOOK-3c, board J34).';

revoke all on function public.save_writing_habit(smallint, integer, boolean) from public;
grant execute on function public.save_writing_habit(smallint, integer, boolean) to authenticated;

-- Step 6: staff switch the week or the milestones.
-- admin_set_writing_feature_shown: switch writing_days or writing_milestones on or off.
-- Inputs: the flag's key and on or off. Returns: the new state.
-- Errors: insufficient_privilege without the contests area; check_violation for another key.
-- Where it fits: Staff › Hub › Writing days and milestones (the same flags show in Settings).
create or replace function public.admin_set_writing_feature_shown(feature_key text, turn_on boolean)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  was_on boolean;
begin
  -- Step 1: the Writers' hub staff only, and only these two switches.
  if not public.staff_may('contests', 'act') then
    raise exception 'Only contest staff can switch writing days.' using errcode = 'insufficient_privilege';
  end if;
  if feature_key is null or feature_key not in ('writing_days', 'writing_milestones') then
    raise exception 'Only writing_days and writing_milestones switch here.' using errcode = 'check_violation';
  end if;
  -- Step 2: the flag as it was, locked, then the change and its log line together.
  select feature_flags.is_enabled into was_on from public.feature_flags
  where feature_flags.key = feature_key for update;
  update public.feature_flags set is_enabled = coalesce(turn_on, false), updated_at = now()
  where feature_flags.key = feature_key;
  perform public.log_staff_action('settings.flag', 'feature_flags', feature_key, null, null,
    jsonb_build_object('is_enabled', was_on), jsonb_build_object('is_enabled', coalesce(turn_on, false)));
  return coalesce(turn_on, false);
end;
$$;

comment on function public.admin_set_writing_feature_shown(text, boolean) is
  'Contest staff: switch the writing days week or the milestones on the Writers'' hub on or off, logged like a Settings flag (NEWLOOK-3c).';

revoke all on function public.admin_set_writing_feature_shown(text, boolean) from public;
grant execute on function public.admin_set_writing_feature_shown(text, boolean) to authenticated;


-- Step 7: Download my data and Delete my account cover the new table (database tests 210, 211).
/*
 * data_export_tables: as before, plus writing_habits (NEWLOOK-3c).
 */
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
    ('appeals', true, null),
    ('blocks', true, null),
    ('canva_connections', false, 'holds the keys to the person''s own Canva account, which must never leave the server'),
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
    ('home_comment_picks', true, null),
    ('identity_link_requests', false, 'a ten-minute step while connecting a way to log in; the ways to log in are in the account part'),
    ('invites', true, null),
    ('landing_page_reminders', true, null),
    ('learning_path_progress', true, null),
    ('library_entries', true, null),
    ('live_session_reminders', true, null),
    ('manual_age_checks', true, null),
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

/*
 * account_deletion_rules: as before, plus writing_habits (NEWLOOK-3c).
 */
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
    ('follows_series', 'delete', 1, null),
    ('follows_stories', 'delete', 1, null),
    ('follows_users', 'own_step', 0, 'deleted both ways: whom the person followed and who followed them'),
    ('forum_post_revisions', 'own_step', 0, 'deleted with the account''s posts, unless a case holds the post'),
    ('forum_posts', 'own_step', 0, 'words erased unless under an open case; the post keeps its number as a "Post deleted" marker so the thread''s numbering stays'),
    ('forum_read_marks', 'delete', 1, null),
    ('forum_post_votes', 'delete', 1, null),
    ('forum_thread_follows', 'delete', 1, null),
    ('forum_thread_reads', 'delete', 1, null),
    ('forum_threads', 'own_step', 0, 'deleted when nobody else posted in it; otherwise kept for the other people''s replies, its starter shown as a deleted account'),
    ('home_comment_picks', 'delete', 1, null),
    ('identity_link_requests', 'delete', 1, null),
    ('invites', 'kept', 0, 'invites staff made; purged 90 days after they expire (docs/retention.md)'),
    ('landing_page_reminders', 'delete', 1, null),
    ('learning_path_progress', 'delete', 1, null),
    ('library_entries', 'delete', 1, null),
    ('live_session_reminders', 'delete', 1, null),
    ('manual_age_checks', 'delete', 1, null),
    ('member_last_active', 'delete', 1, null),
    ('messages', 'own_step', 0, 'the person''s own messages are deleted, unless reported and still held (S1-E9-02)'),
    ('moderator_mail_messages', 'kept', 0, 'a moderation record, purged a year after the thread was last updated (docs/retention.md)'),
    ('moderator_mail_threads', 'kept', 0, 'a moderation record, purged a year after it was last updated (docs/retention.md)'),
    ('notification_email_settings', 'delete', 1, null),
    ('notifications', 'delete', 1, null),
    ('parental_consents', 'delete', 1, null),
    ('picture_checks', 'own_step', 0, 'deleted unless a case or an authority''s order keeps the picture'),
    ('quote_cards', 'delete', 1, null),
    ('rate_limit_events', 'delete', 1, null),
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

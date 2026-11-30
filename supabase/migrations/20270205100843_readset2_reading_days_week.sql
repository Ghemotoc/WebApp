/*
 * READSET-2: the Library's Reading days chart (board C01-Library, approved by Robert on
 * 28 Nov 2026; the target, reminder and delete moved to Settings › Reading in READSET-1).
 *
 * What it changes: my_reading_habit() also returns lastSevenDays, the minutes read on each of the
 * last seven days on the reader's own clock, oldest first and today last, a day with no reading
 * as 0. The Library draws them as seven bars. Nothing new is stored: reading_minutes already keeps
 * a total a day for 14 days (IDEAS-1b), and the chart reads only the caller's own rows.
 * Who calls it: useReadingHabit (the Library's Reading days, Settings › Reading and the chapter
 * reader, which only asks whether the streak is on).
 */

/**
 * my_reading_habit: the caller's streak for the Library's Reading days and Settings › Reading.
 * Returns: null when the streak is off; otherwise {target, remindersOn, reminderTime ("HH:MM"),
 *   daysThisWeek (days with any reading since Monday, on the reader's clock), minutesToday,
 *   lastSevenDays ([{day: "YYYY-MM-DD", minutes}], the last seven days, oldest first; READSET-2),
 *   isUnder18 (for the quiet hours line)}.
 * Errors: 42501 when signed out.
 * Flow: useReadingHabit → the Library's ReadingHabitNote, Settings › Reading and the reader.
 */
create or replace function public.my_reading_habit()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  caller uuid := (select auth.uid());
  habit public.reading_habits;
  today date;
begin
  -- Step 1: only a signed-in reader has a streak.
  if caller is null then
    raise exception 'Log in to see your reading streak.' using errcode = '42501';
  end if;
  select * into habit from public.reading_habits where reading_habits.user_id = caller;
  if habit.id is null then
    return null;
  end if;
  -- Step 2: "today" and "this week" (Monday first, as in Romania) on the reader's own clock.
  today := (now() at time zone habit.time_zone)::date;
  return jsonb_build_object(
    'target', habit.daily_target_minutes,
    'remindersOn', habit.reminders_on,
    'reminderTime', to_char(habit.reminder_time, 'HH24:MI'),
    'daysThisWeek', (select count(*) from public.reading_minutes
      where reading_minutes.user_id = caller
        and reading_minutes.read_on between today - (extract(isodow from today)::integer - 1) and today),
    'minutesToday', coalesce((select reading_minutes.minutes from public.reading_minutes
      where reading_minutes.user_id = caller and reading_minutes.read_on = today), 0),
    -- Step 3: the last seven days for the chart, a day with no reading as 0 (READSET-2).
    'lastSevenDays', (select jsonb_agg(jsonb_build_object(
        'day', to_char(days.day, 'YYYY-MM-DD'),
        'minutes', coalesce(reading_minutes.minutes, 0)) order by days.day)
      from generate_series(today - 6, today, interval '1 day') as days (day)
      left join public.reading_minutes
        on reading_minutes.user_id = caller and reading_minutes.read_on = days.day::date),
    'isUnder18', public.is_under_18_or_unknown(caller));
end;
$$;
comment on function public.my_reading_habit() is
  'The caller''s private reading streak with the last seven days, or null when it is off (IDEAS-1b; READSET-2).';
revoke all on function public.my_reading_habit() from public, anon;
grant execute on function public.my_reading_habit() to authenticated;

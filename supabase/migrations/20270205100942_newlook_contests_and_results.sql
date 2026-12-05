-- NEWLOOK-3c: "Contests and results" (board A03 of the website new look, Robert, 5 Dec 2026, 17:03
-- UTC: build every feature the boards show, staff-arrangeable).
--
-- Board A03 puts a "Contests and results" link at the right of the hub's Contests heading, and its
-- contest rows name who runs each contest ("<product name> contest", "sponsored by Libris") and the
-- class contests a member's classes run ("Class contest · only the class sees it"). This migration
-- adds what those need:
--   1. contests.sponsor_name: the sponsor staff type in the contest editor ('' for our own contest);
--      contest_details_from_json() reads it and admin_save_contest() saves it.
--   2. writers_hub_contests() also returns the sponsor and the contest's audience: the story rating
--      its youngest writers may read ("Young Adult" on the board), from its age groups.
--   3. contests_with_results(): finished contests whose results staff published, newest first,
--      with the winner's pen name, for the /hub/contests page; anyone may read it, as the results
--      already show on each contest's own landing page.
--   4. my_class_contests(): the competitions running now in the classes the caller teaches or
--      belongs to, for the hub and /hub/contests. Only that class sees them (S1-E8-15).
-- Who calls these: src/features/hub/api/contestsAndResults.ts and hubContests.ts; the contest
-- editor in Staff › Contests (src/features/contests/components/staff/ContestForm.tsx).

-- Step 1: the sponsor's name, plain words of up to 80 characters ('' means the contest is ours).
alter table public.contests
  add column sponsor_name text not null default ''
  constraint contests_sponsor_name_length check (char_length(sponsor_name) <= 80);

comment on column public.contests.sponsor_name is
  'Who sponsors the contest, as staff type it ("Libris"); empty for a contest the platform runs itself. Shown on the Writers'' hub (NEWLOOK-3c, board A03).';

/**
 * contest_details_from_json(current_row, details): reads and checks the contest editor's fields.
 * Unchanged from S1-E11-15 except that it also reads 'sponsor_name' (NEWLOOK-3c).
 * Raises check_violation with a hint (too_long, bad_age_group, bad_market, bad_language,
 * bad_word_limit, bad_rules_page) when a field doesn't hold up.
 */
create or replace function public.contest_details_from_json(current_row public.contests, details jsonb)
returns public.contests
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  changed public.contests := current_row;
begin
  -- Step 1: the words, trimmed (an empty field stays empty and opening names it).
  changed.name_ro := btrim(coalesce(details ->> 'name_ro', current_row.name_ro));
  changed.name_en := btrim(coalesce(details ->> 'name_en', current_row.name_en));
  changed.what_counts_ro := btrim(coalesce(details ->> 'what_counts_ro', current_row.what_counts_ro));
  changed.what_counts_en := btrim(coalesce(details ->> 'what_counts_en', current_row.what_counts_en));
  changed.prize_ro := btrim(coalesce(details ->> 'prize_ro', current_row.prize_ro));
  changed.prize_en := btrim(coalesce(details ->> 'prize_en', current_row.prize_en));
  changed.prize_delivered_by := btrim(coalesce(details ->> 'prize_delivered_by', current_row.prize_delivered_by));
  changed.judges := btrim(coalesce(details ->> 'judges', current_row.judges));
  -- NEWLOOK-3c: the sponsor, shown on the hub as "sponsored by …".
  changed.sponsor_name := btrim(coalesce(details ->> 'sponsor_name', current_row.sponsor_name));
  if greatest(length(changed.name_ro), length(changed.name_en)) > 120
     or greatest(length(changed.what_counts_ro), length(changed.what_counts_en)) > 1000
     or greatest(length(changed.prize_ro), length(changed.prize_en), length(changed.judges)) > 500
     or length(changed.prize_delivered_by) > 200
     or length(changed.sponsor_name) > 80 then
    raise exception 'A field is too long.' using errcode = 'check_violation', hint = 'too_long';
  end if;
  -- Step 2: the dates (JSON null clears one).
  if details ? 'entries_open_on' then changed.entries_open_on := (details ->> 'entries_open_on')::date; end if;
  if details ? 'entries_close_on' then changed.entries_close_on := (details ->> 'entries_close_on')::date; end if;
  if details ? 'results_on' then changed.results_on := (details ->> 'results_on')::date; end if;
  -- Step 3: who can enter, each value from the lists the platform knows.
  if details ? 'age_groups' then
    changed.age_groups := array(select distinct value from jsonb_array_elements_text(details -> 'age_groups') order by 1);
  end if;
  if not changed.age_groups <@ array['13_to_15', '16_to_17', '18_plus']::text[] then
    raise exception 'Pick age groups from the list.' using errcode = 'check_violation', hint = 'bad_age_group';
  end if;
  if details ? 'market_codes' then
    changed.market_codes := array(select distinct value from jsonb_array_elements_text(details -> 'market_codes') order by 1);
  end if;
  if exists (select 1 from unnest(changed.market_codes) as code
             where not exists (select 1 from public.markets where markets.country_code = code)) then
    raise exception 'Pick markets from the list.' using errcode = 'check_violation', hint = 'bad_market';
  end if;
  if details ? 'language_codes' then
    changed.language_codes := array(select distinct value from jsonb_array_elements_text(details -> 'language_codes') order by 1);
  end if;
  if exists (select 1 from unnest(changed.language_codes) as code
             where not exists (select 1 from public.languages where languages.code = code)) then
    raise exception 'Pick languages from the list.' using errcode = 'check_violation', hint = 'bad_language';
  end if;
  -- Step 4: the word limit and the rules page.
  if details ? 'word_limit' then changed.word_limit := (details ->> 'word_limit')::integer; end if;
  if changed.word_limit is not null and changed.word_limit not between 100 and 500000 then
    raise exception 'The word limit must be between 100 and 500,000.' using errcode = 'check_violation', hint = 'bad_word_limit';
  end if;
  if details ? 'rules_page_key' then changed.rules_page_key := nullif(lower(btrim(details ->> 'rules_page_key')), ''); end if;
  if changed.rules_page_key is not null and changed.rules_page_key !~ '^[a-z0-9][a-z0-9-]{0,59}$' then
    raise exception 'That isn''t a help page address.' using errcode = 'check_violation', hint = 'bad_rules_page';
  end if;
  return changed;
end;
$$;

/**
 * admin_save_contest(target_contest_id, details): saves a contest's details for contest staff,
 * logged with the values before and after. Unchanged from S1-E11-15 except that it saves the
 * sponsor too (NEWLOOK-3c). Returns the problems still in the way of opening the contest.
 */
create or replace function public.admin_save_contest(target_contest_id uuid, details jsonb)
returns text[]
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_row public.contests;
  changed public.contests;
  problems text[];
begin
  perform public.require_contest_staff();
  -- Step 1: the contest, locked so two editors can't save at once.
  select * into current_row from public.contests where id = target_contest_id for update;
  if current_row.id is null then
    raise exception 'That contest doesn''t exist.' using errcode = 'no_data_found';
  end if;
  -- Step 2: the new values, checked field by field.
  changed := public.contest_details_from_json(current_row, coalesce(details, '{}'::jsonb));
  problems := public.contest_problems(changed);
  -- Step 3: an open contest must stay ready to be open.
  if current_row.opened_at is not null and cardinality(problems) > 0 then
    raise exception 'This change would leave the open contest incomplete.'
      using errcode = 'check_violation', hint = 'breaks_open_contest', detail = array_to_string(problems, ',');
  end if;
  -- Step 4: save and log, with the values before and after.
  update public.contests set
    name_ro = changed.name_ro, name_en = changed.name_en,
    entries_open_on = changed.entries_open_on, entries_close_on = changed.entries_close_on,
    results_on = changed.results_on, age_groups = changed.age_groups,
    market_codes = changed.market_codes, language_codes = changed.language_codes,
    what_counts_ro = changed.what_counts_ro, what_counts_en = changed.what_counts_en,
    word_limit = changed.word_limit, prize_ro = changed.prize_ro, prize_en = changed.prize_en,
    prize_delivered_by = changed.prize_delivered_by, judges = changed.judges,
    rules_page_key = changed.rules_page_key, sponsor_name = changed.sponsor_name
  where id = target_contest_id;
  perform public.log_staff_action('contest.saved', 'contests', target_contest_id::text, null, null,
    to_jsonb(current_row) - array['created_at', 'updated_at'], to_jsonb(changed) - array['created_at', 'updated_at']);
  return problems;
end;
$$;

-- Step 2: the hub's open contests, now with the sponsor (a new column needs a new function).
drop function public.writers_hub_contests();

/**
 * writers_hub_contests(): the contests the signed-in writer can enter today, soonest closing
 * first, each with its entry count, its cover picture and (NEWLOOK-3c) its sponsor and audience, for the
 * Writers' hub (G9a, GAPS-12a; S1-E11-15 rules). Signed out: no rows.
 */
create function public.writers_hub_contests()
returns table (
  contest_id uuid, name_ro text, name_en text, page_slug text, entries_close_on date,
  word_limit integer, prize_ro text, prize_en text, entry_count integer, cover jsonb,
  cover_alt_ro text, cover_alt_en text, sponsor_name text, audience public.story_rating
)
language sql
stable
security definer
set search_path = ''
as $$
  select contests.id, contests.name_ro, contests.name_en, pages.slug,
    contests.entries_close_on, contests.word_limit, contests.prize_ro, contests.prize_en,
    -- Entries that count today: not withdrawn, not disqualified.
    (select count(*)::integer from public.contest_entries
     where contest_entries.contest_id = contests.id and contest_entries.status = 'valid'),
    -- The picture as this caller may see it; {} when the page has none.
    coalesce((select jsonb_build_object(picture_checks.id, public.picture_state_json(picture_checks))
              from public.picture_checks
              where picture_checks.id::text = cover_block.block ->> 'picture_id'
                and picture_checks.kind = 'landing_picture' and picture_checks.deleted_at is null),
             '{}'::jsonb),
    coalesce(cover_block.block -> 'ro' ->> 'alt', ''),
    coalesce(cover_block.block -> 'en' ->> 'alt', ''),
    contests.sponsor_name,
    -- The audience: the youngest age group the contest takes, as the rating those writers may
    -- read (13 to 15 → 13+, 16 to 17 → 16+, adults only → 18+), so the hub writes the same words
    -- as a story's rating.
    case
      when '13_to_15' = any (contests.age_groups) then '13_plus'::public.story_rating
      when '16_to_17' = any (contests.age_groups) then '16_plus'::public.story_rating
      else '18_plus'::public.story_rating
    end
  from public.contests
  join public.landing_pages as pages on pages.id = contests.landing_page_id
  -- The live version's first block that carries a picture, top to bottom (the hero comes first).
  left join lateral (
    select each_block.block
    from public.landing_page_live_version(pages.id) as live
    cross join lateral jsonb_array_elements(coalesce(live.content -> 'blocks', '[]'::jsonb))
      with ordinality as each_block(block, place)
    where each_block.block ->> 'picture_id' is not null
    order by each_block.place
    limit 1
  ) as cover_block on true
  -- Step 1: only signed-in writers; a visitor sees the contest on its landing page instead.
  where (select auth.uid()) is not null
    -- Step 2: the contest takes entries today and its landing page still shows.
    and public.contest_takes_entries_today(contests)
    and pages.archived_at is null
    -- Step 3: the writer's age group and market are among the contest's (criterion 1).
    and public.contest_writer_fits(contests)
  order by contests.entries_close_on, contests.name_en;
$$;

comment on function public.writers_hub_contests() is
  'The contests the signed-in writer can enter today, each with its entry count, cover picture, sponsor and audience, for the Writers'' hub (G9a, GAPS-12a, NEWLOOK-3c; S1-E11-15 rules).';

revoke all on function public.writers_hub_contests() from public;
grant execute on function public.writers_hub_contests() to authenticated;

/**
 * contests_with_results(): the contests whose results staff published (S1-E11-15 criterion 8),
 * newest first, at most 50, for the "Results" list on /hub/contests (NEWLOOK-3c, board A03's
 * "Contests and results"). Each row has the contest's names, its landing page's address part, when
 * the results went up, how many valid entries it had, the winner's pen name ('' when staff named
 * no winner) and its sponsor. Only contests whose landing page still shows are listed; the same
 * results are already public on each landing page, so visitors may read them too.
 */
create function public.contests_with_results()
returns table (
  contest_id uuid, name_ro text, name_en text, page_slug text,
  results_published_at timestamptz, entry_count integer, winner_name text, sponsor_name text
)
language sql
stable
security definer
set search_path = ''
as $$
  select contests.id, contests.name_ro, contests.name_en, pages.slug,
    contests.results_published_at,
    -- Step 1: the entries that counted (withdrawn and disqualified ones don't).
    (select count(*)::integer from public.contest_entries
     where contest_entries.contest_id = contests.id and contest_entries.status = 'valid'),
    -- Step 2: the winner by pen name, as the landing page names them; the first by handle when
    -- staff named more than one.
    coalesce((select public.display_name(profiles.handle, profiles.pen_name)
              from public.contest_entries as entries
              join public.profiles on profiles.id = entries.user_id
              where entries.contest_id = contests.id and entries.status = 'valid'
                and entries.award = 'winner'
              order by profiles.handle
              limit 1), ''),
    contests.sponsor_name
  from public.contests
  join public.landing_pages as pages on pages.id = contests.landing_page_id
  -- Step 3: only published results on a page that still shows. The live version is joined and
  -- its id tested, because a whole row "is not null" only when every one of its columns is.
  cross join lateral public.landing_page_live_version(pages.id) as live
  where contests.results_published_at is not null
    and pages.archived_at is null
    and live.id is not null
  order by contests.results_published_at desc, contests.name_en
  limit 50;
$$;

comment on function public.contests_with_results() is
  'Contests whose results are published, newest first, with the winner''s pen name, for the Contests and results page (NEWLOOK-3c, board A03). Public, like the landing pages that show the same results.';

revoke all on function public.contests_with_results() from public;
grant execute on function public.contests_with_results() to anon, authenticated;

/**
 * my_class_contests(): the competitions running now in the classes the caller teaches or is an
 * active pupil of (S1-E8-15), soonest ending first, for the hub's Contests and /hub/contests
 * (NEWLOOK-3c, board A03: "Class contest · only the class sees it"). Each row has the class's
 * address part and name, the competition's name and its last day. A pupil doesn't see one our
 * moderators hid from the class; its teacher still does, as on the class page. Signed out: no rows.
 */
create function public.my_class_contests()
returns table (space_slug text, class_name text, contest_name text, ends_on date)
language sql
stable
security definer
set search_path = ''
as $$
  select spaces.slug, spaces.name, competitions.name, competitions.ends_on
  from public.class_competitions as competitions
  join public.spaces on spaces.id = competitions.space_id
  where (select auth.uid()) is not null
    -- Step 1: a class that is still running, not deleted or archived.
    and spaces.kind = 'class' and spaces.deleted_at is null and spaces.archived_at is null
    -- Step 2: the caller teaches it or belongs to it.
    and (spaces.user_id = (select auth.uid())
         or public.class_points_is_pupil(spaces, (select auth.uid())))
    -- Step 3: still running (results not published), and not hidden from pupils.
    and competitions.published_at is null
    and (spaces.user_id = (select auth.uid())
         or not public.is_moderated_away('class_competition', competitions.id))
  order by competitions.ends_on, competitions.name;
$$;

comment on function public.my_class_contests() is
  'The competitions running now in the caller''s classes (teacher or pupil), for the Writers'' hub and Contests and results (NEWLOOK-3c, board A03; S1-E8-15).';

revoke all on function public.my_class_contests() from public;
grant execute on function public.my_class_contests() to authenticated;

-- S1-E5-53: the first version of the apps shows no Adult (18+) works (Oscar, BUILD ORDER, 1 January
-- 2027; the app stores' rules for a first version). The website stays exactly as it was.
--
-- How it works: every call from one of our apps carries the header "x-client-app: yes", which Adam's
--   shared client sets (S1-E16-61). A call without it is the website. rating_allows() is the one rule
--   that lists, search, counts, shelves, notifications and author pages ask, so they all follow it.
-- What changes for a writer: nothing. Their own Adult story stays in the app to read and to edit.
-- Who calls these: the reading, library, search and writing functions; no screen changes here.
-- What it adds: five functions, no table, column, index, trigger or personal data. The policy on
--   genres asks the rule by age, as before.
-- FOR A LATER STORY: a job has no header, so the job that sends push messages to phones must leave out
--   18+ stories and chapters by itself. No push job exists today (S1-E7-03).
-- Guarded by 738-first-app-version.

/* ---------- 1. Which calls come from an app ---------- */

/**
 * is_app_request: did one of our own apps make this call?
 *
 * It is a rule of the app stores for the apps we make. It doesn't protect people under 18: the age rules
 *   do that, and they don't change. Leaving the header out only gives a person what the website already
 *   gives that same person.
 * Returns: true with the header "x-client-app: yes"; false for the website, a job and anything else.
 * Errors: none. Who calls it: rating_allows(), visitor_may_open_rating(), app_leaves_out() and
 *   story_is_closed_in_app().
 */
create or replace function public.is_app_request() returns boolean
language sql stable security definer set search_path = ''
as $$
  select coalesce(
    nullif(current_setting('request.headers', true), '')::jsonb ->> 'x-client-app', '') = 'yes';
$$;

comment on function public.is_app_request() is 'Internal: one of our own apps made this call (X-Client-App header; S1-E5-53).';
revoke all on function public.is_app_request() from public, anon, authenticated;

/* ---------- 2. The rating rule ---------- */

/**
 * rating_allows_by_age: may a person of the caller's age see a work with this rating?
 *
 * The body rating_allows() had until S1-E5-53, unchanged. Two places ask it directly: the list of genres a
 *   writer picks from (the policy on genres and clean_genre_slugs()), and a writer's own story
 *   (story_rating_opens()), so that a writer can still save and read their own Adult story in an app.
 * Input: story_rating. Returns: true or false. Errors: none.
 */
CREATE OR REPLACE FUNCTION public.rating_allows_by_age(story_rating story_rating)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  band public.age_band := public.age_band();
  member record;
begin
  -- Step 1: the two ratings every signed-in person and every visitor may see.
  if story_rating = 'all_ages' then
    return true;
  end if;
  if story_rating = '13_plus' then
    return band in ('13_to_15', '16_to_17', '18_plus', 'unknown');
  end if;
  -- Step 2: 16+ needs 16 and over (a visitor's band is 'unknown': no).
  if story_rating = '16_plus' then
    return band in ('16_to_17', '18_plus');
  end if;
  -- Step 3: 18+ needs 18 and over. While only invited adults join (adults_only), that is enough.
  if band <> '18_plus' then
    return false;
  end if;
  if public.is_feature_enabled('adults_only') then
    return true;
  end if;
  -- A staff account has no date of birth. It reads everything on the site and counts as 18 and over
  -- (Robert, 1 Dec 2026).
  if public.is_staff_account((select auth.uid())) then
    return true;
  end if;
  -- Step 4: a check that says less than 18, or that failed, wins over the date of birth, and an
  -- account with only a year gives its date first (Robert, 22 Dec 2026, 23:47 UTC; S1-E10-16).
  select profiles.birth_date, profiles.age_check_result into member
  from public.profiles where profiles.id = (select auth.uid());
  if member.birth_date is null or member.age_check_result in ('13_or_over', 'failed') then
    return false;
  end if;
  -- Step 5: the date is enough, except where the law asks for the age check.
  return member.age_check_result = '18_or_over' or not public.adult_check_needed_here();
end;
$function$;

comment on function public.rating_allows_by_age(public.story_rating) is 'May a person of the caller''s age see this rating, on the website or in an app. Readers'' lists ask rating_allows() (S1-E5-53).';
-- The policy on genres runs as the visitor or the member, so both need it.
revoke all on function public.rating_allows_by_age(public.story_rating) from public;
grant execute on function public.rating_allows_by_age(public.story_rating) to anon, authenticated;

/**
 * rating_allows: may the caller see a story with this rating; the one rule every reader path asks.
 *
 * Input: story_rating. Returns: false for 18+ in an app, for everyone, staff included; else the rule by
 *   age. The header is read only for 18+, so the other ratings cost nothing more. Errors: none.
 */
create or replace function public.rating_allows(story_rating public.story_rating) returns boolean
language sql stable security definer set search_path = ''
as $$
  select case
    when story_rating = '18_plus' and public.is_app_request() then false
    else public.rating_allows_by_age(story_rating)
  end;
$$;

/**
 * visitor_may_open_rating: rating_allows(), and 16+ and 18+ pages for a visitor who isn't signed in
 *   (CALM-9m), except an 18+ one in an app.
 *
 * Input: story_rating. Returns: true or false. Errors: none. Who calls it: get_story_page(),
 *   reader_visible_story_anywhere() and own_rated_chapter_opens().
 */
create or replace function public.visitor_may_open_rating(story_rating public.story_rating) returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.rating_allows(story_rating)
    or ((select auth.uid()) is null
        and (story_rating = '16_plus' or (story_rating = '18_plus' and not public.is_app_request())));
$$;

/* ---------- 3. Two small helpers ---------- */

/**
 * app_leaves_out: is this a work that an app leaves out for this caller?
 *
 * Input: shown_rating, the rating of the story or chapter; writer_id, whose work it is.
 * Returns: true for an 18+ work of somebody else, asked from an app; always false on the website.
 * Errors: none. Who calls it: the functions in part 4 that never asked for a rating.
 */
create or replace function public.app_leaves_out(shown_rating public.story_rating, writer_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select shown_rating = '18_plus'
    and writer_id is distinct from (select auth.uid())
    and public.is_app_request();
$$;

comment on function public.app_leaves_out(public.story_rating, uuid) is 'Internal: an 18+ work of somebody else, asked from one of our apps (S1-E5-53).';
revoke all on function public.app_leaves_out(public.story_rating, uuid) from public, anon, authenticated;

/**
 * story_rating_opens: may the caller see this story's rating, their own story included?
 *
 * Input: story_rating and writer_id. Returns: the rule by age for the writer's own story, so its pictures,
 *   its plan and its place in the ranking stay in an app; rating_allows() for everyone else's.
 * Errors: none. Who calls it: the first four functions in part 4.
 */
create or replace function public.story_rating_opens(story_rating public.story_rating, writer_id uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select case
    when writer_id = (select auth.uid()) then public.rating_allows_by_age(story_rating)
    else public.rating_allows(story_rating)
  end;
$$;

comment on function public.story_rating_opens(public.story_rating, uuid) is 'Internal: rating_allows(), and the rule by age for the caller''s own story (S1-E5-53).';
revoke all on function public.story_rating_opens(public.story_rating, uuid) from public, anon, authenticated;

/* ---------- 4. The functions that ask it ---------- */

/**
 * chapter_shows_picture: does this chapter show this picture to the caller? The writer keeps the
 *   pictures of their own Adult story in an app. Everything else is as it was. Errors: none.
 */
CREATE OR REPLACE FUNCTION public.chapter_shows_picture(target_chapter_id uuid, target_picture_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.chapters
    join public.stories on stories.id = chapters.story_id
    where chapters.id = target_chapter_id
      and chapters.status = 'published'
      -- The text names a picture as "picture:<ID>" (chapter_picture_references()).
      and position('picture:' || target_picture_id::text in chapters.published_body) > 0
      and public.chapter_is_readable(chapters.id)
      and public.story_rating_opens(stories.rating, stories.user_id)
      and public.visitor_adult_gate(stories, chapters) is null
      and not public.is_blocked_with(stories.user_id));
$function$;

/**
 * plan_story_readable: may the caller read this story, for its shared plan, its series and its cover?
 *   The writer's own Adult story stays in an app. Everything else is as it was. Errors: none.
 */
CREATE OR REPLACE FUNCTION public.plan_story_readable(target_story_id uuid)
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (
    select 1 from public.stories
    where stories.id = target_story_id
      and stories.deleted_at is null
      and public.story_has_readable_chapter(stories.id)
      and public.story_rating_opens(stories.rating, stories.user_id)
      and not public.is_moderated_away('story', stories.id)
      and not public.is_blocked_with(stories.user_id));
$function$;

/**
 * story_rank_place: a story's place in its category. Null in an app for somebody else's Adult story.
 *   Everything else is as it was. Errors: none.
 */
CREATE OR REPLACE FUNCTION public.story_rank_place(story_slug text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  story public.stories;
  own_score double precision;
  place integer;
begin
  -- Step 1: the story, which the caller may see.
  select * into story from public.stories where stories.slug = story_slug and stories.deleted_at is null;
  if not found then
    return null;
  end if;
  if not public.staff_may('stories', 'view') and (
       not public.story_rating_opens(story.rating, story.user_id)
       or public.is_moderated_away('story', story.id)
       or public.is_blocked_with(story.user_id)) then
    return null;
  end if;
  -- Step 2: its score, if it is a story every reader could find.
  if story.class_only or story.visibility <> 'public' then
    return null;
  end if;
  select story_scores.score into own_score from public.story_scores where story_scores.story_id = story.id;
  if own_score is null or own_score <= 0 then
    return null;
  end if;
  -- Step 3: one more than the findable stories in the category with a higher score.
  select 1 + count(*)::integer into place
  from public.story_scores
  join public.stories as others on others.id = story_scores.story_id
  where others.category_id = story.category_id and others.deleted_at is null
    and story_scores.score > own_score
    and not others.class_only and others.visibility = 'public'
    -- is_moderated_away('story', ...), as one test on the whole set (SPEED-1).
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'story' and moderated_items.item_id = others.id
        and moderated_items.restored_at is null)
    -- S1-E5-50: nor is the story hidden in every country.
    and (cardinality(others.hidden_in_countries) < cardinality(public.site_country_codes())
         or not public.story_hidden_everywhere(others.hidden_in_countries, others.user_id));
  if place > public.ranking_setting('ranking_place_show_up_to', 100) then
    return null;
  end if;
  return jsonb_build_object('place', place,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id));
end;
$function$;

/**
 * story_tag_ranks: a story's places among its tags. Empty in an app for somebody else's Adult story.
 *   Everything else is as it was. Errors: none.
 */
CREATE OR REPLACE FUNCTION public.story_tag_ranks(story_slug text)
 RETURNS TABLE(tag_name text, tag_rank integer, stories_in_tag integer, is_picked boolean, is_badge boolean)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  story public.stories;
  has_score boolean;
  smallest_tag integer := public.ranking_setting('rank_badge_min_stories', 5)::integer;
begin
  -- Step 1: the story, if this reader may see it (the owner always; others as on its page).
  select * into story from public.stories where stories.slug = story_slug and stories.deleted_at is null;
  if not found then
    return;
  end if;
  if story.user_id is distinct from (select auth.uid()) and not (
      public.story_has_readable_chapter(story.id) and public.story_rating_opens(story.rating, story.user_id)
      and not public.is_moderated_away('story', story.id) and not public.is_blocked_with(story.user_id)) then
    return;
  end if;
  has_score := exists (select 1 from public.story_scores where story_scores.story_id = story.id and story_scores.score > 0);

  -- Step 2: each approved tag's rank, kept only when it means something; then the badges.
  return query
  with tag_rows as (
    select tags.id, tags.name, story_tags.created_at,
      array_position(story.rank_badge_tag_ids, tags.id) as pick_position
    from public.story_tags join public.tags on tags.id = story_tags.tag_id
    where story_tags.story_id = story.id and tags.status = 'approved'
  ),
  ranked as (
    select tag_rows.*, place.tag_rank, place.stories_in_tag
    from tag_rows
    -- A story without a score gets no rank at all (see the header).
    left join lateral public.story_rank_in_tag(story.id, tag_rows.name) as place on has_score
  ),
  shown as (
    select ranked.*,
      (ranked.tag_rank is not null and ranked.stories_in_tag >= smallest_tag) as has_rank
    from ranked
  ),
  badge_order as (
    select shown.id, row_number() over (order by
        shown.pick_position nulls last, shown.tag_rank, shown.stories_in_tag desc, shown.name) as position
    from shown
    where shown.has_rank and (story.rank_badge_tag_ids is null or shown.pick_position is not null)
  )
  select shown.name,
    case when shown.has_rank then shown.tag_rank end,
    case when shown.has_rank then shown.stories_in_tag end,
    shown.pick_position is not null,
    coalesce(badge_order.position <= 3, false)
  from shown left join badge_order on badge_order.id = shown.id
  order by shown.created_at;
end;
$function$;

/**
 * clean_genre_slugs: a story's genres, tidied and checked. It asks the rule by age, so a writer can save
 *   the genres of their own Adult story in an app.
 * Errors: check_violation for more than three genres or one that isn't on the list.
 */
CREATE OR REPLACE FUNCTION public.clean_genre_slugs(wanted text[])
 RETURNS text[]
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  cleaned text[];
begin
  -- Step 1: tidy the list, keeping the writer's order.
  cleaned := array(
    select picked.slug from (
      select lower(btrim(entry)) as slug, min(place) as first_place
      from unnest(coalesce(wanted, '{}')) with ordinality as entries (entry, place)
      where btrim(coalesce(entry, '')) <> ''
      group by lower(btrim(entry))) as picked
    order by picked.first_place);
  -- Step 2: at most three (the form's limit too).
  if cardinality(cleaned) > 3 then
    raise exception 'Choose at most 3 genres.' using errcode = 'check_violation', hint = 'too_many_genres';
  end if;
  -- Step 3: each one a genre this person may read; an under-18 can't name an 18+ genre.
  if exists (
    select 1 from unnest(cleaned) as picked (slug)
    where not exists (
      select 1 from public.genres
      where genres.slug = picked.slug
        and (genres.minimum_rating = 'all_ages' or public.rating_allows_by_age(genres.minimum_rating)))) then
    raise exception 'That genre isn''t on the list.' using errcode = 'check_violation', hint = 'unknown_genre';
  end if;
  return cleaned;
end;
$function$;

/**
 * writer_live_works: how many live works a writer has, and their main category. An app doesn't count the
 *   Adult ones. Errors: none.
 */
CREATE OR REPLACE FUNCTION public.writer_live_works(writer_id uuid)
 RETURNS TABLE(work_count integer, main_category_slug text)
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  with live as (
    select stories.category_id from public.stories
    where stories.user_id = writer_id
      and stories.deleted_at is null
      and stories.visibility = 'public'
      and not stories.class_only
      and stories.edition_of_story_id is null
      and not public.is_moderated_away('story', stories.id)
      -- S1-E5-53: an app doesn't count a work it doesn't show.
      and not public.app_leaves_out(stories.rating, stories.user_id)
      and public.story_has_readable_chapter(stories.id)
  )
  select
    (select count(*)::integer from live),
    (select categories.slug from live
      join public.categories on categories.id = live.category_id
      group by categories.slug, categories.position
      order by count(*) desc, categories.position
      limit 1);
$function$;

/**
 * class_competition_card_json: a class competition as its members see it. An app leaves the winning
 *   chapter's title out when its story is Adult. Errors: none.
 */
CREATE OR REPLACE FUNCTION public.class_competition_card_json(competition class_competitions, is_teacher boolean)
 RETURNS jsonb
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select jsonb_build_object(
    'id', competition.id, 'name', competition.name,
    'published_on', (competition.published_at at time zone
      coalesce(public.setting_value('class_points_timezone') #>> '{}', 'Europe/Bucharest'))::date,
    'winner', (
      select public.display_name(profiles.handle, profiles.pen_name)
      from public.class_competition_results as results
      join public.profiles on profiles.id = results.pupil_user_id
      where results.competition_id = competition.id and results.result = 'winner'),
    'winning_chapter', (
      select jsonb_build_object('title', chapters.published_title, 'story_title', stories.title,
                                'story_slug', stories.slug, 'chapter_code', chapters.code)
      from public.class_competition_results as results
      join public.chapters on chapters.id = results.winning_chapter_id
      join public.stories on stories.id = chapters.story_id
      where results.competition_id = competition.id and results.result = 'winner'
        and public.chapter_is_readable(chapters.id)
        -- S1-E5-53: not in an app that doesn't show the story.
        and not public.app_leaves_out(stories.rating, stories.user_id)),
    'readers_choice', (
      select coalesce(jsonb_agg(public.display_name(profiles.handle, profiles.pen_name)
                                order by public.display_name(profiles.handle, profiles.pen_name)), '[]'::jsonb)
      from public.class_competition_results as results
      join public.profiles on profiles.id = results.pupil_user_id
      where results.competition_id = competition.id and results.readers_choice),
    'my_result', (
      select results.result from public.class_competition_results as results
      where results.competition_id = competition.id and results.pupil_user_id = (select auth.uid())),
    'my_readers_choice', coalesce((
      select results.readers_choice from public.class_competition_results as results
      where results.competition_id = competition.id and results.pupil_user_id = (select auth.uid())), false),
    'has_results', is_teacher);
$function$;

/**
 * my_library: the counts, the stories being read and the places of a member's library. In an app a saved
 *   Adult story is in none of the three; on the website it stays.
 * Errors: insufficient_privilege without a signed-in member.
 */
CREATE OR REPLACE FUNCTION public.my_library()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  caller_id uuid := (select auth.uid());
  counts jsonb;
  continuing jsonb;
  places jsonb;
begin
  if caller_id is null then
    raise exception 'Log in to see your library.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 1: each shelf's size, counted as the shelves list them.
  select jsonb_object_agg(shelf_name, (select count(*) from public.listed_stories('library', shelf_name, null, null, null)))
  into counts
  from unnest(array['reading', 'saved', 'finished']) as shelf_name;
  -- Step 2: the stories being read, with the latest place first.
  select coalesce(jsonb_agg(jsonb_build_object('story', public.story_card_json(found.id), 'place', found.place)
      order by found.place ->> 'saved_at' desc), '[]'::jsonb)
  into continuing
  from (
    select with_place.id, with_place.place
    from (
      select listed.id, public.latest_place_json(listed.id) as place
      from public.listed_stories('library', 'reading', null, null, null) as listed
    ) as with_place
    where with_place.place is not null
    order by with_place.place ->> 'saved_at' desc
    limit 4
  ) as found;
  -- Step 3: "Chapter n of N" (or "Prologue") for every card.
  select coalesce(jsonb_object_agg(found.slug, jsonb_build_object('number', found.place -> 'number', 'total', found.place -> 'total',
    -- CALM-6: "of N" only while a last chapter is marked.
    'last_chapter_number', found.place -> 'last_chapter_number',
    -- CHAPTER-KINDS: the kind and the numbers among chapters only.
    'kind', found.place -> 'kind',
    'kind_number', found.place -> 'kind_number',
    'last_kind_number', found.place -> 'last_kind_number',
    -- Design books item 16: a chapter came out after the reader last read, so the cover shows a dot.
    'has_new_chapter', coalesce(found.last_chapter_published_at > (found.place ->> 'saved_at')::timestamptz, false)
    )), '{}'::jsonb)
  into places
  from (
    select stories.slug, stories.last_chapter_published_at, public.latest_place_json(stories.id) as place
    from public.library_entries
    join public.stories on stories.id = library_entries.story_id
    where library_entries.user_id = caller_id
      -- S1-E5-53: an app gets no place for a story its shelves leave out.
      and not public.app_leaves_out(stories.rating, stories.user_id)
  ) as found
  where found.place is not null;
  return jsonb_build_object('counts', counts, 'continue_reading', continuing, 'places', places);
end;
$function$;

/**
 * get_link_preview: a story's or a chapter's public details. An app gets null for somebody else's Adult
 *   work. The website's own server sends no app header, so previews elsewhere stay. Errors: none.
 */
CREATE OR REPLACE FUNCTION public.get_link_preview(story_slug text, chapter_code text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare
  story public.stories;
  chapter public.chapters;
  chapter_part jsonb;
begin
  -- Step 1: a live story with at least one chapter published once, not hidden by a moderator.
  -- A private story is the writer's alone (NEW-1) and a class-only story is the class's
  -- (S1-E8-11): neither has a public preview (S1-E11-36).
  select * into story from public.stories
  where stories.slug = story_slug and stories.deleted_at is null and stories.first_published_at is not null;
  if not found or story.visibility = 'private' or story.class_only
     or public.is_moderated_away('story', story.id) then
    return null;
  end if;
  -- S1-E11-08: a link preview never shows a hidden title or cover.
  story := public.story_as_shown(story);
  -- Step 2: the chapter, when the address names one; it must be readable.
  if chapter_code is not null then
    select * into chapter from public.chapters
    where chapters.code = chapter_code and chapters.story_id = story.id;
    if not found or not public.chapter_is_readable(chapter.id) then
      return null;
    end if;
    chapter_part := jsonb_build_object('code', chapter.code, 'title', chapter.published_title);
  end if;
  -- S1-E5-53: the apps show no Adult work, so they get no preview of one.
  if public.app_leaves_out(public.chapter_rating_shown(story, chapter), story.user_id) then
    return null;
  end if;
  -- Step 3: the preview. The same details for every rating (Robert, 11 Nov 2026); only the text
  -- stays closed to visitors on 16+ and 18+ (Q6), which `hides_text` tells the caller.
  return jsonb_build_object(
    'slug', story.slug,
    'title', story.title,
    'rating', public.chapter_rating_shown(story, chapter),
    'language_code', story.language_code,
    'hides_text', public.chapter_rating_shown(story, chapter) in ('16_plus', '18_plus'),
    -- Only a public story is for search engines; an unlisted one is shared by its link only.
    -- INDEX-16: and only when the writer's switch allows it, never under 16 (Robert, 3 and 16 Dec 2026).
    'is_listed', story.visibility = 'public'
      and public.story_writer_allows_search(story.classic_author_id, story.user_id),
    'is_app_only', public.story_app_only_applies(story.is_app_only),
    'is_hidden_somewhere', cardinality(story.hidden_in_countries) > 0,
    'blurb', story.blurb,
    -- The username links to the profile; a classic's author has none (S1-E5-06).
    'writer', (select jsonb_build_object(
        'display_name', public.story_writer_name(story.id, profiles.handle, profiles.pen_name),
        'handle', case when story.classic_author_id is null then profiles.handle end,
        -- FOOTER-SEO-1: a translated classic's translator, for the full credit in the page's title
        -- and the footer's statement; null for every other story.
        'translator_name', (select works.translator_name from public.classic_works as works
          where works.story_id = story.id))
      from public.profiles where profiles.id = story.user_id),
    'cover', jsonb_build_object(
      'kind', story.cover_kind, 'design', story.cover_design,
      'background', story.cover_background, 'accent', story.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', story.cover_style, 'title_font', story.cover_title_font),
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id),
    'genre', public.story_genre_name(story.id, story.language_code),
    -- S1-E18-36: the same genre in every language of the site, for a preview in the sharer's.
    'genre_names', (select jsonb_object_agg(codes.code, public.story_genre_name(story.id, codes.code))
                    from unnest(public.interface_language_codes()) as codes (code)),
    'tags', public.story_search_tags(story.id, story.language_code),
    'first_published_at', story.first_published_at,
    'updated_at', greatest(story.updated_at, story.last_chapter_published_at),
    'editions', public.story_public_editions(story),
    'chapter', chapter_part,
    -- 13b-2: a chapter's link shows its own card (board P02, sky); a classic's chapter, or a
    -- chapter whose card isn't drawn yet, the story's.
    'card', case
      when chapter.id is not null then coalesce(public.link_card_of('chapter', chapter.id),
                                                public.link_card_of('story', story.id))
      else public.link_card_of('story', story.id) end);
end;
$function$;

/* ---------- 5. What an app says about a link ---------- */

/**
 * story_is_closed_in_app: is this the address of a work that exists, and that the apps leave out?
 *
 * An app asks it after a story or a chapter came back empty, to choose between "this work isn't available
 *   in the app" and "there is no such story". It tells nothing but yes or no.
 * Input: story_slug, and chapter_code when the link names a chapter.
 * Returns: true only in an app, for a live, public or unlisted work rated 18+ (or a chapter rated 18+)
 *   that isn't hidden by moderators, by a block or in the reader's country; false for everything else,
 *   and for an 18+ chapter by a writer known to be under 18.
 * Errors: none. Who may use it: visitors and members.
 */
create or replace function public.story_is_closed_in_app(story_slug text, chapter_code text default null) returns boolean
language sql stable security definer set search_path = ''
as $$
  select public.is_app_request() and exists (
    select 1 from public.stories
    left join public.chapters on chapters.story_id = stories.id and chapters.code = chapter_code
      and chapters.status = 'published' and chapters.deleted_at is null
      and not public.is_moderated_away('chapter', chapters.id)
    where stories.slug = story_slug
      and stories.deleted_at is null and stories.first_published_at is not null
      and stories.visibility <> 'private' and not stories.class_only
      and not public.is_moderated_away('story', stories.id)
      and not public.is_blocked_with(stories.user_id)
      and not public.story_hidden_here(stories.hidden_in_countries, stories.user_id)
      and not public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id)
      -- An Adult chapter by a writer known to be under 18 stays unnamed here, as on the website.
      and not (chapters.own_rating is not distinct from '18_plus'
               and public.writer_is_known_under_18(chapters.user_id))
      -- The rating of the story, or of the chapter the link names; never the writer's own work.
      and public.app_leaves_out(public.chapter_rating_shown(stories, chapters), stories.user_id));
$$;

comment on function public.story_is_closed_in_app(text, text) is 'S1-E5-53: this address is a work that the apps leave out, so the app can say so.';
revoke all on function public.story_is_closed_in_app(text, text) from public;
grant execute on function public.story_is_closed_in_app(text, text) to anon, authenticated;

/* ---------- 6. The genres a person may pick ---------- */

-- Who it allows: everyone reads the genres for all ages; an 18+ genre only a person old enough, by age.
-- By age and not by app, so that a writer can choose the genre of their own Adult story in an app.
alter policy genres_select_public on public.genres
  using (minimum_rating = 'all_ages' or public.rating_allows_by_age(minimum_rating));

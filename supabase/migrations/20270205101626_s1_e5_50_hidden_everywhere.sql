-- S1-E5-50: a book that is hidden in every country is not listed.
--
-- What it is for: a visitor should never find a page they can't use. A book can be hidden in chosen
-- countries (COUNTRY-1). The lists asked for the reader's country, and the sitemap, a shared link
-- and a page's first answer are made without one. So a book hidden in every country still showed.
--
-- How it works: one new rule, story_hidden_everywhere(), says when a list holds every country the site
-- knows. The two questions that every page asks already, story_hidden_here() and is_moderated_away(),
-- use it, so their callers follow by themselves. The lists that check the same things in one go
-- for speed (SPEED-1) ask the new rule beside them. They count the countries first, because the
-- database works out the length of the site's list only once for each question.
--
-- What stays the same: a book hidden in some countries only, also when the country isn't known. The
-- writer and staff still open the book. No row changes, and a shorter list brings the book back.
-- The functions keep who may call them.
-- Test: 736-hidden-everywhere.test.sql.

/**
 * site_country_codes: every country and territory the site knows, the same list as the pickers.
 * Returns: the two-letter codes of src/lib/country-codes.ts, in alphabetical order.
 * Who uses it: story_hidden_everywhere(). Nobody calls it from the app.
 * Keep both lists the same: src/lib/country-codes.test.ts compares them. When a place joins the list,
 * a book that is hidden everywhere needs it too, or that place could read the book. So the same
 * migration adds the code to every story that holds all the earlier ones.
 */
create or replace function public.site_country_codes()
returns text[]
language sql immutable set search_path = ''
as $$
  select array[
    'AD', 'AE', 'AF', 'AG', 'AI', 'AL', 'AM', 'AO', 'AR', 'AS', 'AT', 'AU', 'AW', 'AX', 'AZ', 'BA',
    'BB', 'BD', 'BE', 'BF', 'BG', 'BH', 'BI', 'BJ', 'BL', 'BM', 'BN', 'BO', 'BQ', 'BR', 'BS', 'BT',
    'BW', 'BY', 'BZ', 'CA', 'CC', 'CD', 'CF', 'CG', 'CH', 'CI', 'CK', 'CL', 'CM', 'CN', 'CO', 'CR',
    'CU', 'CV', 'CW', 'CX', 'CY', 'CZ', 'DE', 'DJ', 'DK', 'DM', 'DO', 'DZ', 'EC', 'EE', 'EG', 'EH',
    'ER', 'ES', 'ET', 'FI', 'FJ', 'FK', 'FM', 'FO', 'FR', 'GA', 'GB', 'GD', 'GE', 'GF', 'GG', 'GH',
    'GI', 'GL', 'GM', 'GN', 'GP', 'GQ', 'GR', 'GT', 'GU', 'GW', 'GY', 'HK', 'HN', 'HR', 'HT', 'HU',
    'ID', 'IE', 'IL', 'IM', 'IN', 'IQ', 'IR', 'IS', 'IT', 'JE', 'JM', 'JO', 'JP', 'KE', 'KG', 'KH',
    'KI', 'KM', 'KN', 'KP', 'KR', 'KW', 'KY', 'KZ', 'LA', 'LB', 'LC', 'LI', 'LK', 'LR', 'LS', 'LT',
    'LU', 'LV', 'LY', 'MA', 'MC', 'MD', 'ME', 'MF', 'MG', 'MH', 'MK', 'ML', 'MM', 'MN', 'MO', 'MP',
    'MQ', 'MR', 'MS', 'MT', 'MU', 'MV', 'MW', 'MX', 'MY', 'MZ', 'NA', 'NC', 'NE', 'NF', 'NG', 'NI',
    'NL', 'NO', 'NP', 'NR', 'NU', 'NZ', 'OM', 'PA', 'PE', 'PF', 'PG', 'PH', 'PK', 'PL', 'PM', 'PN',
    'PR', 'PS', 'PT', 'PW', 'PY', 'QA', 'RE', 'RO', 'RS', 'RU', 'RW', 'SA', 'SB', 'SC', 'SD', 'SE',
    'SG', 'SH', 'SI', 'SJ', 'SK', 'SL', 'SM', 'SN', 'SO', 'SR', 'SS', 'ST', 'SV', 'SX', 'SY', 'SZ',
    'TC', 'TD', 'TG', 'TH', 'TJ', 'TK', 'TL', 'TM', 'TN', 'TO', 'TR', 'TT', 'TV', 'TW', 'TZ', 'UA',
    'UG', 'US', 'UY', 'UZ', 'VA', 'VC', 'VE', 'VG', 'VI', 'VN', 'VU', 'WF', 'WS', 'XK', 'YE', 'YT',
    'ZA', 'ZM', 'ZW'
  ]::text[];
$$;

revoke all on function public.site_country_codes() from public, anon, authenticated;
comment on function public.site_country_codes() is
  'Internal: every country the site knows, the same list as src/lib/country-codes.ts, for story_hidden_everywhere() (S1-E5-50).';

/**
 * story_hidden_everywhere: whether nobody may read this story, in any country.
 * Takes: the countries where the story is hidden and its writer's ID.
 * Returns: true when the list holds every country the site knows. Also when the reader's country is
 * not known, because there is no country left where the story is open.
 * False for the writer and for staff, who still need to open it.
 * Who uses it: the rules below and the lists. Nobody calls it from the app.
 */
create or replace function public.story_hidden_everywhere(hidden_in_countries text[], writer_id uuid)
returns boolean
language plpgsql stable security definer set search_path = ''
as $$
begin
  -- Step 1: most stories are hidden nowhere or in a few countries. Counting answers for them, so a
  -- long list stays quick.
  if cardinality(hidden_in_countries) < cardinality(public.site_country_codes()) then
    return false;
  end if;
  -- Step 2: every country the site knows has to be on the list, not only as many of them.
  if not hidden_in_countries @> public.site_country_codes() then
    return false;
  end if;
  -- Step 3: the writer and staff are not "everybody".
  return not coalesce(writer_id = (select auth.uid()), false) and not public.is_staff();
end;
$$;

revoke all on function public.story_hidden_everywhere(text[], uuid) from public, anon, authenticated;
comment on function public.story_hidden_everywhere(text[], uuid) is
  'Internal: true when a story is hidden in every country the site knows, also without a known country; never for its writer or staff (S1-E5-50).';

/**
 * story_hidden_here: whether the story is hidden where this reader is (COUNTRY-1).
 * New: a story hidden in every country is hidden also when the country is not known.
 */
create or replace function public.story_hidden_here(hidden_in_countries text[], writer_id uuid)
returns boolean
language plpgsql stable security definer
set search_path = ''
as $$
begin
  -- Step 1: most stories are hidden nowhere; the country isn't needed for them.
  if cardinality(hidden_in_countries) = 0 then
    return false;
  end if;
  -- Step 2: the writer always sees their own story, wherever they are.
  if writer_id = (select auth.uid()) then
    return false;
  end if;
  -- Step 3 (S1-E5-50): hidden in every country, so the reader's own country isn't needed.
  if public.story_hidden_everywhere(hidden_in_countries, writer_id) then
    return true;
  end if;
  -- Step 4: hidden when the reader's country is on the list; an unknown country isn't.
  return coalesce(public.viewer_country() = any (hidden_in_countries), false);
end;
$$;

comment on function public.story_hidden_here(text[], uuid) is
  'Internal: true when the story is hidden in the reader''s country, or in every country; never for its writer (COUNTRY-1, S1-E5-50).';

/**
 * is_moderated_away: whether an item is out of sight for everybody.
 * New: a story that is hidden in every country counts too, because nobody may read it. So each page,
 * count and search list that asks this question leaves it out, without a second rule.
 * To ask only what staff did, use moderated_state_of().
 * Written in plpgsql, because the database then keeps its plan. The sitemap asks it for every story.
 */
create or replace function public.is_moderated_away(item_type public.reportable_type, item_id uuid)
returns boolean
language plpgsql stable security definer set search_path = ''
as $$
begin
  -- Step 1: staff hid or removed it.
  if public.moderated_state_of(item_type, item_id) is not null then
    return true;
  end if;
  -- Step 2: only a story can be hidden in countries.
  if item_type <> 'story' then
    return false;
  end if;
  -- Step 3 (S1-E5-50): the story is hidden in every country.
  return exists (
    select 1 from public.stories
    where stories.id = is_moderated_away.item_id
      and cardinality(stories.hidden_in_countries) >= cardinality(public.site_country_codes())
      and public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id));
end;
$$;

comment on function public.is_moderated_away(public.reportable_type, uuid) is
  'True when staff hid or removed the item, or when it is a story hidden in every country; every public read policy on user content asks it (S1-E10-06, S1-E5-50; architecture 1.7.11).';

/**
 * chapter_is_readable: whether this reader may open the chapter. The story's page, the reader and
 * the comments ask it.
 * New: no chapter of a story that is hidden in every country.
 */
create or replace function public.chapter_is_readable(chapter_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.chapters
    join public.stories on stories.id = chapters.story_id
    where chapters.id = chapter_id
      and chapters.status = 'published'
      and chapters.deleted_at is null
      and stories.deleted_at is null
      -- is_moderated_away() for the chapter and its story, as one look at the index (SPEED-1).
      and not exists (
        select 1 from public.moderated_items
        where moderated_items.restored_at is null
          and ((moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id)
               or (moderated_items.item_type = 'story' and moderated_items.item_id = stories.id)))
      -- S1-E5-50: nor is the story hidden in every country.
      and (cardinality(stories.hidden_in_countries) < cardinality(public.site_country_codes())
           or not public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id))
      -- S1-E8-11: a story shared only with a class opens only for its writer and that class.
      -- SPEED-1: most stories are for everyone, so the function is asked only about the others.
      and (not stories.class_only
           or public.story_class_allows(stories.class_only, stories.class_space_id, stories.user_id))
      -- NEW-1: a private story opens only for its writer.
      and (stories.visibility = 'public'
           or public.story_visibility_allows(stories.visibility, stories.user_id))
      -- TRANSLATE-1a: a translated chapter can be read only while the chapter it translates can.
      and (chapters.translation_of_chapter_id is null
           or public.chapter_is_readable(chapters.translation_of_chapter_id))
      -- NEWLOOK-7b (board D15): a poem rated above its book, only for readers its rating suits.
      -- ADULT-18b: an 18+ one by a writer under 18 opens only for its writer.
      and (chapters.own_rating is null
           or public.own_rated_chapter_opens(chapters.own_rating, chapters.user_id))
  );
$$;

/**
 * readable_chapter_ids: the chapters of a story that this reader may open.
 * New: none when the story is hidden in every country.
 */
create or replace function public.readable_chapter_ids(target_story_id uuid)
returns table(chapter_id uuid)
language sql stable security definer rows 12
set search_path = ''
as $$
  select chapters.id
  from public.stories
  join public.chapters on chapters.story_id = stories.id
  where stories.id = target_story_id
    -- Step 1: the story: not deleted or moderated, and open to this caller.
    and stories.deleted_at is null
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'story' and moderated_items.item_id = stories.id
        and moderated_items.restored_at is null)
    -- S1-E5-50: nor is the story hidden in every country.
    and (cardinality(stories.hidden_in_countries) < cardinality(public.site_country_codes())
         or not public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id))
    and (not stories.class_only
         or public.story_class_allows(stories.class_only, stories.class_space_id, stories.user_id))
    and (stories.visibility = 'public'
         or public.story_visibility_allows(stories.visibility, stories.user_id))
    -- Step 2: each chapter: published, not deleted or moderated.
    and chapters.status = 'published'
    and chapters.deleted_at is null
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id
        and moderated_items.restored_at is null)
    -- Step 3: a translated chapter only while its original can be read; a chapter with its own
    -- rating only for readers it suits.
    and (chapters.translation_of_chapter_id is null
         or public.chapter_is_readable(chapters.translation_of_chapter_id))
    and (chapters.own_rating is null
         or public.own_rated_chapter_opens(chapters.own_rating, chapters.user_id));
$$;

/**
 * readable_chapters_for_ranking: the chapters that count for the rankings.
 * New: none of a story that is hidden in every country.
 */
create or replace function public.readable_chapters_for_ranking()
returns table(id uuid, story_id uuid, user_id uuid, chapter_position integer)
language sql stable security definer
set search_path = ''
as $$
  select chapters.id, chapters.story_id, chapters.user_id, chapters.position as chapter_position
  from public.chapters
  join public.stories on stories.id = chapters.story_id
  where chapters.status = 'published'
    and chapters.deleted_at is null
    and stories.deleted_at is null
    -- Moderation (is_moderated_away()): neither the chapter nor its story is hidden or removed.
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.restored_at is null
        and ((moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id)
          or (moderated_items.item_type = 'story' and moderated_items.item_id = stories.id)))
    -- S1-E5-50: nor is the story hidden in every country.
    and (cardinality(stories.hidden_in_countries) < cardinality(public.site_country_codes())
         or not public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id))
    -- The two rules about who may read; only class-only stories need the function.
    and (not stories.class_only
         or public.story_class_allows(stories.class_only, stories.class_space_id, stories.user_id))
    and (stories.visibility <> 'private' or stories.user_id = (select auth.uid()));
$$;

/**
 * searchable_stories_among: the stories of a list that search engines may list.
 * New: none that is hidden in every country.
 */
create or replace function public.searchable_stories_among(candidate_ids uuid[])
returns uuid[]
language sql stable security definer
set search_path = ''
as $$
  -- Step 1: published once, public, for everyone (not a class's) and not removed by moderators.
  with listable as materialized (
    select stories.id, stories.user_id, stories.classic_author_id
    from unnest(candidate_ids) as candidate (story_id)
    join public.stories on stories.id = candidate.story_id
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      -- Few stories are only in the app, so the switch is read for those alone.
      and (stories.is_app_only is not true
           or not public.story_app_only_applies(stories.is_app_only))
      and not exists (
        select 1 from public.moderated_items
        where moderated_items.item_type = 'story' and moderated_items.item_id = stories.id
          and moderated_items.restored_at is null)
      -- S1-E5-50: nor is the story hidden in every country.
      and (cardinality(stories.hidden_in_countries) < cardinality(public.site_country_codes())
           or not public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id))
  ),
  -- Step 2: the writers who allow it, each asked once (INDEX-16: never under 16; from 16 the
  -- writer's switch decides; Robert, 3 and 16 Dec 2026).
  allowing_writers as materialized (
    select writers.user_id
    from (select distinct listable.user_id from listable
          where listable.classic_author_id is null) as writers
    where public.story_writer_allows_search(null, writers.user_id)
  )
  -- Step 3: every classic, and the stories of those writers.
  select coalesce(array_agg(listable.id), '{}')
  from listable
  where listable.classic_author_id is not null
    or listable.user_id in (select allowing_writers.user_id from allowing_writers);
$$;

/**
 * story_rank_place: a story's place in its category.
 * New: a story that is hidden in every country takes no place.
 */
create or replace function public.story_rank_place(story_slug text)
returns jsonb
language plpgsql stable security definer
set search_path = ''
as $$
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
       not public.rating_allows(story.rating)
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
$$;

/**
 * landing_classics_count: how many classics the site has, for the public pages.
 * New: a classic that is hidden in every country doesn't count.
 */
create or replace function public.landing_classics_count()
returns bigint
language sql stable security definer
set search_path = ''
as $$
  select nullif(count(*), 0)::bigint
  from public.stories
  where stories.classic_author_id is not null
    and stories.deleted_at is null
    and stories.visibility = 'public'
    and stories.first_published_at is not null
    -- is_moderated_away('story', ...), as one test on the whole set (SPEED-1).
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'story' and moderated_items.item_id = stories.id
        and moderated_items.restored_at is null)
    -- S1-E5-50: nor is the story hidden in every country.
    and (cardinality(stories.hidden_in_countries) < cardinality(public.site_country_codes())
         or not public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id));
$$;

/**
 * story_row_candidates: the stories for the rows on Home and Read, and for the number of works of a
 * classic author. They are copied into story_row_entries every 10 minutes.
 * New: none that is hidden in every country. When its list gets shorter, the next copy has it again.
 */
create or replace function public.story_row_candidates()
returns table(
  story_id uuid,
  writer_user_id uuid,
  first_edition_id uuid,
  has_other_editions boolean,
  language_code text,
  category_slug text,
  completion_status public.completion_status,
  rating public.story_rating,
  hidden_in_countries text[],
  is_classic boolean,
  score double precision,
  first_published_at timestamp with time zone,
  last_chapter_published_at timestamp with time zone,
  slug text,
  story_created_at timestamp with time zone)
language sql stable security definer
set search_path = ''
as $$
  select stories.id, stories.user_id, coalesce(stories.edition_of_story_id, stories.id),
    stories.edition_of_story_id is not null or stories.id in (
      select editions.edition_of_story_id from public.stories as editions
      where editions.edition_of_story_id is not null and editions.deleted_at is null),
    stories.language_code, categories.slug, stories.completion_status, stories.rating,
    stories.hidden_in_countries, stories.classic_author_id is not null,
    coalesce(scores.score, 0), stories.first_published_at, stories.last_chapter_published_at,
    stories.slug, stories.created_at
  from public.stories
  join public.categories on categories.id = stories.category_id
  left join public.story_scores as scores on scores.story_id = stories.id
  where stories.deleted_at is null
    and stories.visibility = 'public'
    and not stories.class_only
    -- At least one published chapter that moderators haven't removed.
    and exists (
      select 1 from public.chapters
      where chapters.story_id = stories.id
        and chapters.status = 'published'
        and chapters.deleted_at is null
        and (chapters.translation_of_chapter_id is null
             or public.chapter_is_readable(chapters.translation_of_chapter_id))
        and not exists (
          select 1 from public.moderated_items
          where moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id
            and moderated_items.restored_at is null))
    -- Not hidden or removed by moderators.
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'story' and moderated_items.item_id = stories.id
        and moderated_items.restored_at is null)
    -- S1-E5-50: nor is the story hidden in every country.
    and (cardinality(stories.hidden_in_countries) < cardinality(public.site_country_codes())
         or not public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id))
    -- S1-E11-08: no list promotes a restricted story, in any of its languages.
    and not exists (
      select 1 from public.story_restrictions
      where story_restrictions.story_id in (stories.id, stories.edition_of_story_id)
        and story_restrictions.lifted_at is null);
$$;

/**
 * listed_story_ids: the stories of a list or a search that this reader may see.
 * New: none that is hidden in every country, also when the reader's country is not known.
 */
create or replace function public.listed_story_ids(
  list_kind text,
  list_key text,
  category_slug text,
  completion public.completion_status,
  language text,
  meaning_story_ids uuid[] default null,
  only_story_ids uuid[] default null)
returns table(story_id uuid)
language plpgsql stable security definer rows 5000
set search_path = ''
set plan_cache_mode = 'force_custom_plan'
as $$
declare
  caller_id uuid := (select auth.uid());
  -- The ratings this caller may see, from rating_allows() itself, asked once per rating.
  allowed_ratings public.story_rating[] := array(
    select rating from unnest(enum_range(null::public.story_rating)) as rating
    where public.rating_allows(rating));
  -- Everyone the caller blocked or who blocked the caller (CLAUDE.md rule 6).
  blocked_ids uuid[] := array(
    select blocks.blocked_user_id from public.blocks where blocks.user_id = caller_id
    union
    select blocks.user_id from public.blocks where blocks.blocked_user_id = caller_id);
  is_search boolean := list_kind = 'search';
  -- GAPS-6: a reading list's ID, so its few stories are found through the list's own index
  -- instead of asking every story whether it is in the list. Null for every other list.
  reading_list_id uuid := case
    when list_kind = 'reading_list'
      and list_key ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    then list_key::uuid end;
  -- MARKETS-2c: the language filter as a list of codes ("sv,en"), or null for every language.
  wanted_languages text[] := case when language is not null then string_to_array(language, ',') end;
  -- COUNTRY-1: where the reader is, read once for the whole list (null when unknown).
  reader_country text := public.viewer_country();
  -- SPEED-1: what the list's key stands for, looked up once instead of once for each story.
  wanted_tag_id uuid := case when list_kind = 'tag' then public.tag_for_name(list_key) end;
  wanted_writer_id uuid := case when list_kind = 'writer'
    then (select profile.id from public.profile_for_handle(list_key) as profile) end;
  -- A key that isn't an author's ID stays null, so the list is empty (list_holds_story()).
  wanted_author_id uuid := case
    when list_kind = 'classic_author'
      and list_key ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}(:[a-z_]+)?$'
    then split_part(list_key, ':', 1)::uuid end;
  -- S1-E5-27: the categories and topics this member picked at sign-up or in Settings.
  picked_category_ids uuid[] := case when list_kind = 'picked' then array(
    select likes.category_id from public.reading_preferences as likes
    where likes.user_id = caller_id and likes.preference_kind = 'read') end;
  picked_tag_ids uuid[] := case when list_kind = 'picked' then array(
    select likes.tag_id from public.reading_preferences as likes
    where likes.user_id = caller_id and likes.preference_kind = 'topic') end;
  -- S1-E5-27: whose library is asked for, or null when there is no such person or they don't let
  -- this reader see it.
  library_owner_id uuid := case when list_kind = 'reader_library' then (
    select owner.id from public.profile_for_handle(list_key) as owner
    where public.library_is_open_to(owner, caller_id)) end;
  -- Rising: a writer whose first story came out after this moment.
  rising_since timestamptz := now() - make_interval(
    days => coalesce(public.setting_value('rising_writer_days') #>> '{}', '90')::integer);
  search_terms tsquery;
  search_pattern text;
  matched_ids uuid[];
  original_ids uuid[];
  -- The only stories to look at, or null for every story; and whether that list is long.
  wanted_ids uuid[] := only_story_ids;
  has_many_wanted boolean;
begin
  -- Step 0 (S1-E5-27): nothing picked (a visitor never has), or no library this reader may see:
  -- the list is empty, and no story has to be read to know it.
  if (list_kind = 'picked' and cardinality(picked_category_ids || picked_tag_ids) = 0)
     or (list_kind = 'reader_library' and library_owner_id is null) then
    return;
  end if;

  -- Step 1: for a search, the stories that answer it, found through the indexes before any rule is
  -- checked (S1-E5-41). From here on the list looks at those stories only.
  if is_search then
    if char_length(public.search_fold(list_key)) < 2 then
      return;
    end if;
    search_terms := public.search_match_query(list_key);
    search_pattern := public.search_like_pattern(list_key);
    matched_ids := array(
      select documents.story_id from public.story_search_documents as documents
      where documents.document @@ search_terms
      union
      select documents.story_id from public.story_search_documents as documents
      where documents.search_text like search_pattern
      union
      -- SEARCH-2d: the stories closest in meaning, found by browse_stories(), answer the search
      -- too; every rule below still decides whether this reader sees them.
      select closest.story_id from unnest(meaning_story_ids) as closest (story_id));
    -- TRANSLATE-1a: a match in any edition finds the story, whichever edition is shown.
    -- The IDs travel as lists and not as joins, so the search stays quick while the database hasn't
    -- counted a big book load yet.
    original_ids := array(
      select coalesce(matched.edition_of_story_id, matched.id)
      from public.stories as matched where matched.id = any (matched_ids));
    matched_ids := array(
      select unnest(matched_ids)
      union
      select unnest(original_ids)
      union
      select related.id from public.stories as related
      where related.edition_of_story_id = any (original_ids));
    wanted_ids := case when only_story_ids is null then matched_ids else array(
      select unnest(matched_ids) intersect select unnest(only_story_ids)) end;
  end if;

  has_many_wanted := coalesce(cardinality(wanted_ids) > 200, false);

  -- Step 2: the list, with each rule as a join or a test on the whole set.
  return query
  select stories.id
  from public.stories
  join public.categories on categories.id = stories.category_id
  where stories.deleted_at is null
    -- SPEED-1 and S1-E5-41: only the stories the caller named or the search found. A few are looked
    -- up through the index. Many are tested while the stories are read once: "is true" keeps a long
    -- list out of the index, where it would be searched again for every story after a big book load.
    and (wanted_ids is null or has_many_wanted or stories.id = any (wanted_ids))
    and (not has_many_wanted or (stories.id = any (wanted_ids)) is true)
    -- At least one published chapter that moderators haven't removed (story_has_readable_chapter()).
    and exists (
      select 1 from public.chapters
      where chapters.story_id = stories.id
        and chapters.status = 'published'
        and chapters.deleted_at is null
        -- TRANSLATE-1a: a translated chapter counts only while its original can be read.
        and (chapters.translation_of_chapter_id is null
             or public.chapter_is_readable(chapters.translation_of_chapter_id))
        and not exists (
          select 1 from public.moderated_items
          where moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id
            and moderated_items.restored_at is null))
    -- The story itself isn't removed or hidden by moderators (is_moderated_away()).
    and not exists (
      select 1 from public.moderated_items
      where moderated_items.item_type = 'story' and moderated_items.item_id = stories.id
        and moderated_items.restored_at is null)
    -- S1-E8-11: a class-only story is in no public list, only on its class's page.
    and (not stories.class_only or stories.user_id = caller_id)
    -- NEW-1: unlisted stories are in no public list, only in libraries (story_listing_allows()).
    -- A public story always passes, so that common case is answered without the function.
    and (stories.visibility = 'public' or public.story_listing_allows(stories, list_kind))
    -- S1-E11-08: a restricted story still opens, but no list promotes it.
    and (list_kind in ('library', 'reader_library', 'writer', 'reading_list')
         or stories.user_id = caller_id
         or not exists (
           select 1 from public.story_restrictions
           -- TRANSLATE-1a: a restriction on the story holds for its other languages too.
           where story_restrictions.story_id in (stories.id, stories.edition_of_story_id)
             and story_restrictions.lifted_at is null))
    -- CLAUDE.md rules 18 and 6: the rating, and blocks, unless it is the caller's own story.
    and (stories.user_id = caller_id
         or (stories.rating = any (allowed_ratings) and not (stories.user_id = any (blocked_ids))))
    -- COUNTRY-1: not in a country where it is hidden, in every list, the Library included; the
    -- writer still sees their own. A story hidden nowhere passes on the first test.
    and (cardinality(stories.hidden_in_countries) = 0
         or stories.user_id = caller_id
         or reader_country is null
         or not (reader_country = any (stories.hidden_in_countries)))
    -- S1-E5-50: nor is the story hidden in every country.
    and (cardinality(stories.hidden_in_countries) < cardinality(public.site_country_codes())
         or not public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id))
    -- GAPS-6: for a reading list, only the stories in it are looked at.
    and (list_kind <> 'reading_list' or stories.id in (
          select entries.story_id from public.reading_list_stories as entries
          where entries.list_id = reading_list_id))
    and (category_slug is null or categories.slug = category_slug)
    and (completion is null or stories.completion_status = completion)
    -- MARKETS-2c: one language or several (the languages someone reads).
    and (wanted_languages is null or stories.language_code = any (wanted_languages))
    -- TRANSLATE-1a: a story in several languages is listed once, in this reader's edition
    -- (handoff, "Shelves and search"). A story in one language is answered by the first line,
    -- through the index, without the function.
    and (list_kind in ('library', 'reader_library', 'reading_list')
         or (stories.edition_of_story_id is null and not exists (
               select 1 from public.stories as editions
               where editions.edition_of_story_id = stories.id and editions.deleted_at is null))
         or stories.id = public.best_edition_id(
              coalesce(stories.edition_of_story_id, stories.id), wanted_languages))
    -- The list's own rule. list_holds_story() is the rule in words; the lists below that can be
    -- long say the same as a join or a test on the whole set (SPEED-1), and pgTAP 565 checks that
    -- both agree. The rest still ask list_holds_story(), after a cheap test where there is one.
    and (
      list_kind in ('updated', 'new', 'popular')
      or (list_kind = 'completed' and stories.completion_status = 'completed')
      or (list_kind = 'classics' and stories.classic_author_id is not null)
      or (list_kind = 'category' and categories.slug = list_key)
      or (list_kind = 'trending' and stories.id in (
            select scored.story_id from public.story_scores as scored where scored.score > 0))
      or (list_kind = 'rising' and stories.user_id in (
            select earlier.user_id from public.stories as earlier
            where earlier.deleted_at is null
            group by earlier.user_id
            having min(earlier.first_published_at) >= rising_since))
      or (list_kind = 'tag' and stories.id in (
            select tagged.story_id from public.story_tags as tagged where tagged.tag_id = wanted_tag_id))
      or (list_kind = 'writer' and stories.user_id = wanted_writer_id)
      or (list_kind = 'following' and stories.user_id in (
            select follows.followed_user_id from public.follows_users as follows
            where follows.user_id = caller_id))
      or (list_kind = 'library' and stories.id in (
            select entries.story_id from public.library_entries as entries
            where entries.user_id = caller_id and entries.shelf::text = list_key))
      or (list_kind = 'classic_author' and stories.classic_author_id = wanted_author_id
          and public.list_holds_story(stories, list_kind, list_key))
      or (list_kind = 'cookbooks' and stories.id in (
            select cookery.story_id from public.chapters as cookery
            where cookery.layout in ('recipe', 'how_to') and cookery.status = 'published'
              and cookery.deleted_at is null)
          and public.list_holds_story(stories, list_kind, list_key))
      or (list_kind = 'shared' and stories.id in (
            select shared.story_id from public.chapter_shares
            join public.chapters as shared on shared.id = chapter_shares.chapter_id
            where chapter_shares.shared_on > (now() at time zone 'Europe/Bucharest')::date - 7)
          and public.list_holds_story(stories, list_kind, list_key))
      or is_search
      -- S1-E5-27: a picked category or a picked topic, tested on the whole set.
      or (list_kind = 'picked' and (
            stories.category_id = any (picked_category_ids)
            or stories.id in (
              select tagged.story_id from public.story_tags as tagged
              where tagged.tag_id = any (picked_tag_ids))))
      -- S1-E5-27: the books on the shelves of a library that is open to this reader.
      or (list_kind = 'reader_library' and stories.id in (
            select entries.story_id from public.library_entries as entries
            where entries.user_id = library_owner_id))
      or (list_kind = 'reading_list'
          and public.list_holds_story(stories, list_kind, list_key)));
end;
$$;

/**
 * classic_author_shows_every_book: whether this reader may open every book of a classic author.
 * Then the page may say the number of works that a person counted by hand.
 * New: no, when one of the books is hidden in every country.
 */
create or replace function public.classic_author_shows_every_book(target_author_id uuid)
returns boolean
language sql stable security definer
set search_path = ''
as $$
  select not exists (
    select 1 from public.stories
    where stories.classic_author_id = target_author_id
      and stories.deleted_at is null and stories.first_published_at is not null
      and (coalesce((select public.viewer_country()), '') = any (stories.hidden_in_countries)
           -- S1-E5-50: a book nobody may read is missing for every reader.
           or public.story_hidden_everywhere(stories.hidden_in_countries, stories.user_id)
           or not public.rating_allows(stories.rating)));
$$;

/**
 * classic_works_count: how many different works the shown books are.
 * New: an edition that is hidden in every country doesn't count.
 */
create or replace function public.classic_works_count(shown_story_ids uuid[])
returns integer
language sql stable security definer
set search_path = ''
as $$
  select coalesce(max(by_language.title_count), 0)::integer
  from (
    select editions.language_code,
      count(distinct public.normalise_tag(editions.title)) as title_count
    from public.stories as shown
    join public.stories as editions
      on editions.id = shown.id
      or editions.id = shown.edition_of_story_id
      or editions.edition_of_story_id = coalesce(shown.edition_of_story_id, shown.id)
    where shown.id = any (shown_story_ids)
      and editions.deleted_at is null and editions.first_published_at is not null
      and not (coalesce((select public.viewer_country()), '') = any (editions.hidden_in_countries))
      -- S1-E5-50: nor is the story hidden in every country.
      and (cardinality(editions.hidden_in_countries) < cardinality(public.site_country_codes())
           or not public.story_hidden_everywhere(editions.hidden_in_countries, editions.user_id))
    group by editions.language_code) as by_language;
$$;

/**
 * classic_author_total_candidates: the number of works of each classic author, for each place.
 * The books come from story_row_entries, which has no book that is hidden in every country.
 * New: the number that a person counted by hand isn't used while such a book is missing.
 */
create or replace function public.classic_author_total_candidates()
returns table(
  author_id uuid,
  country_code text,
  lowest_rating public.story_rating,
  shown_count integer,
  newest_work_at timestamp with time zone)
language sql stable security definer
set search_path = ''
as $$
  -- Step 1: every classic on the site with its writer and its title in a comparable form.
  with books as materialized (
    select stories.classic_author_id as author_id, authors.is_collection, entries.language_code,
      public.normalise_tag(stories.title) as title, entries.rating, entries.hidden_in_countries,
      entries.first_published_at
    from public.story_row_entries as entries
    join public.stories on stories.id = entries.story_id
    join public.classic_authors as authors on authors.id = stories.classic_author_id
    where entries.is_classic
  ),
  -- Step 2: the places that need a line: everywhere, and each country where a book is hidden.
  places as (
    select books.author_id, '' as country_code from books
    union
    select books.author_id, hidden.country_code
    from books cross join lateral unnest(books.hidden_in_countries) as hidden (country_code)
  ),
  -- Step 3: each title once per place and language, under the lowest rating it is open at.
  titles as (
    select places.author_id, places.country_code, books.is_collection, books.language_code,
      books.title, min(books.rating) as rating, count(*) as book_count,
      max(books.first_published_at) as newest_work_at
    from places
    join books on books.author_id = places.author_id
      and not (places.country_code = any (books.hidden_in_countries))
    group by places.author_id, places.country_code, books.is_collection, books.language_code, books.title
  ),
  -- Step 4: the titles of a language in rating order, so the one that completes a page is known.
  numbered as (
    select titles.*, row_number() over (
      partition by titles.author_id, titles.country_code, titles.language_code
      order by titles.rating, titles.title) as place_in_language
    from titles
  ),
  -- Step 5: the line of each writer and place.
  counted as (
    select numbered.author_id, numbered.country_code,
      min(numbered.rating) filter (
        where numbered.place_in_language = public.classic_author_page_minimum()
          and not numbered.is_collection) as lowest_rating,
      case when bool_or(numbered.is_collection) then sum(numbered.book_count)
           else max(numbered.place_in_language) end::integer as shown_count,
      max(numbered.newest_work_at) as newest_work_at
    from numbered
    group by numbered.author_id, numbered.country_code
  ),
  -- Step 6 (S1-E5-33): the writers counted by hand, and the highest rating among their books: from
  -- that rating a reader opens every one of them, so the number a person counted is right.
  counted_by_hand as (
    select authors.id as author_id, authors.works_by_hand, max(books.rating) as highest_rating
    from public.classic_authors as authors
    join books on books.author_id = authors.id
    where authors.works_by_hand is not null and not authors.is_collection
      -- S1-E5-50: a person counted the missing book too.
      and not exists (
        select 1 from public.stories as missing
        where missing.classic_author_id = authors.id and missing.deleted_at is null
          and cardinality(missing.hidden_in_countries) >= cardinality(public.site_country_codes())
          and public.story_hidden_everywhere(missing.hidden_in_countries, missing.user_id))
    group by authors.id
    having count(*) >= public.classic_author_page_minimum()
  )
  -- Step 7: a country where every book is hidden has a line too, so its readers get no link. The
  -- number by hand is only for places where nothing is hidden, which is the line for everywhere.
  select places.author_id, places.country_code,
    least(counted.lowest_rating, by_hand.highest_rating),
    greatest(coalesce(counted.shown_count, 0), by_hand.works_by_hand), counted.newest_work_at
  from places
  left join counted on counted.author_id = places.author_id and counted.country_code = places.country_code
  left join counted_by_hand as by_hand on by_hand.author_id = places.author_id and places.country_code = '';
$$;

/**
 * archive_account_stories: keeps a closed account's stories for the writer, for the archive's years.
 * It asks what staff did, as before, so a story its writer hid in every country is kept too.
 */
create or replace function public.archive_account_stories(
  target_user_id uuid,
  closed_at timestamp with time zone)
returns integer
language plpgsql security definer
set search_path = ''
as $$
declare
  writer_email text;
  keep_years integer := coalesce((public.setting_value('story_archive_years'))::integer, 5);
  archived_count integer;
begin
  -- Step 1: the email the writer is recognised by; without one there is nothing to match later.
  select users.email into writer_email from auth.users where users.id = target_user_id;
  if writer_email is null or writer_email like '%@deleted.invalid' then
    return 0;
  end if;
  -- Step 2: one archive row per story the closing hid, with who the writer was.
  insert into public.story_archives (user_id, email_hash, birth_year, pen_name, handle, title,
    story, delete_after)
  select profiles.id, public.hash_email(writer_email), profiles.birth_year, profiles.pen_name,
    profiles.handle, stories.title, public.archived_story_document(stories.id),
    now() + make_interval(years => keep_years)
  from public.stories
  join public.profiles on profiles.id = stories.user_id
  where stories.user_id = target_user_id
    and stories.deleted_at = closed_at
    and public.moderated_state_of('story', stories.id) is null
    and not public.content_is_held_for_moderation('story', stories.id)
    and not exists (select 1 from public.chapters
                    where chapters.story_id = stories.id
                      and public.content_is_held_for_moderation('chapter', chapters.id));
  get diagnostics archived_count = row_count;
  return archived_count;
end;
$$;

/**
 * require_story_restrictable_by_case: whether staff may restrict the story of a case.
 * It asks what staff did, as before: a story hidden in every country can still be restricted.
 */
create or replace function public.require_story_restrictable_by_case(target public.cases)
returns void
language plpgsql stable security definer
set search_path = ''
as $$
begin
  -- Step 1: only a story can be restricted; a chapter, comment or profile has no such state.
  if target.item_type <> 'story' then
    raise exception 'Only a story can be restricted.' using errcode = 'check_violation';
  end if;
  -- Step 2: a hidden or removed story is already out of sight, so restricting it changes nothing.
  if public.moderated_state_of('story', target.item_id) is not null then
    raise exception 'This story is hidden or removed, so it can''t be restricted.' using errcode = 'check_violation';
  end if;
  -- Step 3: one live restriction at a time (the index story_restrictions_one_live_per_story).
  if public.is_story_restricted(target.item_id) then
    raise exception 'This story is already restricted.' using errcode = 'check_violation';
  end if;
end;
$$;

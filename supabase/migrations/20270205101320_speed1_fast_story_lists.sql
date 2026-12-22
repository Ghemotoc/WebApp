-- SPEED-1, part 1: the story lists and the story page answer quickly with a big library.
--
-- Why (Robert, 22 Dec 2026, 20:50 UTC: "The site is very slow"): with about 19,000 classics in the
-- library, one shelf took 3 to 5 seconds on the live site, the story page read the whole library
-- to find one story by its address, and "writing right now" never answered at all.
--
-- What changes, always with the same answers as before:
--   1. listed_story_ids() is new. It holds every rule of a story list and returns only IDs, so the
--      full rows of 19,000 stories are no longer copied around. It can also be asked about a few
--      stories only (only_story_ids), and then reads just those.
--   2. listed_stories() keeps its shape for its other callers and reads its IDs from there.
--   3. browse_stories() sorts on the few columns it needs, skips the filters nobody picked and counts
--      chapters for the Length filter in one go (that filter alone took over 7 seconds).
--   4. visible_story_by_slug(), more_by_writer() and paired_cards() ask about their few stories
--      instead of the whole library.
--   5. writing_right_now() checks each member once, not once for each chapter of the last 7 days.
--   6. landing_classics_count(), story_rank_place() and story_list_links() stop calling a function
--      for each story in the library.
--   7. chapter_is_readable() makes fewer calls, readable_chapter_ids() answers it for a whole story
--      at once, and a card's chapter count and read total use that (they took most of a shelf's
--      time once the list itself was quick).
--   8. Three chapter indexes carry the columns these reads need, so the chapters themselves (long
--      texts) stay unread.
-- No table, policy or grant for members changes. pgTAP: 572-speed1-fast-story-lists.test.sql.
-- Timing check: scripts/volume/run-volume-check.sh.

-- Step 1: the indexes. Each replaces an index with the same key and filter, so saving a chapter
-- keeps the same number of indexes up to date; the cookbook one is new and small. The new ones are
-- built beside the old ones and swapped in at the end: building one lets people keep reading, while
-- dropping one stops every read of the chapters until the migration ends.

-- Does a story have a published chapter? Answered from the index alone.
create index chapters_published_new_idx on public.chapters (story_id, position)
  include (id, translation_of_chapter_id, own_rating, user_id)
  where status = 'published' and deleted_at is null;
-- Who saved or published a chapter lately (writing_right_now())? The same.
create index chapters_draft_saved_at_new_index on public.chapters (draft_saved_at)
  include (user_id)
  where deleted_at is null and draft_saved_at is not null;
create index chapters_first_published_at_new_index on public.chapters (first_published_at)
  include (user_id)
  where deleted_at is null and first_published_at is not null;
-- Which stories hold a recipe or a how-to (the Cookbooks and guides shelf)?
create index chapters_cookbook_idx on public.chapters (story_id)
  where layout in ('recipe', 'how_to') and status = 'published' and deleted_at is null;

-- Step 2: the rules of a story list, as IDs.

-- The IDs of the stories in one list that this reader may see, after the filters.
-- Inputs: the list's kind and key, the category, completion and language filters (null: any), the
--   stories a search found by meaning, and only_story_ids: null for the whole list, or the only
--   stories to look at (every rule still applies to them).
-- Returns: one row for each story, in no order.
-- Who it allows: nobody calls it directly; the database's own list functions do.
-- plan_cache_mode: each kind of list needs its own plan (one story, one author, everything), so
-- Postgres plans every call for its own inputs.
create or replace function public.listed_story_ids(
  list_kind text, list_key text, category_slug text, completion public.completion_status,
  language text, meaning_story_ids uuid[] default null, only_story_ids uuid[] default null)
returns table (story_id uuid)
language plpgsql
stable
security definer
set search_path to ''
set plan_cache_mode to force_custom_plan
rows 5000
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
  -- Rising: a writer whose first story came out after this moment.
  rising_since timestamptz := now() - make_interval(
    days => coalesce(public.setting_value('rising_writer_days') #>> '{}', '90')::integer);
  search_terms tsquery;
  search_pattern text;
begin
  -- Step 1: for a search, the stories that answer it, found through the two indexes.
  if is_search then
    if char_length(public.search_fold(list_key)) < 2 then
      return;
    end if;
    search_terms := public.search_query(list_key);
    search_pattern := public.search_like_pattern(list_key);
  end if;

  -- Step 2: the list, with each rule as a join or a test on the whole set.
  return query
  select stories.id
  from public.stories
  join public.categories on categories.id = stories.category_id
  where stories.deleted_at is null
    -- SPEED-1: only these stories, when the caller named them.
    and (only_story_ids is null or stories.id = any (only_story_ids))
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
      -- TRANSLATE-1a: a match in any edition finds the story, whichever edition is shown.
      or (is_search and stories.id in (
            select related.id
            from public.story_search_documents as documents
            join public.stories as matched on matched.id = documents.story_id
            join public.stories as related
              on related.id = matched.id
              or related.id = matched.edition_of_story_id
              or related.edition_of_story_id = coalesce(matched.edition_of_story_id, matched.id)
            where documents.document @@ search_terms or documents.search_text like search_pattern
              -- SEARCH-2d: the stories closest in meaning, found by browse_stories(), answer the
              -- search too; every rule above still decides whether this reader sees them.
              or documents.story_id = any (meaning_story_ids)))
      or (list_kind in ('picked', 'reader_library', 'reading_list')
          and public.list_holds_story(stories, list_kind, list_key)));
end;
$$;

comment on function public.listed_story_ids(text, text, text, public.completion_status, text, uuid[], uuid[]) is
  'Internal: the IDs of the stories in a list this reader may see, after the filters; only_story_ids narrows it to a few stories (SPEED-1).';
revoke all on function public.listed_story_ids(text, text, text, public.completion_status, text, uuid[], uuid[]) from public, anon, authenticated;

-- Step 3: the same list with each story's full row, for the callers that need it.
-- Inputs and rules: listed_story_ids(). Returns each story as this reader may see it (a hidden title
-- or cover masked, story_as_shown()).
create or replace function public.listed_stories(
  list_kind text, list_key text, category_slug text, completion public.completion_status,
  language text, meaning_story_ids uuid[] default null)
returns setof public.stories
language sql
stable
security definer
set search_path to ''
as $$
  -- story_as_shown() sits in FROM, so it runs once per story: written as
  -- "(story_as_shown(stories)).*" it ran once per column, about forty times per story.
  select shown.*
  from public.listed_story_ids(list_kind, list_key, category_slug, completion, language,
                               meaning_story_ids) as listed
  join public.stories on stories.id = listed.story_id
  cross join lateral public.story_as_shown(stories) as shown;
$$;

-- Step 4: one page of a list. Only its Step 2 and Step 4 change.

create or replace function public.browse_stories(list_kind text, list_key text DEFAULT NULL::text, category_slug text DEFAULT NULL::text, completion completion_status DEFAULT NULL::completion_status, language text DEFAULT NULL::text, sort_order text DEFAULT NULL::text, page_size integer DEFAULT 21, page_offset integer DEFAULT 0, popular_in text DEFAULT NULL::text, story_rating story_rating DEFAULT NULL::story_rating, story_length text DEFAULT NULL::text, genre_slug text DEFAULT NULL::text, languages_first text DEFAULT NULL::text, highest_rating story_rating DEFAULT NULL::story_rating, left_out_labels story_rating_reason[] DEFAULT NULL::story_rating_reason[], query_meaning text DEFAULT NULL::text, mood_slug text DEFAULT NULL::text)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  wanted_rows integer := least(greatest(coalesce(page_size, 21), 1), 60);
  ordering text := coalesce(sort_order, public.list_default_sort(list_kind));
  total integer;
  page jsonb;
  -- For "relevance": the term as a word query and as a pattern, worked out once.
  search_terms tsquery := case when list_kind = 'search' then public.search_query(list_key) end;
  search_pattern text := case when list_kind = 'search' then public.search_like_pattern(list_key) end;
  -- MARKETS-2d: the country whose ranking orders a popular list, or null for the overall one.
  ranked_country text;
  -- CLASSICS-ORDER: the languages whose stories come first, as a list (null: no such order).
  -- SEARCH-2d: the stories closest in meaning to the search, closest first (null: none asked,
  -- or the semantic_search switch is off).
  meaning_ids uuid[];
  first_languages text[] := case when coalesce(btrim(languages_first), '') <> ''
    then string_to_array(replace(languages_first, ' ', ''), ',') end;
begin
  -- Step 1: check what was asked for.
  if list_kind is null or not public.is_story_list_kind(list_kind) then
    raise exception 'Unknown list.' using errcode = 'invalid_parameter_value';
  end if;
  if list_kind in ('category', 'tag', 'writer', 'search') and coalesce(btrim(list_key), '') = '' then
    raise exception 'This list needs a key.' using errcode = 'invalid_parameter_value';
  end if;
  if ordering not in ('popular', 'updated', 'newest', 'oldest', 'title_az', 'title_za', 'writer', 'relevance', 'shared')
      or (ordering = 'relevance' and list_kind <> 'search')
      or (ordering = 'shared' and list_kind <> 'shared') then
    raise exception 'Unknown sort.' using errcode = 'invalid_parameter_value';
  end if;
  if coalesce(page_offset, 0) < 0 then
    raise exception 'The page can''t start before the first story.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 1a (user story 1.8, board A08): the Length filter knows two answers.
  if story_length is not null and story_length not in ('short', 'long') then
    raise exception 'Unknown length.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 1a (CLASSICS-ORDER): every code first in the list must look like a language code.
  if first_languages is not null and exists (
      select 1 from unnest(first_languages) as code where code !~ '^[a-z]{2,3}(-[A-Z]{2})?$') then
    raise exception 'Unknown language.' using errcode = 'invalid_parameter_value';
  end if;
  -- Step 1b (MARKETS-2d): "Popular in" a country. Only a country on the drop-down's list counts;
  -- one with too few ranked stories falls back to the overall ranking (popular_in is then null
  -- in the answer, so the page can say so).
  if popular_in is not null then
    if not public.is_popular_in_country(popular_in) then
      raise exception 'Unknown country.' using errcode = 'invalid_parameter_value';
    end if;
    if ordering = 'popular' and public.country_has_ranking(popular_in) then
      ranked_country := popular_in;
    end if;
  end if;
  -- Step 1c (SEARCH-2d): with the semantic_search switch on and a query vector from the
  -- /api/search Pages Function, the stories closest in meaning join the search's word matches.
  if list_kind = 'search' and query_meaning is not null
     and public.is_feature_enabled('semantic_search') then
    meaning_ids := public.stories_closest_in_meaning(query_meaning);
  end if;
  -- Step 2: the list once, numbered in the chosen order and counted in the same pass (QA-2a; it
  -- used to be read twice). Only one of the sort lines is switched on (the others are null for
  -- every row); the last two break ties: the newer story, then the address, so pages never
  -- overlap. A story the job hasn't scored yet counts as 0.
  -- User story 1.8 (board A08): the Rating and Length filters narrow the list before it is
  -- numbered, so the total, the pages and the order all agree.
  with list_rows as materialized (
    -- SPEED-1: only the columns the order and the filters need, straight from the story; the title
    -- as this reader may see it, because two orders and the search score read it. Worked out first
    -- ("materialized"), so the filters below look at this list's stories, never at every story.
    select rows_of_list.id, rows_of_list.user_id, rows_of_list.slug, rows_of_list.language_code,
      rows_of_list.edition_of_story_id, rows_of_list.first_published_at,
      rows_of_list.last_chapter_published_at, rows_of_list.rating, rows_of_list.rating_reasons,
      rows_of_list.genre_slugs, rows_of_list.mood_slugs,
      case when rows_of_list.title_hidden_at is null then rows_of_list.title
        else (select shown.title from public.story_as_shown(rows_of_list) as shown) end as title
    from public.listed_story_ids(list_kind, list_key, category_slug, completion, language,
                                 meaning_ids) as listed_ids
    join public.stories as rows_of_list on rows_of_list.id = listed_ids.story_id
  ),
  listed as (
    select listed_rows.* from list_rows as listed_rows
    -- SPEED-1: story_matches_list_filters() with the rating and the length as tests on the whole
    -- list. Under 10 readable chapters is short, 10 or more is long (board A08). The list has
    -- already checked the story, so only the chapter's own rules are left (readable_chapter_ids()).
    where (story_rating is null or listed_rows.rating = story_rating)
      and (story_length is null or (story_length = 'short') = (10 > (
        select count(*) from public.chapters
        where chapters.story_id = listed_rows.id
          and chapters.status = 'published' and chapters.deleted_at is null
          and not exists (
            select 1 from public.moderated_items
            where moderated_items.item_type = 'chapter' and moderated_items.item_id = chapters.id
              and moderated_items.restored_at is null)
          and (chapters.translation_of_chapter_id is null
               or public.chapter_is_readable(chapters.translation_of_chapter_id))
          and (chapters.own_rating is null or chapters.user_id = (select auth.uid())
               or public.visitor_may_open_rating(chapters.own_rating)))))
      -- S1-E3-01 (Robert, 26 Nov 2026): one genre, through the GIN index on genre_slugs.
      and (genre_slug is null or listed_rows.genre_slugs @> array[genre_slug])
      -- MOODS-2 (Robert, 17 Dec 2026): one mood, through the GIN index on mood_slugs.
      and (mood_slug is null or listed_rows.mood_slugs @> array[mood_slug])
      -- User story 1.5 (board A05): a rating no higher than the one picked, and none of the labels
      -- the reader leaves out.
      and ((highest_rating is null and coalesce(cardinality(left_out_labels), 0) = 0)
           or public.story_passes_reader_choices(listed_rows.rating, listed_rows.rating_reasons,
                                                 highest_rating, left_out_labels))
  ),
  -- Step 2a: a search's word score, read from the kept search row instead of building it again
  -- for every story, and (SEARCH-2d) whether the words matched at all.
  scored as (
    select listed.*,
      case when ordering = 'relevance' then
        (case when public.search_fold(listed.title) like search_pattern then 2 else 0 end)
        + ts_rank(coalesce(documents.document, ''::tsvector), search_terms) end as word_score,
      case when ordering = 'relevance' and meaning_ids is not null then
        documents.document @@ search_terms or documents.search_text like search_pattern
        end as is_word_match
    from listed
    left join public.story_search_documents as documents
      on ordering = 'relevance' and documents.story_id = listed.id
  ),
  -- Step 2b (SEARCH-2d): each word match's place among the word matches, best first.
  placed as (
    select scored.*,
      case when scored.is_word_match then
        rank() over (partition by scored.is_word_match order by scored.word_score desc) end
        as word_place
    from scored
  ),
  numbered as (
    select listed.id, count(*) over () as list_total, row_number() over (order by
        -- CLASSICS-ORDER (Robert, 27 Nov 2026, 20:33 UTC): stories in the reader's languages
        -- first, then every other language, each part in the list's own order.
        case when first_languages is not null then listed.language_code = any(first_languages) end desc,
        -- Relevance, as story_search_rank(): 2 for the term inside the title, plus the word rank
        -- (word_score, worked out in "scored"). SEARCH-2d: with stories found by meaning, the two
        -- orders are fused by Reciprocal Rank Fusion: 1 / (60 + place among the word matches)
        -- plus 1 / (60 + place among the meaning matches), 60 being the usual constant.
        case when ordering = 'relevance' and meaning_ids is null then listed.word_score end desc,
        case when ordering = 'relevance' and meaning_ids is not null then
          coalesce(1.0 / (60 + listed.word_place), 0)
          + coalesce(1.0 / (60 + coalesce(array_position(meaning_ids, listed.id),
                                          array_position(meaning_ids, listed.edition_of_story_id))), 0)
          end desc,
        -- IDEAS-1e: "Most shared this week", by the last 7 days' chapter shares.
        case when ordering = 'shared' then public.story_shares_this_week(listed.id) end desc,
        -- MARKETS-2d: the country's own ranking first; a story with fewer than 5 readers there
        -- isn't ranked in it and follows, in the overall order.
        case when ranked_country is not null then coalesce(country_scores.score, -1) end desc,
        case when ordering in ('popular', 'relevance') then coalesce(scores.score, 0) end desc,
        case when ordering = 'updated' then listed.last_chapter_published_at end desc nulls last,
        case when ordering = 'newest' then listed.first_published_at end desc nulls last,
        case when ordering = 'oldest' then listed.first_published_at end asc nulls last,
        case when ordering = 'title_az' then listed.title collate "ro-x-icu" end asc,
        case when ordering = 'title_za' then listed.title collate "ro-x-icu" end desc,
        case when ordering = 'writer'
          then public.display_name(profiles.handle, profiles.pen_name) collate "ro-x-icu" end asc,
        listed.first_published_at desc nulls last,
        listed.slug) as position
    from placed as listed
    join public.profiles on profiles.id = listed.user_id
    left join public.story_scores as scores on scores.story_id = listed.id
    left join public.story_country_scores as country_scores
      on ranked_country is not null and country_scores.story_id = listed.id
      and country_scores.country_code = ranked_country
  ),
  -- Step 3: the page's cards. The total comes from any row; an empty list or a page past the end
  -- counts again below.
  page_rows as (
    select numbered.id, numbered.position, numbered.list_total from numbered
    order by numbered.position
    limit wanted_rows offset coalesce(page_offset, 0)
  )
  -- User story 1.8 (board A08): a search row also says how many reads the story has, the same
  -- public total its story page shows (story_read_total(), BOOKS-B2); other lists don't need it,
  -- so they don't pay for it.
  select coalesce(jsonb_agg(public.story_card_json(page_rows.id)
                            || public.story_list_row_extras(list_kind, page_rows.id)
                            order by page_rows.position), '[]'::jsonb),
         max(page_rows.list_total)
    into page, total
  from page_rows;
  -- Step 4: no rows means no total either. On the first page the list is empty; on a page past the
  -- end (rare) the first page is asked for the total (SPEED-1: it used to repeat every filter).
  if total is null and coalesce(page_offset, 0) = 0 then
    total := 0;
  elsif total is null then
    total := (public.browse_stories(list_kind, list_key, category_slug, completion, language,
      sort_order, 1, 0, popular_in, story_rating, story_length, genre_slug, languages_first,
      highest_rating, left_out_labels, query_meaning, mood_slug) ->> 'total')::integer;
  end if;
  return jsonb_build_object('total', total, 'stories', page, 'popular_in', ranked_country);
end;
$$;


-- Step 5: a story the caller may find in a list, by its address.
create or replace function public.visible_story_by_slug(story_slug text)
returns TABLE(story_id uuid, writer_id uuid)
language sql
stable
security definer
set search_path to ''
as $$
  -- SPEED-1: the one story with this address, then the list's rules for that story alone.
  select stories.id, stories.user_id
  from public.stories
  join public.listed_story_ids('popular', null, null, null, null, null,
         array(select addressed.id from public.stories as addressed where addressed.slug = story_slug))
    as listed on listed.story_id = stories.id
  where stories.slug = story_slug;
$$;


-- Step 6: the "More by" row of a story page.
create or replace function public.more_by_writer(story_slug text)
returns jsonb
language sql
stable
security definer
set search_path to ''
as $$
  -- Step 1: the story the row sits beside, only when the caller may see it, with its real author
  -- (null for a writer's own story).
  with shown_beside as (
    select visible.story_id, visible.writer_id, stories.classic_author_id
    from public.visible_story_by_slug(story_slug) as visible
    join public.stories on stories.id = visible.story_id
  ),
  -- Step 2: the other stories with the same byline (SPEED-1: found through the author's or the
  -- writer's index, so the rest of the library stays unread).
  same_byline as (
    -- A classic: the same real author, whichever account published it.
    select other_story.id
    from shown_beside
    join public.stories as other_story on other_story.classic_author_id = shown_beside.classic_author_id
    where other_story.id <> shown_beside.story_id
    union all
    -- A writer's own story: the same writer's own stories, never a classic.
    select other_story.id
    from shown_beside
    join public.stories as other_story on other_story.user_id = shown_beside.writer_id
    where shown_beside.classic_author_id is null and other_story.classic_author_id is null
      and other_story.id <> shown_beside.story_id
  ),
  -- Step 2b: those the caller may see, most popular first.
  others as (
    select stories.id, coalesce(scores.score, 0) as score, stories.first_published_at
    from public.listed_story_ids('popular', null, null, null, null, null,
           array(select same_byline.id from same_byline)) as listed
    join public.stories on stories.id = listed.story_id
    left join public.story_scores as scores on scores.story_id = stories.id
    order by score desc, stories.first_published_at desc nulls last
    limit public.suggestion_row_size()
  )
  -- Step 3: the cards, in the same order.
  select jsonb_build_object('stories', coalesce(
    (select jsonb_agg(public.story_card_json(others.id) order by others.score desc,
                      others.first_published_at desc nulls last) from others), '[]'::jsonb));
$$;


-- Step 7: the stories read together with one story ("Stories like this", the end of a story).
create or replace function public.paired_cards(source_story_id uuid, left_out uuid[])
returns jsonb
language sql
stable
security definer
set search_path to ''
as $$
  with paired as (
    select listed.story_id as id, pairs.readers, coalesce(scores.score, 0) as score
    from public.story_pairs as pairs
    -- SPEED-1: the list's rules for this story's pairs alone.
    join public.listed_story_ids('popular', null, null, null, null, null,
           array(select own_pairs.paired_story_id from public.story_pairs as own_pairs
                 where own_pairs.story_id = source_story_id)) as listed
      on listed.story_id = pairs.paired_story_id
    left join public.story_scores as scores on scores.story_id = listed.story_id
    where pairs.story_id = source_story_id
      and not (listed.story_id = any (coalesce(left_out, '{}'::uuid[])))
    order by pairs.readers desc, score desc
    limit public.suggestion_row_size()
  )
  select coalesce(jsonb_agg(public.story_card_json(paired.id) order by paired.readers desc, paired.score desc),
                  '[]'::jsonb)
  from paired;
$$;


-- Step 8: who is writing now.
create or replace function public.writing_right_now()
returns jsonb
language sql
stable
security definer
set search_path to ''
as $$
  with
  -- Step 1: members who saved a chapter draft or published a chapter in the last 7 days, latest
  -- each (Robert, 12 Dec 2026). Two reads, each on its own index. Staff, the classics account and
  -- suspended or banned members never count.
  activity as (
    select chapters.user_id, chapters.draft_saved_at as written_at
    from public.chapters
    where chapters.deleted_at is null
      and chapters.draft_saved_at >= now() - interval '7 days'
    union all
    select chapters.user_id, chapters.first_published_at as written_at
    from public.chapters
    where chapters.deleted_at is null
      and chapters.first_published_at >= now() - interval '7 days'
  ),
  -- SPEED-1: worked out first and kept ("materialized"), so the checks in `writers` run once for
  -- each member. Without it Postgres ran them for every chapter of the week.
  recent as materialized (
    select activity.user_id, max(activity.written_at) as saved_at
    from activity
    where (select feature_flags.is_enabled from public.feature_flags
           where feature_flags.key = 'writing_now_row')
    group by activity.user_id
  ),
  writers as (
    select recent.user_id, recent.saved_at
    from recent
    join public.profiles on profiles.id = recent.user_id and profiles.deleted_at is null
    where not public.is_staff_account(recent.user_id)
      and not public.is_classics_account(recent.user_id)
      and (public.active_sanction(recent.user_id, 'suspension')).id is null
      and (public.active_sanction(recent.user_id, 'ban')).id is null
  ),
  -- Step 2: the faces: adults with a profile open to everyone and the switch on, never between
  -- people who block each other.
  faces as (
    select profiles.handle, coalesce(nullif(btrim(profiles.pen_name), ''), profiles.handle) as display_name,
      writers.saved_at
    from writers
    join public.profiles on profiles.id = writers.user_id
    where public.profile_is_searchable(writers.user_id)
      and public.shows_in_writing_now_of(writers.user_id)
      and not public.is_blocked_with(writers.user_id)
    order by writers.saved_at desc, profiles.handle
    limit 6
  )
  select jsonb_build_object(
    'count', (select count(*) from writers),
    'faces', coalesce((select jsonb_agg(jsonb_build_object('handle', faces.handle,
                                                           'display_name', faces.display_name)
                                        order by faces.saved_at desc, faces.handle)
                       from faces), '[]'::jsonb));
$$;


-- Step 9: the number of classics on the landing pages.
create or replace function public.landing_classics_count()
returns bigint
language sql
stable
security definer
set search_path to ''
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
        and moderated_items.restored_at is null);
$$;


-- Step 10: a story's place in its category.
create or replace function public.story_rank_place(story_slug text)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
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
        and moderated_items.restored_at is null);
  if place > public.ranking_setting('ranking_place_show_up_to', 100) then
    return null;
  end if;
  return jsonb_build_object('place', place,
    'category_slug', (select categories.slug from public.categories where categories.id = story.category_id));
end;
$$;


-- Step 11: the list pages a story page links to.
create or replace function public.story_list_links(story_slug text)
returns TABLE(category_slug text, genre_slug text, mood_slug text)
language plpgsql
stable
security definer
set search_path to ''
as $$
declare
  story_form text;
  story_genre text;
  story_moods text[];
begin
  -- Step 1: the story's form, first genre open to every age and moods, only for a story search engines may list.
  select categories.slug,
         (select genres.slug from unnest(stories.genre_slugs) with ordinality as picked (slug, place)
          join public.genres on genres.slug = picked.slug and genres.minimum_rating = 'all_ages'
          order by picked.place limit 1),
         coalesce(stories.mood_slugs, '{}')
  into story_form, story_genre, story_moods
  from public.stories
  join public.categories on categories.id = stories.category_id
  where stories.slug = story_slug
    and public.story_is_searchable(stories.id)
  order by stories.created_at
  limit 1;
  if story_form is null then return; end if;

  -- Step 2: the candidates in the page's order, each kept only where its page is listed.
  return query
  with candidates (place, category_slug, genre_slug, mood_slug) as (
    select picked.place, story_form, null::text, picked.slug
    from unnest(story_moods) with ordinality as picked (slug, place)
    union all
    select 10, story_form, story_genre, null::text where story_genre is not null
    union all
    select 11, story_form, story_genre, story_moods[1]
    where story_genre is not null and cardinality(story_moods) >= 1
  )
  select candidates.category_slug, candidates.genre_slug, candidates.mood_slug
  from candidates
  -- SPEED-1: a page is listed when its address names real filters and at least one searchable story
  -- fits them (saved_search_head()). This story fits its own form, genre and moods and Step 1 found
  -- it searchable, so only the address is left to check.
  where exists (select 1 from public.saved_search_parts(
          concat_ws('/', candidates.category_slug, candidates.genre_slug, candidates.mood_slug)))
  order by candidates.place;
end;
$$;


-- Step 12: may this reader read a chapter? The same rule, with fewer function calls for the common
-- case (a public story nobody moderated): this runs for each chapter on every card and story page.
create or replace function public.chapter_is_readable(chapter_id uuid)
returns boolean
language sql
stable
security definer
set search_path to ''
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
      and (chapters.own_rating is null
           or chapters.user_id = (select auth.uid())
           or public.visitor_may_open_rating(chapters.own_rating))
  );
$$;

-- The same rule for every chapter of one story at once: the story is checked once and its chapters
-- are read from chapters_published_idx. pgTAP 565 checks that it agrees with chapter_is_readable().
-- Inputs: the story's ID. Returns: the IDs of the chapters this caller may read, in no order.
-- Who it allows: nobody calls it directly; the card and read-total functions below do.
create or replace function public.readable_chapter_ids(target_story_id uuid)
returns table (chapter_id uuid)
language sql
stable
security definer
set search_path to ''
rows 12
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
         or chapters.user_id = (select auth.uid())
         or public.visitor_may_open_rating(chapters.own_rating));
$$;

comment on function public.readable_chapter_ids(uuid) is
  'Internal: the chapters of one story this caller may read, the rule of chapter_is_readable() (SPEED-1).';
revoke all on function public.readable_chapter_ids(uuid) from public, anon, authenticated;


-- Step 13: a story's card and its read total, counting chapters that way.
create or replace function public.story_card_json(target_story_id uuid)
returns jsonb
language sql
stable
security definer
set search_path to ''
as $$
  select jsonb_build_object(
    'id', stories.id,
    'slug', stories.slug,
    'title', stories.title,
    'blurb', stories.blurb,
    'writer', jsonb_build_object(
      'handle', profiles.handle,
      'display_name', public.story_writer_name(stories.id, profiles.handle, profiles.pen_name),
      'classic_author', public.story_classic_author(stories.id),
      -- IDEAS-3a: the writer's rank for the card's pill, when the reader may see it.
      'rank', public.story_card_writer_rank(profiles, stories.id)),
    'category_slug', categories.slug,
    'language_code', stories.language_code,
    'completion_status', stories.completion_status,
    'rating', stories.rating,
    'cover', jsonb_build_object('kind', stories.cover_kind, 'design', stories.cover_design,
      'background', stories.cover_background, 'accent', stories.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', stories.cover_style, 'title_font', stories.cover_title_font),
    'chapter_count', (select count(*) from public.readable_chapter_ids(target_story_id)),
    'last_chapter_published_at', stories.last_chapter_published_at,
    -- GAPS-15: the "In the app only" cover label, only once the apps exist.
    'app_only', public.story_app_only_applies(stories.is_app_only),
    -- TRANSLATE-1a: a story in one language is answered by the index alone.
    'languages', case
      when raw.edition_of_story_id is null and not exists (
        select 1 from public.stories as editions
        where editions.edition_of_story_id = raw.id and editions.deleted_at is null) then '[]'::jsonb
      else public.story_editions_json(raw) end)
  -- S1-E11-08: the story as the caller may see it (a hidden title or cover masked). In FROM, so
  -- story_as_shown() runs once, not once per column ("(story_as_shown(raw)).*", QA-2a).
  from public.stories as raw
  cross join lateral public.story_as_shown(raw) as stories
  join public.profiles on profiles.id = stories.user_id
  join public.categories on categories.id = stories.category_id
  where raw.id = target_story_id;
$$;

-- A story has a few languages, not the 1,000 rows Postgres expects of a function by default,
-- so it looks up each chapter's reads instead of reading the whole table.
alter function public.story_family_ids(uuid) rows 2;

create or replace function public.story_read_total(target_story_id uuid)
returns integer
language sql
stable
security definer
set search_path to ''
as $$
  select coalesce(sum(chapter_reads.total), 0)::integer
  -- SPEED-1: every language of the story, then its readable chapters, then their daily totals.
  from public.story_family_ids(target_story_id) as family(story_id)
  cross join lateral public.readable_chapter_ids(family.story_id) as readable
  join public.chapter_reads on chapter_reads.chapter_id = readable.chapter_id;
$$;

-- browse_stories() was the only caller of this one and now does both tests itself.
drop function public.story_matches_list_filters(uuid, public.story_rating, public.story_rating, text);

-- Step 14: swap the new indexes in, under the old names (see Step 1 for why this comes last).
drop index public.chapters_published_idx;
alter index public.chapters_published_new_idx rename to chapters_published_idx;
drop index public.chapters_draft_saved_at_index;
alter index public.chapters_draft_saved_at_new_index rename to chapters_draft_saved_at_index;
drop index public.chapters_first_published_at_index;
alter index public.chapters_first_published_at_new_index rename to chapters_first_published_at_index;

/*
 * Migration: a row of stories may be 50 long (S1-E20-05, 1 Jan 2027).
 *
 * Why: a book shows once on Read and Home. The page leaves out of a lower row the books that the
 * rows above it show, so a lower row needs more books to choose from: 50 fill a row of 20 in every
 * language where there are enough books (counted on the live site on 1 Jan 2027: 40 and 45 left
 * Fiction short). Only a row of 21 had the quick way of S1-E5-26; a longer one went through the
 * whole library.
 *
 * What it does:
 *   1. is_kept_story_row() says yes to a row of 21 and to a row of 50, from the first story on.
 *   2. kept_story_row() gets the wanted number. It still checks 60 stories live for this reader,
 *      and reads the list the long way only when fewer than 21 of them are open.
 *   3. browse_stories() passes the number on.
 * What it does not change: who sees which story. Ages, blocks, countries and removed stories are
 * checked by listed_story_ids() at the moment of reading, as before, in a row of any length.
 * It changes functions that read and no table, so it can go live while books are loading.
 * Tested in: supabase/tests/database/698-quick-story-rows.test.sql.
 */

/* ---------- 1. Which rows are quick ---------- */

/*
 * is_kept_story_row(): whether a request can be answered from the kept lines.
 *
 * Inputs: the list, how many stories are asked for and from where.
 * Returns: true for the first 21 stories (what a row asks for: one more than it shows) or the first
 *   50 (a lower row on Read or Home, S1-E20-05) of a list that is the same for everyone, while the
 *   lines are at most an hour old and there are 2,000 of them or more. A See all page asks for 20
 *   at a time and always reads the stories themselves. The two sizes are also in
 *   src/lib/storyListQuestion.ts.
 * Errors: none.
 * Flow: browse_stories() step 1d.
 */
create or replace function public.is_kept_story_row(list_kind text, page_size integer, page_offset integer)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select list_kind in ('updated', 'new', 'popular', 'trending', 'completed', 'classics', 'category')
    and page_size in (21, 50) and coalesce(page_offset, 0) = 0
    and exists (select 1 from public.story_row_refreshes
                where story_row_refreshes.refreshed_at > now() - interval '1 hour'
                  and story_row_refreshes.line_count >= 2000);
$$;

/* ---------- 2. Reading a row ---------- */

-- It gets one more input, so the old one goes; only browse_stories() calls it (below).
drop function public.kept_story_row(text, text, text, public.completion_status, text, text[], text);

/*
 * kept_story_row(): one row for this reader, from the kept lines.
 *
 * Inputs: the list with its key, category, status and language filter, the languages that come
 *   first (null for none), the country whose ranking orders a popular list (null for the overall
 *   one) and how many stories are wanted (21 or 50); all checked by browse_stories() already.
 * Returns: {total, stories, popular_in}, as browse_stories() answers, with the wanted number of
 *   stories or the few less that are open; or null when fewer than 21 of the first 60 stories are
 *   still open to this reader and there are more, so the caller reads the list the long way.
 * The total: a work whose best edition for this member is private or restricted can still count as
 *   one. It never shows, and the number says nothing about which story it is.
 * Errors: none.
 * Flow: browse_stories() step 1d; it calls listed_story_ids() and story_card_json().
 */
create function public.kept_story_row(list_kind text, list_key text,
  wanted_category_slug text, wanted_completion public.completion_status, language text,
  first_languages text[], ranked_country text, wanted_rows integer)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
-- One plan per question: the lists differ too much to share one.
set plan_cache_mode = 'force_custom_plan'
as $$
declare
  -- The fewest stories a row is happy with, and how many are checked to find the row's stories:
  -- some may have just been hidden.
  enough_rows constant integer := 21;
  checked_rows constant integer := 60;
  caller_id uuid := (select auth.uid());
  -- The reader's own rules, asked once, exactly as listed_story_ids() asks them (CLAUDE.md rules 6
  -- and 18; COUNTRY-1).
  allowed_ratings public.story_rating[] := array(
    select rating from unnest(enum_range(null::public.story_rating)) as rating
    where public.rating_allows(rating));
  blocked_ids uuid[] := array(
    select blocks.blocked_user_id from public.blocks where blocks.user_id = caller_id
    union
    select blocks.user_id from public.blocks where blocks.blocked_user_id = caller_id);
  reader_country text := public.viewer_country();
  wanted_languages text[] := case when language is not null then string_to_array(language, ',') end;
  -- For a story in several languages: the order best_edition_id() picks an edition in.
  shown_language text := public.page_language();
  reader_languages text[] := (
    select coalesce(profiles.reading_languages, array[profiles.locale, 'en'])
    from public.profiles where profiles.id = caller_id);
  ordering text := public.list_default_sort(list_kind);
  candidate_ids uuid[];
  open_ids uuid[];
  kept_total integer;
  cards jsonb;
begin
  -- Step 1: the lines of this list that this reader may open, counted, and the first 60 in order.
  with in_language as (
    select entries.* from public.story_row_entries as entries
    where wanted_languages is null or entries.language_code = any (wanted_languages)
  ),
  -- TRANSLATE-1a: a story in several languages counts once, in this reader's edition.
  one_edition as (
    select in_language.* from in_language where not in_language.has_other_editions
    union all
    (select distinct on (in_language.first_edition_id) in_language.* from in_language
     where in_language.has_other_editions
     order by in_language.first_edition_id,
       (in_language.language_code = shown_language) desc nulls last,
       array_position(reader_languages, in_language.language_code) asc nulls last,
       (in_language.story_id = in_language.first_edition_id) desc,
       in_language.story_created_at)
  ),
  in_list as (
    select one_edition.* from one_edition
    -- The reader's rules: the rating, blocks and the country; their own stories always count.
    where (one_edition.writer_user_id = caller_id
           or (one_edition.rating = any (allowed_ratings)
               and not (one_edition.writer_user_id = any (blocked_ids))
               and (reader_country is null
                    or not (reader_country = any (one_edition.hidden_in_countries)))))
      -- The list's own rule, as in listed_story_ids().
      and (list_kind <> 'completed' or one_edition.completion_status = 'completed')
      and (list_kind <> 'classics' or one_edition.is_classic)
      and (list_kind <> 'trending' or one_edition.score > 0)
      and (list_kind <> 'category' or one_edition.category_slug = list_key)
      and (wanted_category_slug is null or one_edition.category_slug = wanted_category_slug)
      and (wanted_completion is null or one_edition.completion_status = wanted_completion)
  ),
  first_ones as (
    -- The same order as browse_stories() step 2, for the orders a row can have.
    select in_list.story_id, count(*) over () as list_total, row_number() over (order by
      case when first_languages is not null then in_list.language_code = any (first_languages) end desc,
      case when ranked_country is not null then coalesce(country_scores.score, -1) end desc,
      case when ordering = 'popular' then in_list.score end desc,
      case when ordering = 'updated' then in_list.last_chapter_published_at end desc nulls last,
      in_list.first_published_at desc nulls last,
      in_list.slug) as position
    from in_list
    left join public.story_country_scores as country_scores
      on ranked_country is not null and country_scores.story_id = in_list.story_id
      and country_scores.country_code = ranked_country
    order by position
    limit checked_rows
  )
  select coalesce(array_agg(first_ones.story_id order by first_ones.position), '{}'),
         coalesce(max(first_ones.list_total), 0)
    into candidate_ids, kept_total
  from first_ones;

  -- Step 2: the live check. The lines may be 10 minutes old, so listed_story_ids() is asked now,
  -- for this reader, which of these stories the list holds. Only what it answers is shown.
  open_ids := array(
    select listed.story_id
    from public.listed_story_ids(list_kind, list_key, wanted_category_slug, wanted_completion,
                                 language, null, candidate_ids) as listed
    order by array_position(candidate_ids, listed.story_id));

  -- Step 3: too many of the 60 have gone and more stories follow: the long way answers. A row that
  -- asked for 50 and finds 45 is given those 45: a few hidden books must not make every row slow.
  if cardinality(open_ids) < enough_rows and kept_total > cardinality(candidate_ids) then
    return null;
  end if;

  -- Step 4: the cards, and the total without the stories the live check left out.
  select coalesce(jsonb_agg(public.story_card_json(shown.story_id)
                            || public.story_list_row_extras(list_kind, shown.story_id)
                            order by shown.place), '[]'::jsonb)
    into cards
  from unnest(open_ids[1:wanted_rows]) with ordinality as shown (story_id, place);
  return jsonb_build_object(
    'total', kept_total - cardinality(candidate_ids) + cardinality(open_ids),
    'stories', cards, 'popular_in', ranked_country);
end;
$$;

comment on function public.kept_story_row(text, text, text, public.completion_status, text, text[], text, integer) is
  'Internal: a row of 21 or 50 stories from story_row_entries, each one checked live for this reader (S1-E5-26, S1-E20-05).';
revoke execute on function public.kept_story_row(text, text, text, public.completion_status, text, text[], text, integer)
  from public, anon, authenticated;

/* ---------- 3. browse_stories() passes the number on ---------- */

/*
 * browse_stories(): as in S1-E5-26; step 1d also says how many stories are wanted (S1-E20-05).
 * Inputs, answer and errors are the same as before.
 */
create or replace function public.browse_stories(
  list_kind text,
  list_key text default null,
  category_slug text default null,
  completion public.completion_status default null,
  language text default null,
  sort_order text default null,
  page_size integer default 21,
  page_offset integer default 0,
  popular_in text default null,
  story_rating public.story_rating default null,
  story_length text default null,
  genre_slug text default null,
  languages_first text default null,
  highest_rating public.story_rating default null,
  left_out_labels public.story_rating_reason[] default null,
  query_meaning text default null,
  mood_slug text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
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
  -- Step 1d (S1-E5-26): a row on Home or Read, with no filter or sort of the reader's own, comes
  -- from the lines kept for it, each story checked live. No answer means: read the list below.
  if num_nonnulls(sort_order, story_rating, story_length, genre_slug, mood_slug, highest_rating,
                  nullif(left_out_labels, '{}')) = 0
     and public.is_kept_story_row(list_kind, page_size, page_offset) then
    page := public.kept_story_row(list_kind, list_key, category_slug, completion, language,
                                  first_languages, ranked_country, page_size);
    if page is not null then
      return page;
    end if;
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
          and (chapters.own_rating is null
               or public.own_rated_chapter_opens(chapters.own_rating, chapters.user_id)))))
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

/*
 * Migration: a search for a short or common word always answers (S1-E5-59, 2 Jan 2027).
 *
 * Why: "ma" and "the" fit about 15,000 stories. browse_stories() worked out a relevance score for
 * every one of them (the title without accents and the word rank), which could run past the time
 * the database allows a visitor, so the search showed an error.
 *
 * What changes: when more than 500 stories fit, only 500 of them, with exact titles and the matches
 * by meaning, are scored. The 500 are picked by title first (the search as whole words in it, then
 * inside it), then by popularity (story_scores): most classics have no popularity yet, so popularity
 * alone would pick them by address. The rest follow in the same order.
 * The total and every page stay. A story whose title is exactly the search now comes first.
 * With 500 matches or fewer the order is as before, apart from the exact title.
 *
 * What it adds: nothing. One function replaced; who may see a story is decided as before, by
 * listed_story_ids(). No table, column, policy or grant. Who runs it: Supabase's GitHub
 * integration when main changes. Who calls the function: the Search page and every story list
 * (src/features/discovery/api/storyLists.ts). Guarded by
 * supabase/tests/database/770-common-word-search.test.sql.
 */

create or replace function "public"."browse_stories"("list_kind" "text", "list_key" "text" DEFAULT NULL::"text", "category_slug" "text" DEFAULT NULL::"text", "completion" "public"."completion_status" DEFAULT NULL::"public"."completion_status", "language" "text" DEFAULT NULL::"text", "sort_order" "text" DEFAULT NULL::"text", "page_size" integer DEFAULT 21, "page_offset" integer DEFAULT 0, "popular_in" "text" DEFAULT NULL::"text", "story_rating" "public"."story_rating" DEFAULT NULL::"public"."story_rating", "story_length" "text" DEFAULT NULL::"text", "genre_slug" "text" DEFAULT NULL::"text", "languages_first" "text" DEFAULT NULL::"text", "highest_rating" "public"."story_rating" DEFAULT NULL::"public"."story_rating", "left_out_labels" "public"."story_rating_reason"[] DEFAULT NULL::"public"."story_rating_reason"[], "query_meaning" "text" DEFAULT NULL::"text", "mood_slug" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $_$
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
  -- S1-E5-59: a word can fit thousands of stories ("ma", "the"). Only this many, the most popular,
  -- are scored by relevance; reading every title and word list is what ran past the time limit.
  scored_limit constant integer := 500;
  -- S1-E5-59: stories whose title is exactly the search. They are always scored and come first.
  -- Found through the index stories_folded_title. A title hidden by moderators doesn't count, so
  -- the order never gives it away.
  exact_title_ids uuid[] := case when list_kind = 'search' then array(
    select stories.id from public.stories
    where stories.deleted_at is null and stories.title_hidden_at is null
      and public.search_fold(stories.title) = public.search_fold(list_key)) end;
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
  -- Step 2a (S1-E5-59): a search by relevance numbers its matches by the popularity kept in
  -- story_scores, the reader's languages first. No title or word list is read for this.
  ranked as (
    select listed.*,
      case when ordering = 'relevance' then row_number() over (order by
        case when first_languages is not null then listed.language_code = any(first_languages) end desc,
        -- Almost every classic still has popularity 0, so the title decides first: the search as
        -- whole words in the title, then inside it. The kept search text starts with the title
        -- without accents, so nothing is folded here.
        case when ' ' || left(words.search_text, char_length(listed.title) + 3) || ' '
                  like '% ' || btrim(search_pattern, '%') || ' %' then 2
             when left(words.search_text, char_length(listed.title) + 3) like search_pattern then 1
             else 0 end desc,
        coalesce(popularity.score, 0) desc, listed.slug) end as popular_place
    from listed
    left join public.story_search_documents as words
      on ordering = 'relevance' and words.story_id = listed.id
    left join public.story_scores as popularity
      on ordering = 'relevance' and popularity.story_id = listed.id
  ),
  -- Step 2a: a search's word score, read from the kept search row instead of building it again
  -- for every story, and (SEARCH-2d) whether the words matched at all. Only the first 500 by
  -- title and popularity, the exact titles and the stories found by meaning get one (S1-E5-59); the others
  -- follow them in the same order.
  scored as (
    select ranked.*,
      case when wanted.is_scored then
        (case when public.search_fold(ranked.title) like search_pattern then 2 else 0 end)
        + ts_rank(coalesce(documents.document, ''::tsvector), search_terms) end as word_score,
      case when wanted.is_scored and meaning_ids is not null then
        documents.document @@ search_terms or documents.search_text like search_pattern
        end as is_word_match
    from ranked
    cross join lateral (select ordering = 'relevance'
      and (ranked.popular_place <= scored_limit or ranked.id = any (exact_title_ids)
           or ranked.id = any (meaning_ids)
           or ranked.edition_of_story_id = any (meaning_ids)) is true as is_scored) as wanted
    left join public.story_search_documents as documents
      on wanted.is_scored and documents.story_id = ranked.id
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
        -- S1-E5-59: a story whose title is exactly the search comes first.
        case when ordering = 'relevance' then listed.id = any (exact_title_ids) end desc,
        -- Relevance, as story_search_rank(): 2 for the term inside the title, plus the word rank
        -- (word_score, worked out in "scored"). SEARCH-2d: with stories found by meaning, the two
        -- orders are fused by Reciprocal Rank Fusion: 1 / (60 + place among the word matches)
        -- plus 1 / (60 + place among the meaning matches), 60 being the usual constant.
        case when ordering = 'relevance' and meaning_ids is null then listed.word_score end desc nulls last,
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
$_$;

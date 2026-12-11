-- SEARCH-2d: meaning-based search, switched off (doc "Search: smart search with typo fixes and
-- meaning", tabs Stories and Build; approved as recommended by Robert on 10 Dec 2026, 10:16 UTC;
-- he confirmed Cloudflare Workers AI on 10 Dec 2026, 21:37 UTC).
--
-- "a lonely lighthouse keeper" finds a story about a man who tends a light on an island, in any
-- language, even when no word matches. Each story's title, blurb and genres become a list of 1,024
-- numbers (a vector, model bge-m3 on Cloudflare Workers AI) that sits beside its search row; the
-- words typed become one too, and the stories whose vectors are closest answer the search with the
-- word matches, fused by Reciprocal Rank Fusion. Nothing changes until the semantic_search switch
-- is on, and staff switch it on only after the Privacy notice names Workers AI (Privacy 1.0).
--   story_search_documents.meaning   the story's vector (halfvec, half the room of a vector)
--   meaning_stale                    true when the story's words changed since the vector was made
--   stories_closest_in_meaning()     the 40 closest stories to a query vector (internal)
--   listed_stories(…, meaning_story_ids), browse_stories(…, query_meaning)
--                                    the search takes them in; every rule of listed_stories()
--                                    (ratings, blocks, moderation, countries) still decides
--   meaning_worker_claim() / meaning_worker_save() / run_meaning_worker()
--                                    every 10 minutes the database asks the /api/embed-stories
--                                    Pages Function to renew stale vectors (Vault secrets
--                                    meaning_worker_url and meaning_worker_key; nothing runs while
--                                    they are unset, as locally and in CI, or while the switch is
--                                    off)
-- What people type is never stored: the query vector is made by the /api/search Pages Function
-- and passed straight to browse_stories(). Published story text only is sent to Workers AI.
-- Tests: 495-search-meaning.test.sql.

/* ---------- 1. The vectors ---------- */

-- pgvector, for the vector columns and the closest-first index (Supabase ships it).
create extension if not exists vector with schema extensions;

alter table public.story_search_documents
  add column meaning extensions.halfvec(1024),
  add column meaning_stale boolean not null default true;

comment on column public.story_search_documents.meaning is
  'The story''s title, blurb and genres as a bge-m3 vector, for meaning-based search; null until the worker makes it (SEARCH-2d).';
comment on column public.story_search_documents.meaning_stale is
  'True when the story''s words changed since its meaning vector was made (SEARCH-2d).';

-- Closest first by cosine distance, the measure bge-m3 is trained for.
create index story_search_documents_meaning_index
  on public.story_search_documents
  using hnsw (meaning extensions.halfvec_cosine_ops)
  where meaning is not null;

-- The worker reads the stale rows, oldest change first.
create index story_search_documents_meaning_stale_index
  on public.story_search_documents (updated_at)
  where meaning_stale;

/**
 * story_meaning_mark_stale: before a search row changes, marks its vector stale when the words
 * changed (a new title or blurb), so the worker renews it within 10 minutes.
 * Trigger on story_search_documents. Returns: the row.
 */
create or replace function public.story_meaning_mark_stale()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.search_text is distinct from old.search_text then
    new.meaning_stale := true;
  end if;
  return new;
end;
$$;

comment on function public.story_meaning_mark_stale() is
  'Internal: marks a story''s meaning vector stale when its search words change (SEARCH-2d).';
revoke all on function public.story_meaning_mark_stale() from public;

create trigger story_meaning_stale_on_change
  before update of search_text on public.story_search_documents
  for each row execute function public.story_meaning_mark_stale();

/**
 * story_meaning_text: the words of one story that become its meaning vector: the title (unless
 * staff hid it), the blurb and the genres' English names, at most 2,000 characters.
 * Inputs: target_story_id. Returns: the text, or null for a story that is gone.
 * Errors: none. Where it fits: meaning_worker_claim() and meaning_worker_save().
 * Why these words: they say what a story is about and are public on its page; chapter text is
 * never sent.
 */
create or replace function public.story_meaning_text(target_story_id uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select left(concat_ws('. ',
           case when stories.title_hidden_at is null then stories.title end,
           nullif(btrim(stories.blurb), ''),
           (select string_agg(genres.name_en, ', ' order by genres.name_en)
            from public.genres where genres.slug = any (stories.genre_slugs))), 2000)
  from public.stories
  where stories.id = target_story_id and stories.deleted_at is null;
$$;

comment on function public.story_meaning_text(uuid) is
  'Internal: a story''s title, blurb and genres, the words its meaning vector is made from (SEARCH-2d).';
revoke all on function public.story_meaning_text(uuid) from public;

/* ---------- 2. The switch ---------- */

insert into public.feature_flags (key, is_enabled, is_public, description)
values
  ('semantic_search', false, true,
   'While on, search also finds stories by meaning (Cloudflare Workers AI). Switch on only once the Privacy notice names Workers AI (SEARCH-2d).')
on conflict (key) do nothing;

/* ---------- 3. Searching by meaning ---------- */

/**
 * stories_closest_in_meaning: the stories whose vectors are closest to a query vector.
 * Inputs: query_meaning (the vector as text, "[0.01,-0.2,…]", 1,024 numbers, as the /api/search
 * Pages Function returns it). Returns: up to 40 story IDs, closest first, only those with a cosine
 * distance of 0.55 or less (a looser match is noise, not meaning).
 * Errors: invalid_parameter_value when the text isn't a vector of 1,024 numbers.
 * Where it fits: browse_stories() step 1c; listed_stories() then applies every reading rule, so
 * a story found here is shown only to a reader who may see it.
 */
create or replace function public.stories_closest_in_meaning(query_meaning text)
returns uuid[]
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  query_vector extensions.halfvec(1024);
begin
  -- Step 1: read the vector; anything else is refused.
  begin
    query_vector := query_meaning::extensions.halfvec(1024);
  exception when others then
    raise exception 'Unknown meaning.' using errcode = 'invalid_parameter_value';
  end;
  -- Step 2: the closest stories through the index, closest first.
  return array(
    select closest.story_id
    from (
      select documents.story_id,
             documents.meaning operator(extensions.<=>) query_vector as distance
      from public.story_search_documents as documents
      where documents.meaning is not null
      order by documents.meaning operator(extensions.<=>) query_vector
      limit 40
    ) as closest
    where closest.distance <= 0.55
    order by closest.distance);
end;
$$;

comment on function public.stories_closest_in_meaning(text) is
  'Internal: the 40 stories closest in meaning to a query vector, within a cosine distance of 0.55 (SEARCH-2d).';
revoke all on function public.stories_closest_in_meaning(text) from public;

-- The list rules take the meaning matches in: listed_stories() gains a last argument, so it is
-- made again (every caller passes five arguments and keeps working).
drop function public.listed_stories(text, text, text, public.completion_status, text);

/**
 * listed_stories: the stories in a list this reader may see, after the filters.
 * Unchanged from 20270205100416 except the last argument: meaning_story_ids, the stories
 * browse_stories() found by meaning (SEARCH-2d), which answer a search as the word matches do.
 * Inputs: list_kind, list_key, category_slug, completion, language, meaning_story_ids (null: none).
 * Returns: the stories, as story_as_shown() shows them. Errors: none.
 * Where it fits: browse_stories() and every function that lists stories.
 */
create function public.listed_stories(
  list_kind text, list_key text, category_slug text, completion public.completion_status,
  language text, meaning_story_ids uuid[] default null
)
returns setof public.stories
language plpgsql
stable
security definer
set search_path = ''
as $_$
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
  -- story_as_shown() sits in FROM, so it runs once per story: written as
  -- "(story_as_shown(stories)).*" it ran once per column, about forty times per story.
  return query
  select shown.*
  from public.stories
  join public.categories on categories.id = stories.category_id
  cross join lateral public.story_as_shown(stories) as shown
  where stories.deleted_at is null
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
    -- The list's own rule: the three open lists hold every story; search uses the indexes; the
    -- rest ask list_holds_story().
    and (
      list_kind in ('updated', 'new', 'popular')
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
      or (list_kind not in ('updated', 'new', 'popular', 'search')
          and public.list_holds_story(stories, list_kind, list_key)));
end;
$_$;

comment on function public.listed_stories(text, text, text, public.completion_status, text) is
  'Internal: the stories in a list this reader may see, after the filters (S1-E5-01, GAPS-6, COUNTRY-1).';

-- Step 6: the writer's profile and the featured picks, which read stories themselves.

/**
 * profile_story_cards: a writer's stories as cards on their profile (unchanged but for COUNTRY-1).
 *
 * Inputs: the writer and whether the caller is that writer. Returns: a JSON array of cards.
 * Where it fits: the profile functions (S1-E5-05).
 */
create or replace function public.profile_story_cards(writer_id uuid, is_owner boolean)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
      'id', stories.id,
      'slug', stories.slug,
      'title', stories.title,
      'blurb', stories.blurb,
      'category_slug', categories.slug,
      'completion_status', stories.completion_status,
      'rating', stories.rating,
      'cover', jsonb_build_object('kind', stories.cover_kind, 'design', stories.cover_design,
        'background', stories.cover_background, 'accent', stories.cover_accent,
        -- CALM-4: how the cover is drawn and the title's font.
        'style', stories.cover_style, 'title_font', stories.cover_title_font),
      -- QA-2a: only published, undeleted chapters can be readable; saying so lets Postgres use
      -- chapters_published_idx.
      'chapter_count', (select count(*) from public.chapters
        where chapters.story_id = raw.id
          and chapters.status = 'published' and chapters.deleted_at is null
          and public.chapter_is_readable(chapters.id)),
      'last_chapter_published_at', stories.last_chapter_published_at
    ) order by stories.last_chapter_published_at desc nulls last, stories.title), '[]'::jsonb)
  -- S1-E11-08: each story as the caller may see it (a hidden title or cover masked).
  from public.stories as raw
  cross join lateral (select (public.story_as_shown(raw)).*) as stories
  join public.categories on categories.id = stories.category_id
  where raw.user_id = writer_id
    and raw.deleted_at is null
    and public.story_has_readable_chapter(raw.id)
    and not public.is_moderated_away('story', raw.id)
    and (is_owner or public.rating_allows(raw.rating))
    -- S1-E8-11: a class-only story isn't on the writer's public profile.
    and (is_owner or not raw.class_only)
    -- NEW-1: unlisted and private stories aren't on the writer's public profile.
    and (is_owner or raw.visibility = 'public')
    -- COUNTRY-1: nor a story hidden in the reader's country.
    and not public.story_hidden_here(raw.hidden_in_countries, raw.user_id);
$$;

comment on function public.listed_stories(text, text, text, public.completion_status, text, uuid[]) is
  'Internal: the stories in a list this reader may see, after the filters; a search also takes the stories found by meaning (S1-E5-01, GAPS-6, COUNTRY-1, SEARCH-2d).';
revoke all on function public.listed_stories(text, text, text, public.completion_status, text, uuid[]) from public;

drop function public.browse_stories(text, text, text, public.completion_status, text, text, integer, integer, text, public.story_rating, text, text, text, public.story_rating, public.story_rating_reason[]);

/**
 * browse_stories: one page of a story list with its total, in the reader's sort.
 * Unchanged from 20270205100903 except for SEARCH-2d: a last argument, query_meaning (the search
 *   as a vector, from the /api/search Pages Function). With the semantic_search switch on, the
 *   stories closest in meaning join the word matches and "Best match" fuses the two orders by
 *   Reciprocal Rank Fusion. Without it, or with the switch off, nothing changes.
 * Input: as in 20270205100903, plus query_meaning (null: words only).
 * Returns: { total, stories: [story cards, a search's with their reads], popular_in }.
 * Errors: invalid_parameter_value for an unknown list, sort, country, length, language code or
 *   meaning, a missing key or a negative offset.
 * Where it fits: every story list of the app (Discover rows, See all pages, category, tag and
 *   writer pages, search results).
 */
create function public.browse_stories(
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
  query_meaning text default null
)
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
  -- Step 2: the list once, numbered in the chosen order and counted in the same pass (QA-2a; it
  -- used to be read twice). Only one of the sort lines is switched on (the others are null for
  -- every row); the last two break ties: the newer story, then the address, so pages never
  -- overlap. A story the job hasn't scored yet counts as 0.
  -- User story 1.8 (board A08): the Rating and Length filters narrow the list before it is
  -- numbered, so the total, the pages and the order all agree.
  with listed as (
    select listed_rows.* from public.listed_stories(list_kind, list_key, category_slug, completion, language,
                                              meaning_ids) as listed_rows
    where public.story_matches_list_filters(listed_rows.id, listed_rows.rating, story_rating, story_length)
      -- S1-E3-01 (Robert, 26 Nov 2026): one genre, through the GIN index on genre_slugs.
      and (genre_slug is null or listed_rows.genre_slugs @> array[genre_slug])
      -- User story 1.5 (board A05): a rating no higher than the one picked, and none of the labels
      -- the reader leaves out.
      and public.story_passes_reader_choices(listed_rows.rating, listed_rows.rating_reasons,
                                             highest_rating, left_out_labels)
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
  -- Step 4: a page past the end has no rows to carry the total, so count it (rare).
  if total is null then
    select count(*) into total
    from public.listed_stories(list_kind, list_key, category_slug, completion, language,
                                              meaning_ids) as listed_rows
    where public.story_matches_list_filters(listed_rows.id, listed_rows.rating, story_rating, story_length)
      and (genre_slug is null or listed_rows.genre_slugs @> array[genre_slug])
      and public.story_passes_reader_choices(listed_rows.rating, listed_rows.rating_reasons,
                                             highest_rating, left_out_labels);
  end if;
  return jsonb_build_object('total', total, 'stories', page, 'popular_in', ranked_country);
end;
$$;

comment on function public.browse_stories(text, text, text, public.completion_status, text, text, integer, integer, text, public.story_rating, text, text, text, public.story_rating, public.story_rating_reason[], text) is
  'One page of a story list (Discover shelves, category, tag and See all pages, search) with its total, in the reader''s sort; popular by default, optionally by one country''s ranking, one rating or ratings up to one, one length, one genre and without some labels, optionally with some languages first, two- or three-letter codes, and for a search the stories closest in meaning (S1-E5-01, S1-E5-02, S1-E5-03, MARKETS-2d, user stories 1.5 and 1.8, S1-E3-01, CLASSICS-ORDER, RTL-2, SEARCH-2d).';
revoke all on function public.browse_stories(text, text, text, public.completion_status, text, text, integer, integer, text, public.story_rating, text, text, text, public.story_rating, public.story_rating_reason[], text) from public;
grant execute on function public.browse_stories(text, text, text, public.completion_status, text, text, integer, integer, text, public.story_rating, text, text, text, public.story_rating, public.story_rating_reason[], text) to anon, authenticated;

/* ---------- 4. Renewing the vectors ---------- */

/**
 * meaning_worker_key_matches: true when the key is the Vault secret meaning_worker_key (the same
 * value as MEANING_WORKER_KEY on Cloudflare); always false while the secret isn't set.
 * Internal: meaning_worker_claim() and meaning_worker_save().
 */
create or replace function public.meaning_worker_key_matches(worker_key text)
returns boolean
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  secret text;
begin
  select decrypted_secret into secret from vault.decrypted_secrets where name = 'meaning_worker_key';
  return secret is not null and secret <> '' and worker_key is not null and worker_key = secret;
end;
$$;

comment on function public.meaning_worker_key_matches(text) is
  'Internal: checks the meaning worker''s key against the Vault secret meaning_worker_key (SEARCH-2d).';
revoke all on function public.meaning_worker_key_matches(text) from public, anon, authenticated;

/**
 * meaning_worker_claim: the stories whose meaning vectors are due, with the words to turn into
 * vectors. First it drops the vectors of stories that are gone or removed by moderators, so they
 * are never found by meaning again.
 * Inputs: worker_key (the Vault secret meaning_worker_key); batch_size (1 to 50, default 20).
 * Returns: [{ "story_id", "text", "version" }, …], oldest change first; version is a fingerprint
 * of the text, so a vector made from words that changed meanwhile isn't saved.
 * Errors: insufficient_privilege for a wrong key. Where it fits: the /api/embed-stories Pages
 * Function, every 10 minutes while semantic_search is on.
 */
create or replace function public.meaning_worker_claim(worker_key text, batch_size integer default 20)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  due jsonb;
begin
  -- Step 1: only the worker, with the shared key.
  if not public.meaning_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: a story deleted or removed by moderators loses its vector at once.
  update public.story_search_documents as documents
  set meaning = null, meaning_stale = false
  where documents.meaning is not null
    and (not exists (select 1 from public.stories
                     where stories.id = documents.story_id and stories.deleted_at is null)
         or public.is_moderated_away('story', documents.story_id));
  -- Step 3: the stale rows, oldest change first, with their words.
  select coalesce(jsonb_agg(jsonb_build_object(
           'story_id', due_rows.story_id, 'text', due_rows.words, 'version', md5(due_rows.words))
           order by due_rows.updated_at), '[]'::jsonb)
    into due
  from (
    select documents.story_id, documents.updated_at,
           public.story_meaning_text(documents.story_id) as words
    from public.story_search_documents as documents
    where documents.meaning_stale
      and not public.is_moderated_away('story', documents.story_id)
    order by documents.updated_at
    limit least(greatest(coalesce(batch_size, 20), 1), 50)
  ) as due_rows
  where coalesce(btrim(due_rows.words), '') <> '';
  return due;
end;
$$;

comment on function public.meaning_worker_claim(text, integer) is
  'The stories whose meaning vectors are due, with their words, for the meaning worker only (SEARCH-2d).';
revoke all on function public.meaning_worker_claim(text, integer) from public;
grant execute on function public.meaning_worker_claim(text, integer) to anon, authenticated;

/**
 * meaning_worker_save: stores the vectors the worker made.
 * Inputs: worker_key; items: [{ "story_id", "version", "meaning": [1,024 numbers] }, …].
 * Returns: how many vectors were saved. A vector whose version no longer matches the story's
 * words is skipped (the row stays stale for the next run).
 * Errors: insufficient_privilege for a wrong key; invalid_parameter_value for a vector that isn't
 * 1,024 numbers. Where it fits: the /api/embed-stories Pages Function, after Workers AI answers.
 */
create or replace function public.meaning_worker_save(worker_key text, items jsonb)
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  item jsonb;
  vector_value extensions.halfvec(1024);
  saved integer := 0;
  row_count integer;
begin
  -- Step 1: only the worker, with the shared key.
  if not public.meaning_worker_key_matches(worker_key) then
    raise exception 'Not allowed.' using errcode = 'insufficient_privilege';
  end if;
  -- Step 2: each vector, only while the story's words are still the ones it was made from.
  for item in select value from jsonb_array_elements(coalesce(items, '[]'::jsonb)) loop
    begin
      vector_value := (item -> 'meaning')::text::extensions.halfvec(1024);
    exception when others then
      raise exception 'Unknown meaning.' using errcode = 'invalid_parameter_value';
    end;
    update public.story_search_documents as documents
    set meaning = vector_value, meaning_stale = false
    where documents.story_id = (item ->> 'story_id')::uuid
      and md5(coalesce(public.story_meaning_text(documents.story_id), '')) = item ->> 'version';
    get diagnostics row_count = row_count;
    saved := saved + row_count;
  end loop;
  return saved;
end;
$$;

comment on function public.meaning_worker_save(text, jsonb) is
  'Stores the meaning vectors the worker made, skipping any whose story words changed meanwhile (SEARCH-2d).';
revoke all on function public.meaning_worker_save(text, jsonb) from public;
grant execute on function public.meaning_worker_save(text, jsonb) to anon, authenticated;

/**
 * run_meaning_worker: asks the /api/embed-stories Pages Function to renew stale vectors, through
 * pg_net, with the Vault secrets meaning_worker_url and meaning_worker_key. Does nothing while
 * either secret is unset (locally and in CI), while semantic_search is off, or when no vector is
 * due. Returns: true when the call was sent. Internal: pg_cron, every 10 minutes (the story's
 * "a blurb edit is searchable by meaning within 10 minutes").
 */
create or replace function public.run_meaning_worker()
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  worker_url text;
  worker_key text;
begin
  select decrypted_secret into worker_url from vault.decrypted_secrets where name = 'meaning_worker_url';
  select decrypted_secret into worker_key from vault.decrypted_secrets where name = 'meaning_worker_key';
  if coalesce(worker_url, '') = '' or coalesce(worker_key, '') = ''
     or not public.is_feature_enabled('semantic_search')
     or not exists (select 1 from public.story_search_documents where meaning_stale) then
    return false;
  end if;
  perform net.http_post(
    url := worker_url,
    headers := jsonb_build_object('Authorization', 'Bearer ' || worker_key, 'Content-Type', 'application/json'),
    body := '{}'::jsonb);
  return true;
end;
$$;

comment on function public.run_meaning_worker() is
  'Internal: calls the meaning worker through pg_net when vectors are due and semantic_search is on (SEARCH-2d); pg_cron every 10 minutes.';
revoke all on function public.run_meaning_worker() from public, anon, authenticated;

-- Naming the job makes this safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('run-meaning-worker', '*/10 * * * *', 'select public.run_meaning_worker()');

/*
 * Migration: search answers sooner (bug fix S1-E5-41, 28 Dec 2026).
 *
 * Why: one search asks the database for the filters in the words, the stories, the writers and the
 * languages. With 22,000 stories each question read much more than it needed, and took one to two
 * seconds.
 *
 * What changes, always with the same answers as before:
 *   1. english_spellings() looks once for any word with two spellings before it tries each of the 60.
 *      understand_search() asks it about every genre name, which was most of its time.
 *   2. search_match_query() is new and internal: a search as a word query with each word form once.
 *      search_query() names the same form up to 28 times, once for each dictionary, and the
 *      database then guessed that nearly every story matches and read them all.
 *   3. listed_story_ids() finds a search's matches first, through the indexes, and then checks the
 *      rules on those stories only.
 *   4. understand_search() looks for a story with exactly the typed title through a new index.
 *   5. search_writers() finds the names first and then counts those writers' stories only.
 *   6. story_languages_written_in() needs one readable story for each language, so it tries a few
 *      from the rows kept for Home (story_row_entries, S1-E5-26) and reads all of a language's
 *      stories only when none of those opens for this reader.
 * Every rule about who may see a story is as it was: listed_story_ids() still decides, live.
 *
 * What it adds: one index on stories. No table, column, trigger, policy or grant for members.
 * Who runs it: Supabase's GitHub integration when main changes. Who reads the result: the Search page
 * (src/features/search) and the language filters (writtenLanguages.ts).
 * Guarded by supabase/tests/database/717-quick-search.test.sql.
 */

/* ---------- 1. Words with two English spellings, quickly ---------- */

/**
 * english_spellings: a folded text in both English spellings, as in S1-E18-19. Few texts hold such
 * a word, so one look for any of them comes first (step 1).
 *
 * Inputs: a search term, a tag or a genre name, already in lower case without accents.
 * Returns: the text as it came first, then its American and British spelling when they differ from
 *   it. A text without such a word comes back alone. Errors: none.
 * Where it fits: search_query_parts(), search_filter_words() (every genre name) and the tags.
 */
create or replace function public.english_spellings(folded_text text)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  american_text text := folded_text;
  british_text text := folded_text;
  pair record;
  spellings text[] := array[folded_text];
begin
  -- Step 1 (S1-E5-41): no word starts with any of the pairs, so there is nothing to change.
  if folded_text !~ (select '\m(' || string_agg(pairs.british || '|' || pairs.american, '|') || ')'
                     from public.english_spelling_pairs() as pairs) then
    return spellings;
  end if;
  -- Step 2: each word that starts with a known pair, in one spelling and in the other. A "d" or
  -- "r" right after it makes another word ("programmer", "centred"), which stays; an "m" or a "u"
  -- means the word is British already ("programme", "catalogue").
  for pair in select * from public.english_spelling_pairs() loop
    american_text := regexp_replace(american_text, '\m' || pair.british || '(?![dr])', pair.american, 'g');
    british_text := regexp_replace(british_text, '\m' || pair.american || '(?![drmu])', pair.british, 'g');
  end loop;
  -- Step 3: only the spellings that add something.
  if american_text <> folded_text then
    spellings := spellings || american_text;
  end if;
  if british_text <> folded_text then
    spellings := spellings || british_text;
  end if;
  return spellings;
end;
$$;

/* ---------- 2. A search's word query, each word form once ---------- */

/**
 * search_query_parts: a search term read by every dictionary, one query for each.
 *
 * Inputs: the term as typed. Returns: the queries, in a fixed order, repeats included.
 * Errors: none. Where it fits: search_query() joins them all, search_match_query() each one once.
 */
create or replace function public.search_query_parts(term text)
returns tsquery[]
language plpgsql immutable
set search_path = ''
as $$
declare
  -- S1-E18-19: the term as typed, then its American and British spelling when they differ, so
  -- "color" also finds a story that says "colour".
  spellings text[] := public.english_spellings(public.search_fold(term));
  spelling text;
  parts tsquery[] := array[websearch_to_tsquery('pg_catalog.simple', spellings[1])];
  dictionary regconfig;
begin
  -- Step 1: Romanian and English first, as before, then every other dictionary. A word that is
  -- a stop word in one language simply adds nothing for it.
  foreach dictionary in array array[
    'pg_catalog.romanian', 'pg_catalog.english', 'pg_catalog.arabic', 'pg_catalog.armenian',
    'pg_catalog.basque', 'pg_catalog.catalan', 'pg_catalog.danish', 'pg_catalog.dutch',
    'pg_catalog.finnish', 'pg_catalog.french', 'pg_catalog.german', 'pg_catalog.greek',
    'pg_catalog.hindi', 'pg_catalog.hungarian', 'pg_catalog.indonesian', 'pg_catalog.irish',
    'pg_catalog.italian', 'pg_catalog.lithuanian', 'pg_catalog.nepali', 'pg_catalog.norwegian',
    'pg_catalog.portuguese', 'pg_catalog.russian', 'pg_catalog.serbian', 'pg_catalog.spanish',
    'pg_catalog.swedish', 'pg_catalog.tamil', 'pg_catalog.turkish', 'pg_catalog.yiddish'
  ]::regconfig[] loop
    parts := parts || websearch_to_tsquery(dictionary, spellings[1]);
  end loop;
  -- Step 2 (S1-E18-19): another English spelling only needs the plain and the English word forms.
  foreach spelling in array spellings[2:] loop
    parts := parts || websearch_to_tsquery('pg_catalog.simple', spelling)
      || websearch_to_tsquery('pg_catalog.english', spelling);
  end loop;
  return parts;
end;
$$;
comment on function public.search_query_parts(text) is
  'Internal: a search term read by every dictionary, one query for each (S1-E5-41).';
revoke all on function public.search_query_parts(text) from public, anon, authenticated;

/**
 * search_query: a search term as one word query, as in S1-E18-19. The order of search results reads
 * it (ts_rank() in browse_stories()), so it stays exactly as it was, repeats included.
 *
 * Inputs: the term as typed. Returns: the query. Errors: none.
 */
create or replace function public.search_query(term text)
returns tsquery
language plpgsql
immutable
set search_path = ''
as $$
declare
  combined tsquery;
  part tsquery;
begin
  foreach part in array public.search_query_parts(term) loop
    combined := coalesce(combined || part, part);
  end loop;
  return combined;
end;
$$;

/**
 * search_match_query: which stories a search term matches, as search_query(), with each word form
 * once. It matches the same stories; only the database's guess of how many becomes right, so it
 * uses the index instead of reading every story's words.
 *
 * Inputs: the term as typed. Returns: the query. Errors: none.
 * Where it fits: listed_story_ids(), for a search.
 */
create or replace function public.search_match_query(term text)
returns tsquery
language plpgsql
immutable
set search_path = ''
as $$
declare
  combined tsquery;
  part tsquery;
  seen tsquery[] := '{}';
begin
  foreach part in array public.search_query_parts(term) loop
    if not (part = any (seen)) then
      combined := coalesce(combined || part, part);
      seen := seen || part;
    end if;
  end loop;
  return combined;
end;
$$;

comment on function public.search_match_query(text) is
  'Internal: a search term as a word query with each word form once, to find the matches (S1-E5-41).';
revoke all on function public.search_match_query(text) from public, anon, authenticated;

/* ---------- 3. A search's matches first, then the rules ---------- */

/**
 * listed_story_ids(): as in S1-E5-27; a search now finds its matches first (step 1).
 *
 * Inputs: the list's kind and key, the category, completion and language filters (null: any), the
 *   stories a search found by meaning, and only_story_ids: null for the whole list, or the only
 *   stories to look at (every rule still applies to them).
 * Returns: one row for each story in the list that this reader may see, in no order.
 * Errors: none of its own.
 * Who it allows: nobody calls it directly; the database's own list functions do.
 * plan_cache_mode: each kind of list needs its own plan, so Postgres plans every call.
 */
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

/* ---------- 4. A story with exactly the typed title ---------- */

-- The titles as search compares them, so one exact title is found without reading every story.
-- Read by understand_search().
create index stories_folded_title on public.stories (public.search_fold(title))
  where deleted_at is null;

/**
 * understand_search: as in SEARCH-2c; the exact title is now looked up first (step 2).
 * Inputs: term (the search as typed). Returns: { "parts": [{ "kind", "text", "value" }, …] } in
 * the order typed, where kind is 'words' (searched as typed), 'filler' (a joining word), 'genre',
 * 'category', 'language', 'completion', 'length' or 'rating' (value: the slug, code, status,
 * length or rating) and text is the words as typed; or null when no filter is read, the search is
 * over 12 words, or the whole search is the title of a story the reader may see (a title match
 * wins: "Fantasy in French" stays a title search when a story has that title).
 * Errors: none. Where it fits: the Search page (useSearchUnderstanding()) asks it once per search
 * and applies the filters it names.
 */
create or replace function public.understand_search(term text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  typed_words text[];
  folded_words text[];
  word_place integer := 1;
  found_kind text;
  found_value text;
  found_count integer;
  taken_kinds text[] := '{}';
  parts jsonb := '[]'::jsonb;
  found_phrases jsonb;
  same_title_ids uuid[];
begin
  -- Step 1: nothing to read, or too long to be a request in plain words.
  if term is null or char_length(public.search_fold(term)) < 2 then
    return null;
  end if;
  typed_words := regexp_split_to_array(btrim(term), '\s+');
  if cardinality(typed_words) > 12 then
    return null;
  end if;
  -- Step 2: a title match wins: a story the reader may see that has exactly these words as its
  -- title is what they are looking for.
  -- S1-E5-41: the stories with that title first, through their index, then the reader's rules on
  -- those few. A title hidden by moderators shows its marker, so story_as_shown() has the last word.
  same_title_ids := array(
    select stories.id from public.stories
    where stories.deleted_at is null
      and public.search_fold(stories.title) = public.search_fold(term));
  if cardinality(same_title_ids) > 0 and exists (
    select 1
    from public.listed_story_ids('search', term, null, null, null, null, same_title_ids) as listed
    join public.stories on stories.id = listed.story_id
    cross join lateral public.story_as_shown(stories) as shown
    where public.search_fold(shown.title) = public.search_fold(term)
  ) then
    return null;
  end if;
  -- Step 3: each word folded the way search compares words.
  select array_agg(public.search_fold(typed.word) order by typed.place)
    into folded_words
  from unnest(typed_words) with ordinality as typed (word, place);
  -- Step 4: every phrase search understands, found in one pass.
  select coalesce(jsonb_agg(to_jsonb(phrase_found)), '[]'::jsonb)
    into found_phrases
  from public.search_filter_phrases_in(folded_words) as phrase_found;
  -- Step 5: word by word, the longest phrase of a kind not read yet, or the word itself. At the
  -- same length a genre wins over a category, a language, a status, a length and a rating
  -- ("science fiction" is a genre before "fiction" is a category); "young adult fantasy" is one
  -- genre, not the genre "Young adult" and a word.
  while word_place <= cardinality(typed_words) loop
    found_kind := null;
    select phrase.kind, phrase.filter_value, phrase.word_count
      into found_kind, found_value, found_count
    from jsonb_to_recordset(found_phrases)
      as phrase (start_at integer, word_count integer, kind text, filter_value text)
    where phrase.start_at = word_place
      and not (phrase.kind = any (taken_kinds))
    order by phrase.word_count desc,
             array_position(
               array['genre', 'category', 'language', 'completion', 'length', 'rating', 'filler'],
               phrase.kind)
    limit 1;
    if found_kind is null then
      parts := parts || jsonb_build_array(jsonb_build_object(
        'kind', 'words', 'text', typed_words[word_place], 'value', null));
      word_place := word_place + 1;
    else
      parts := parts || jsonb_build_array(jsonb_build_object(
        'kind', found_kind,
        'text', array_to_string(typed_words[word_place : word_place + found_count - 1], ' '),
        'value', found_value));
      -- One filter of each kind: a second genre word stays a word to search for.
      if found_kind <> 'filler' then
        taken_kinds := taken_kinds || found_kind;
      end if;
      word_place := word_place + found_count;
    end if;
  end loop;
  -- Step 6: only joining words and plain words: nothing understood, so the search stays as typed.
  if cardinality(taken_kinds) = 0 then
    return null;
  end if;
  return jsonb_build_object('parts', parts);
end;
$$;

/* ---------- 5. The names first, then those writers' stories ---------- */

/**
 * search_writers: writers whose username or pen name answers a search or is a close spelling of
 * it, as in SEARCH-2a. Names that contain the term come first.
 * Inputs: term, page_size (1 to 60), page_offset. Returns: { total, writers: [...] }, only writers
 * with a story this reader may see, and how many of theirs the reader may see.
 * Errors: invalid_parameter_value for a page before the first writer.
 * Where it fits: the Writers tab of the Search page (searchWriters.ts).
 */
create or replace function public.search_writers(term text, page_size integer default 21, page_offset integer default 0)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  wanted_rows integer := least(greatest(coalesce(page_size, 21), 1), 60);
  folded text := public.search_fold(term);
  name_pattern text := public.search_like_pattern(term);
  named_writer_ids uuid[];
  their_story_ids uuid[];
  total integer;
  page jsonb;
begin
  -- Step 1: a term of at least 2 letters and a page that starts at 0 or later.
  if coalesce(page_offset, 0) < 0 then
    raise exception 'The page can''t start before the first writer.' using errcode = 'invalid_parameter_value';
  end if;
  if char_length(folded) < 2 then
    return jsonb_build_object('total', 0, 'writers', '[]'::jsonb);
  end if;
  -- Step 2 (S1-E5-41): the writers whose names contain the term or are a close spelling of it.
  -- There are far fewer writers than stories, so the names come first.
  named_writer_ids := array(
    select profiles.id from public.profiles
    where (public.search_fold(profiles.handle) like name_pattern
        or public.search_fold(profiles.pen_name) like name_pattern
        -- SEARCH-2a: a close spelling ("arora" finds aurora.v).
        or public.search_name_is_close(folded, public.search_fold(profiles.handle))
        or public.search_name_is_close(folded, public.search_fold(profiles.pen_name)))
      and not public.is_moderated_away('profile', profiles.id));
  if cardinality(named_writer_ids) = 0 then
    return jsonb_build_object('total', 0, 'writers', '[]'::jsonb);
  end if;
  -- Step 3: those writers' stories that this reader may see. Every rule is listed_story_ids()'s.
  their_story_ids := array(
    select stories.id from public.stories
    where stories.user_id = any (named_writer_ids) and stories.deleted_at is null);
  -- Step 4: the writers with at least one such story, the count and one page, best match first.
  with story_counts as (
    select stories.user_id, count(*)::integer as story_count
    from public.listed_story_ids('popular', null, null, null, null, null, their_story_ids) as listed
    join public.stories on stories.id = listed.story_id
    group by stories.user_id
  ),
  found_writers as (
    select profiles.handle, public.display_name(profiles.handle, profiles.pen_name) as display_name,
      public.bio_for_caller(profiles) as bio, story_counts.story_count,
      (public.search_fold(profiles.handle) like folded || '%'
        or public.search_fold(profiles.pen_name) like folded || '%') as starts_with,
      (public.search_fold(profiles.handle) like name_pattern
        or public.search_fold(profiles.pen_name) like name_pattern) as contains
    from story_counts
    join public.profiles on profiles.id = story_counts.user_id
  ),
  ordered as (
    select found_writers.*, row_number() over (order by found_writers.contains desc,
      found_writers.starts_with desc, found_writers.story_count desc, found_writers.handle) as position
    from found_writers
  )
  select (select count(*)::integer from found_writers),
    coalesce((select jsonb_agg(jsonb_build_object('handle', ordered.handle, 'display_name', ordered.display_name,
        'bio', ordered.bio, 'story_count', ordered.story_count) order by ordered.position)
      from ordered where ordered.position > coalesce(page_offset, 0)
        and ordered.position <= coalesce(page_offset, 0) + wanted_rows), '[]'::jsonb)
  into total, page;
  return jsonb_build_object('total', total, 'writers', page);
end;
$$;

/* ---------- 6. One readable story for each language is enough ---------- */

/**
 * readable_language_editions: every story this reader can find in the public lists, once for each
 * language it can be read in, as in S1-E5-18, and now also for some stories only (S1-E5-41).
 *
 * Inputs: only_story_ids: null for the whole library, or the only stories to look at. A story in
 *   several languages needs all its editions in that list.
 * Returns: the story's ID and its language code, each story once. Errors: none.
 * Who calls it: story_languages_written_in() and most_used_story_languages().
 */
drop function public.readable_language_editions();
create function public.readable_language_editions(only_story_ids uuid[] default null)
returns table (story_id uuid, language_code text)
language sql
stable
security definer
set search_path to ''
as $$
  -- Step 1: the stories this reader finds. A story in several languages is in this list once.
  with shown as materialized (
    select stories.id, stories.language_code, stories.edition_of_story_id
    from public.listed_story_ids('popular', null, null, null, null, null, only_story_ids) as listed
    join public.stories on stories.id = listed.story_id
  ),
  -- Step 2: the other languages of those stories, through the index on edition_of_story_id. Few
  -- stories have any, so the slower checks in step 3 are asked about few stories.
  other_editions as (
    select editions.id, editions.language_code
    from shown
    join public.stories as editions
      on editions.edition_of_story_id = coalesce(shown.edition_of_story_id, shown.id)
    where editions.deleted_at is null and editions.id <> shown.id
    union
    -- The first edition, when the list shows one of its translations.
    select first_editions.id, first_editions.language_code
    from shown
    join public.stories as first_editions on first_editions.id = shown.edition_of_story_id
    where first_editions.deleted_at is null
  )
  -- Step 3: the shown stories need no second check, because listed_story_ids() has just made it
  -- (a readable chapter, not removed by moderators). The others are checked here.
  select shown.id, shown.language_code from shown
  union
  select other_editions.id, other_editions.language_code from other_editions
  where public.story_has_readable_chapter(other_editions.id)
    and not public.is_moderated_away('story', other_editions.id);
$$;
comment on function public.readable_language_editions(uuid[]) is
  'Internal: every story this reader can find, once for each language it can be read in; only_story_ids narrows it to some stories (S1-E5-18, S1-E5-41).';
revoke all on function public.readable_language_editions(uuid[]) from public, anon, authenticated;

/**
 * story_languages_written_in: the languages a reader's language filter offers (S1-E3-01; Robert,
 * 26 Nov 2026: "Only the languages currently written in").
 *
 * Returns: each language code once, in code order. Errors: none.
 * Who calls it: writtenLanguages.ts, for visitors and members.
 */
create or replace function public.story_languages_written_in()
returns setof text
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  -- How many kept stories of each language are tried before all of its stories are read.
  tries_per_language constant integer := 5;
  allowed_ratings public.story_rating[] := array(
    select rating from unnest(enum_range(null::public.story_rating)) as rating
    where public.rating_allows(rating));
  reader_country text := public.viewer_country();
  tried_ids uuid[];
  found_languages text[];
  other_story_ids uuid[];
  original_ids uuid[];
begin
  -- Step 1: a few stories of each language that this reader can probably open, from the rows kept
  -- for Home. A story in one language only, because which edition of the others shows depends on
  -- the reader.
  tried_ids := array(
    select tried.story_id
    from (
      select entries.story_id, row_number() over (partition by entries.language_code) as place
      from public.story_row_entries as entries
      where not entries.has_other_editions
        and entries.rating = any (allowed_ratings)
        and (reader_country is null or not (reader_country = any (entries.hidden_in_countries)))
    ) as tried
    where tried.place <= tries_per_language);
  -- Step 2: the kept rows can be ten minutes old, so every rule is checked live. A language with
  -- one story that opens is found.
  found_languages := array(
    select distinct stories.language_code
    from public.listed_story_ids('popular', null, null, null, null, null, tried_ids) as listed
    join public.stories on stories.id = listed.story_id);
  -- Step 3: the languages not found yet: all their stories, with every edition of each. Most have
  -- few, such as a language whose only story is a draft.
  other_story_ids := array(
    select stories.id from public.stories
    where stories.deleted_at is null and not (stories.language_code = any (found_languages)));
  -- As lists and not as joins, for the same reason as in listed_story_ids().
  original_ids := array(
    select coalesce(others.edition_of_story_id, others.id)
    from public.stories as others where others.id = any (other_story_ids));
  other_story_ids := array(
    select unnest(other_story_ids)
    union
    select unnest(original_ids)
    union
    select editions.id from public.stories as editions
    where editions.edition_of_story_id = any (original_ids));
  -- Step 4: both together.
  return query
  select found.language_code from unnest(found_languages) as found (language_code)
  union
  select editions.language_code from public.readable_language_editions(other_story_ids) as editions
  order by 1;
end;
$$;

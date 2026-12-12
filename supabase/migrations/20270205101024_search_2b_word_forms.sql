-- SEARCH-2b: word forms in every story language (doc "Search: smart search with typo fixes and
-- meaning", tab Stories; approved as recommended by Robert on 10 Dec 2026, 10:16 UTC).
--
-- Search has stemmed words in Romanian and English only, so "chevaux" never found a French story
-- that says "cheval", and an Arabic title written with vowel marks was found only when typed with
-- the same marks. This adds:
--   search_fold()                 also drops Arabic and Hebrew vowel marks and the Arabic tatweel,
--                                 as it already drops Latin accents ("strengarii" finds
--                                 "Ștrengarii")
--   search_dictionary_for()       the Postgres word-form dictionary for a story language (29 of
--                                 them, Arabic to Yiddish), or null for a language without one
--   story_search_vector()         a story's words with Romanian, English and plain (whole words, for
--                                 every language) word forms, plus its own language's
--   search_query()                the words typed, in the word forms of every dictionary, so a
--                                 visitor finds "cheval" by "chevaux" whatever their languages
-- Every story's search row is rebuilt once at the end, and a story whose language changes is
-- rebuilt with it. Nothing a person types is stored; no new personal data.
-- Who calls it: browse_stories(), story_matches_search(), story_search_rank() and
-- search_forum_posts() through search_query(); refresh_story_search_document() and
-- story_search_document() through story_search_vector(). Tests: 493-search-word-forms.test.sql.

/* ---------- 1. Folding: vowel marks off ---------- */

/**
 * search_fold: text in the form search compares, without case, accents or (since SEARCH-2b)
 * Arabic and Hebrew vowel marks.
 * Inputs: raw_text. Returns: the folded text. Errors: none.
 * Why: Arabic and Hebrew are mostly written without vowel marks, and a classic's title often has
 * them, so "كتاب" must find "كِتَاب". The marks dropped: Arabic U+0610-U+061A, U+064B-U+065F,
 * U+0670 and U+06D6-U+06ED, the Arabic tatweel U+0640 (a stretching line, not a letter), and Hebrew
 * points and cantillation U+0591-U+05C7 (not the maqaf, paseq, sof pasuq or nun hafukha, which are
 * punctuation). Letters are never touched.
 * Where it fits: every search compares folded text (story_search_text(), search_like_pattern(),
 * search_query()).
 */
create or replace function public.search_fold(raw_text text)
returns text
language sql
immutable
set search_path = ''
as $$
  select regexp_replace(
    public.normalise_tag(raw_text),
    '[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u0591-\u05BD\u05BF\u05C1\u05C2\u05C4\u05C5\u05C7]',
    '',
    'g'
  );
$$;

comment on function public.search_fold(text) is
  'Internal: text in the form search compares, without diacritics or Arabic and Hebrew vowel marks (S1-E5-04, SEARCH-2b).';

revoke all on function public.search_fold(text) from public;

/* ---------- 2. Which dictionary a language takes ---------- */

/**
 * search_dictionary_for: the Postgres word-form dictionary (text search configuration) for a story
 * language, from its ISO 639-1 or 639-3 code ("fr" or "fra"; a region such as "pt-BR" is
 * ignored).
 * Inputs: language_code. Returns: the configuration, or null for a language Postgres has no
 * dictionary for (its stories are still found by whole words, story_search_vector()).
 * Errors: none. Where it fits: story_search_vector().
 */
create or replace function public.search_dictionary_for(language_code text)
returns regconfig
language sql
immutable
set search_path = ''
as $$
  select case lower(split_part(coalesce(language_code, ''), '-', 1))
    when 'ar' then 'pg_catalog.arabic' when 'ara' then 'pg_catalog.arabic'
    when 'hy' then 'pg_catalog.armenian' when 'hye' then 'pg_catalog.armenian'
    when 'eu' then 'pg_catalog.basque' when 'eus' then 'pg_catalog.basque'
    when 'ca' then 'pg_catalog.catalan' when 'cat' then 'pg_catalog.catalan'
    when 'da' then 'pg_catalog.danish' when 'dan' then 'pg_catalog.danish'
    when 'nl' then 'pg_catalog.dutch' when 'nld' then 'pg_catalog.dutch'
    when 'en' then 'pg_catalog.english' when 'eng' then 'pg_catalog.english'
    when 'fi' then 'pg_catalog.finnish' when 'fin' then 'pg_catalog.finnish'
    when 'fr' then 'pg_catalog.french' when 'fra' then 'pg_catalog.french'
    when 'de' then 'pg_catalog.german' when 'deu' then 'pg_catalog.german'
    when 'el' then 'pg_catalog.greek' when 'ell' then 'pg_catalog.greek'
    when 'hi' then 'pg_catalog.hindi' when 'hin' then 'pg_catalog.hindi'
    when 'hu' then 'pg_catalog.hungarian' when 'hun' then 'pg_catalog.hungarian'
    when 'id' then 'pg_catalog.indonesian' when 'ind' then 'pg_catalog.indonesian'
    when 'ga' then 'pg_catalog.irish' when 'gle' then 'pg_catalog.irish'
    when 'it' then 'pg_catalog.italian' when 'ita' then 'pg_catalog.italian'
    when 'lt' then 'pg_catalog.lithuanian' when 'lit' then 'pg_catalog.lithuanian'
    when 'ne' then 'pg_catalog.nepali' when 'nep' then 'pg_catalog.nepali'
    when 'npi' then 'pg_catalog.nepali'
    when 'no' then 'pg_catalog.norwegian' when 'nor' then 'pg_catalog.norwegian'
    when 'nb' then 'pg_catalog.norwegian' when 'nob' then 'pg_catalog.norwegian'
    when 'nn' then 'pg_catalog.norwegian' when 'nno' then 'pg_catalog.norwegian'
    when 'pt' then 'pg_catalog.portuguese' when 'por' then 'pg_catalog.portuguese'
    when 'ro' then 'pg_catalog.romanian' when 'ron' then 'pg_catalog.romanian'
    when 'ru' then 'pg_catalog.russian' when 'rus' then 'pg_catalog.russian'
    when 'sr' then 'pg_catalog.serbian' when 'srp' then 'pg_catalog.serbian'
    when 'es' then 'pg_catalog.spanish' when 'spa' then 'pg_catalog.spanish'
    when 'sv' then 'pg_catalog.swedish' when 'swe' then 'pg_catalog.swedish'
    when 'ta' then 'pg_catalog.tamil' when 'tam' then 'pg_catalog.tamil'
    when 'tr' then 'pg_catalog.turkish' when 'tur' then 'pg_catalog.turkish'
    when 'yi' then 'pg_catalog.yiddish' when 'yid' then 'pg_catalog.yiddish'
    when 'ydd' then 'pg_catalog.yiddish'
  end::regconfig;
$$;

comment on function public.search_dictionary_for(text) is
  'Internal: the Postgres word-form dictionary for a story language, or null for none (SEARCH-2b).';

revoke all on function public.search_dictionary_for(text) from public;

/* ---------- 3. A story's words ---------- */

/**
 * story_search_vector: a story's words for full-text search: Romanian and English word forms as
 * before, plain whole words (so a language without a dictionary is still found by its words), and
 * the word forms of the story's own language.
 * Inputs: folded (the story's folded text, story_search_text()), language_code (the story's).
 * Returns: the tsvector. Errors: none.
 * Where it fits: refresh_story_search_document() and story_search_document().
 */
create or replace function public.story_search_vector(folded text, language_code text)
returns tsvector
language sql
immutable
set search_path = ''
as $$
  select to_tsvector('pg_catalog.romanian', coalesce(folded, ''))
    || to_tsvector('pg_catalog.english', coalesce(folded, ''))
    || to_tsvector('pg_catalog.simple', coalesce(folded, ''))
    || coalesce(to_tsvector(public.search_dictionary_for(language_code), coalesce(folded, '')),
                ''::tsvector);
$$;

comment on function public.story_search_vector(text, text) is
  'Internal: a story''s words in Romanian, English, plain and its own language''s word forms (SEARCH-2b).';

revoke all on function public.story_search_vector(text, text) from public;

/* ---------- 4. The words typed ---------- */

/**
 * search_query: the words typed, as a word query in the word forms of every dictionary: Romanian,
 * English, plain whole words and the 27 other languages of search_dictionary_for(). Each
 * dictionary's query keeps every word typed (websearch rules: quotes, "or", a minus), and a story
 * answers when one dictionary's query matches it.
 * Inputs: term. Returns: the tsquery (empty for no words). Errors: none.
 * Why every dictionary and not only the reader's languages: a visitor has no reading languages,
 * and a French classic should answer "chevaux" for everyone; a story only holds its own
 * language's word forms (story_search_vector()), so another language's forms rarely match it.
 * Where it fits: browse_stories() ('search'), story_matches_search(), story_search_rank(),
 * search_forum_posts().
 */
create or replace function public.search_query(term text)
returns tsquery
language plpgsql
immutable
set search_path = ''
as $$
declare
  folded text := public.search_fold(term);
  combined tsquery := websearch_to_tsquery('pg_catalog.simple', folded);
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
    combined := combined || websearch_to_tsquery(dictionary, folded);
  end loop;
  return combined;
end;
$$;

comment on function public.search_query(text) is
  'Internal: a search term in the word forms of every dictionary, Romanian and English first (S1-E5-04, SEARCH-2b).';

revoke all on function public.search_query(text) from public;

/* ---------- 5. Where stories' words are kept ---------- */

/**
 * refresh_story_search_document: rebuilds one story's search row (QA-2a) and its words
 * (SEARCH-2a), now with its own language's word forms (story_search_vector()).
 * Inputs: target_story_id. Returns: nothing. Errors: none.
 * Where it fits: every trigger that changes what a story is found by.
 */
create or replace function public.refresh_story_search_document(target_story_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  folded text;
  new_words text[];
begin
  -- Step 1: the same text search has always used (story_search_text(), S1-E5-04).
  folded := coalesce(public.story_search_text(target_story_id), '');
  -- Step 2: keep it with its word index: Romanian, English, plain and its own language.
  insert into public.story_search_documents (story_id, search_text, document)
  select stories.id, folded, public.story_search_vector(folded, stories.language_code)
  from public.stories where stories.id = target_story_id
  on conflict (story_id) do update
    set search_text = excluded.search_text, document = excluded.document, updated_at = now();
  -- Step 3 (SEARCH-2a): its words for "Did you mean": old ones out, new ones in (the triggers
  -- on story_search_words keep the counts).
  new_words := public.search_words_of(folded);
  delete from public.story_search_words
  where story_search_words.story_id = target_story_id and not (story_search_words.word = any (new_words));
  insert into public.story_search_words (story_id, word)
  select stories.id, wanted.word
  from public.stories cross join unnest(new_words) as wanted(word)
  where stories.id = target_story_id
  on conflict (story_id, word) do nothing;
end;
$$;

comment on function public.refresh_story_search_document(uuid) is
  'Rebuilds one story''s search row from story_search_text() (QA-2a), with its words (SEARCH-2a) and its language''s word forms (SEARCH-2b).';

revoke all on function public.refresh_story_search_document(uuid) from public;

/**
 * story_search_document: a story's words for full-text search: its kept row, or (when none is
 * kept yet) the same words worked out now.
 * Inputs: target_story_id. Returns: the tsvector. Errors: none.
 * Where it fits: story_search_rank().
 */
create or replace function public.story_search_document(target_story_id uuid)
returns tsvector
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select documents.document from public.story_search_documents as documents
     where documents.story_id = target_story_id),
    (select public.story_search_vector(coalesce(public.story_search_text(stories.id), ''),
                                       stories.language_code)
     from public.stories where stories.id = target_story_id));
$$;

comment on function public.story_search_document(uuid) is
  'Internal: a story''s words for full-text search (S1-E5-04, SEARCH-2b).';

revoke all on function public.story_search_document(uuid) from public;

-- A story whose language changes takes the other language's word forms, so the trigger that
-- rebuilds its row now watches language_code too.
drop trigger story_search_on_story_change on public.stories;
create trigger story_search_on_story_change
  after insert or update of title, blurb, title_hidden_at, user_id, classic_author_id, language_code
  on public.stories
  for each row execute function public.story_search_from_story();

/* ---------- 6. Every story once ---------- */

-- Step 6: rebuild every story's row with the new folding and word forms (the words of SEARCH-2a
-- only change where vowel marks went).
do $$
declare
  story_row record;
begin
  for story_row in select stories.id from public.stories loop
    perform public.refresh_story_search_document(story_row.id);
  end loop;
end;
$$;

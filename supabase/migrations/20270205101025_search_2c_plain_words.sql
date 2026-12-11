-- SEARCH-2c: plain words understood as filters (doc "Search: smart search with typo fixes and
-- meaning", tab Stories; approved as recommended by Robert on 10 Dec 2026, 10:16 UTC; board
-- A08b-SearchUnderstood, canvas Version 38, approved 10 Dec 2026, 10:19 UTC).
--
-- "finished fantasy in french about dragons" now searches for "dragons" among completed French
-- fantasy stories, and the Search page shows Fantasy, Completed and French as filters the reader
-- can take off. It is a fixed list of words, no AI and no outside service:
--   search_filter_words()   every phrase search understands, with what it means: a genre (its
--                           English and Romanian names, from public.genres), a category (poetry,
--                           plays, non-fiction, fiction), a language (its English, Romanian and own
--                           name), a status (finished, ongoing, …), a length (short, long), a
--                           rating (adult, all ages, 16+, …) or a joining word (in, about, …)
--   understand_search()     splits a search into those parts, longest phrase first, one of each
--                           kind; null when nothing is understood or when the whole search is the
--                           title of a story the reader may see ("a title match wins")
-- The page applies the parts (src/features/search/lib/searchUnderstanding.ts): the filters go on,
-- the other words stay the search. A rating phrase only narrows: listed_stories() still leaves out
-- every rating above the reader's age (rule 18). Nothing a person types is stored; no new
-- personal data. Tests: 494-search-plain-words.test.sql.

/* ---------- 1. The words search understands ---------- */

/**
 * search_filter_words: every phrase search reads as a filter, folded as search compares it.
 * Inputs: none. Returns: one row per phrase: phrase (folded, words joined by one space), kind
 * ('genre', 'category', 'language', 'completion', 'length', 'rating' or 'filler' for a joining
 * word dropped once a filter is read) and filter_value (the genre slug, category slug, language
 * code, completion status, 'short' or 'long', or rating; null for a joining word).
 * Errors: none. Where it fits: understand_search().
 * Why a fixed list: the plan's rule-based reader (EUR 0, nothing leaves the database); genres come
 * from the genres table, so a new genre is understood the day it is added.
 */
create or replace function public.search_filter_words()
returns table (phrase text, kind text, filter_value text)
language sql
stable
set search_path = ''
as $$
  -- Genres: the English and Romanian names, and the English plural of a one-word name
  -- ("mysteries", "romances").
  select public.search_fold(names.name), 'genre', names.slug
  from (
    select genres.slug, genres.name_en as name from public.genres
    union all
    select genres.slug, genres.name_ro from public.genres
    union all
    select genres.slug,
           case when genres.name_en ~ 'y$' then regexp_replace(genres.name_en, 'y$', 'ies')
                else genres.name_en || 's' end
    from public.genres
    where genres.name_en !~ '\s' and genres.name_en !~ 's$'
  ) as names
  union all
  -- Languages: the English name, the Romanian name and the language's own name.
  select public.search_fold(languages.name), 'language', languages.code
  from (values
    ('en', 'English'), ('en', 'engleză'), ('en', 'engleza'),
    ('ro', 'Romanian'), ('ro', 'română'), ('ro', 'româna'),
    ('fr', 'French'), ('fr', 'franceză'), ('fr', 'français'),
    ('de', 'German'), ('de', 'germană'), ('de', 'Deutsch'),
    ('es', 'Spanish'), ('es', 'spaniolă'), ('es', 'español'),
    ('it', 'Italian'), ('it', 'italiană'), ('it', 'italiano'),
    ('pt', 'Portuguese'), ('pt', 'portugheză'), ('pt', 'português'),
    ('sv', 'Swedish'), ('sv', 'suedeză'), ('sv', 'svenska'),
    ('da', 'Danish'), ('da', 'daneză'), ('da', 'dansk'),
    ('nb', 'Norwegian'), ('nb', 'norvegiană'), ('nb', 'norsk'),
    ('fi', 'Finnish'), ('fi', 'finlandeză'), ('fi', 'suomi'),
    ('nl', 'Dutch'), ('nl', 'olandeză'), ('nl', 'Nederlands'),
    ('pl', 'Polish'), ('pl', 'poloneză'), ('pl', 'polski'),
    ('cs', 'Czech'), ('cs', 'cehă'), ('cs', 'čeština'),
    ('hu', 'Hungarian'), ('hu', 'maghiară'), ('hu', 'magyar'),
    ('el', 'Greek'), ('el', 'greacă'),
    ('ru', 'Russian'), ('ru', 'rusă'),
    ('uk', 'Ukrainian'), ('uk', 'ucraineană'),
    ('bg', 'Bulgarian'), ('bg', 'bulgară'),
    ('sr', 'Serbian'), ('sr', 'sârbă'),
    ('hr', 'Croatian'), ('hr', 'croată'),
    ('tr', 'Turkish'), ('tr', 'turcă'), ('tr', 'Türkçe'),
    ('ar', 'Arabic'), ('ar', 'arabă'),
    ('he', 'Hebrew'), ('he', 'ebraică'),
    ('fa', 'Persian'), ('fa', 'persană'),
    ('hi', 'Hindi'),
    ('ja', 'Japanese'), ('ja', 'japoneză'),
    ('zh', 'Chinese'), ('zh', 'chineză'),
    ('ko', 'Korean'), ('ko', 'coreeană'),
    ('la', 'Latin'), ('la', 'latină'),
    ('ga', 'Irish'), ('ga', 'irlandeză'),
    ('is', 'Icelandic'), ('is', 'islandeză')
  ) as languages (code, name)
  union all
  -- Categories, lengths, status, ratings and joining words, in English and Romanian. A length is
  -- the Search page's Length filter: short is under 10 chapters, long 10 or more.
  select public.search_fold(words.phrase), words.kind, words.filter_value
  from (values
    ('poetry', 'category', 'poetry'), ('poems', 'category', 'poetry'),
    ('poem', 'category', 'poetry'), ('poezie', 'category', 'poetry'),
    ('poezii', 'category', 'poetry'), ('poeme', 'category', 'poetry'),
    ('plays', 'category', 'plays'), ('theatre', 'category', 'plays'),
    ('teatru', 'category', 'plays'), ('piese de teatru', 'category', 'plays'),
    ('non-fiction', 'category', 'nonfiction_essays'), ('nonfiction', 'category', 'nonfiction_essays'),
    ('essays', 'category', 'nonfiction_essays'), ('non-ficțiune', 'category', 'nonfiction_essays'),
    ('eseuri', 'category', 'nonfiction_essays'),
    ('fiction', 'category', 'fiction'), ('ficțiune', 'category', 'fiction'),
    ('short', 'length', 'short'), ('scurt', 'length', 'short'), ('scurtă', 'length', 'short'),
    ('scurte', 'length', 'short'), ('scurți', 'length', 'short'),
    ('long', 'length', 'long'), ('lung', 'length', 'long'), ('lungă', 'length', 'long'),
    ('lungi', 'length', 'long'),
    ('finished', 'completion', 'completed'), ('completed', 'completion', 'completed'),
    ('complete', 'completion', 'completed'), ('ended', 'completion', 'completed'),
    ('terminat', 'completion', 'completed'), ('terminată', 'completion', 'completed'),
    ('terminate', 'completion', 'completed'), ('încheiat', 'completion', 'completed'),
    ('încheiată', 'completion', 'completed'), ('finalizat', 'completion', 'completed'),
    ('finalizată', 'completion', 'completed'), ('finalizate', 'completion', 'completed'),
    ('completă', 'completion', 'completed'),
    ('ongoing', 'completion', 'ongoing'), ('unfinished', 'completion', 'ongoing'),
    ('in progress', 'completion', 'ongoing'), ('în curs', 'completion', 'ongoing'),
    ('neterminat', 'completion', 'ongoing'), ('neterminată', 'completion', 'ongoing'),
    ('neterminate', 'completion', 'ongoing'),
    -- Ratings: only phrases that name a rating, never a theme word ("young adult" is a genre).
    ('adult', 'rating', '18_plus'), ('adults', 'rating', '18_plus'),
    ('for adults', 'rating', '18_plus'), ('18+', 'rating', '18_plus'),
    ('pentru adulți', 'rating', '18_plus'), ('adulți', 'rating', '18_plus'),
    ('16+', 'rating', '16_plus'), ('13+', 'rating', '13_plus'),
    ('all ages', 'rating', 'all_ages'), ('for everyone', 'rating', 'all_ages'),
    ('toate vârstele', 'rating', 'all_ages'), ('pentru toate vârstele', 'rating', 'all_ages'),
    -- Joining words: dropped once a filter is read, so "fantasy in french about dragons"
    -- searches for "dragons".
    ('in', 'filler', null), ('about', 'filler', null), ('with', 'filler', null),
    ('a', 'filler', null), ('an', 'filler', null), ('the', 'filler', null),
    ('of', 'filler', null), ('on', 'filler', null), ('and', 'filler', null),
    ('story', 'filler', null), ('stories', 'filler', null), ('book', 'filler', null),
    ('books', 'filler', null), ('novel', 'filler', null), ('novels', 'filler', null),
    ('written', 'filler', null),
    ('în', 'filler', null), ('despre', 'filler', null), ('cu', 'filler', null),
    ('o', 'filler', null), ('un', 'filler', null), ('din', 'filler', null),
    ('de', 'filler', null), ('și', 'filler', null), ('poveste', 'filler', null),
    ('povești', 'filler', null), ('carte', 'filler', null), ('cărți', 'filler', null),
    ('scrisă', 'filler', null), ('scrise', 'filler', null)
  ) as words (phrase, kind, filter_value);
$$;

comment on function public.search_filter_words() is
  'Internal: the phrases search reads as filters (genre, category, language, status, length, rating) or joining words (SEARCH-2c).';

revoke all on function public.search_filter_words() from public;

/* ---------- 2. Reading a search ---------- */

/**
 * search_filter_phrases_in: every phrase of search_filter_words() found anywhere in a search.
 * Inputs: folded_words (the search's words, folded). Returns: one row a phrase found (start_at,
 * the first word from 1; word_count, 1 to 4; kind; filter_value).
 * Errors: none. Where it fits: understand_search(), once per search; it then picks, word by word,
 * the longest phrase of a kind not read yet.
 * Why one call: search_filter_words() folds every phrase, so it is read once per search, not once
 * per word (a search took about 65 ms when it was read per word; Mac job AT, 11 Dec 2026).
 */
create or replace function public.search_filter_phrases_in(folded_words text[])
returns table (start_at integer, word_count integer, kind text, filter_value text)
language sql
stable
set search_path = ''
as $$
  with vocabulary as materialized (
    select * from public.search_filter_words()
  ),
  pieces as (
    select starts.start_at, lengths.word_count,
           array_to_string(
             folded_words[starts.start_at : starts.start_at + lengths.word_count - 1], ' ') as phrase
    from generate_series(1, cardinality(folded_words)) as starts (start_at)
    cross join generate_series(1, 4) as lengths (word_count)
    where starts.start_at + lengths.word_count - 1 <= cardinality(folded_words)
  )
  select pieces.start_at, pieces.word_count, vocabulary.kind, vocabulary.filter_value
  from pieces
  join vocabulary on vocabulary.phrase = pieces.phrase;
$$;

comment on function public.search_filter_phrases_in(text[]) is
  'Internal: every filter phrase found in a search, by where it starts and how many words it has (SEARCH-2c).';

revoke all on function public.search_filter_phrases_in(text[]) from public;

/**
 * understand_search: a search split into the filters it names and the words left to search for.
 * Inputs: term (the search as typed). Returns: { "parts": [{ "kind", "text", "value" }, …] } in
 * the order typed, where kind is 'words' (searched as typed), 'filler' (a joining word), 'genre',
 * 'category', 'language', 'completion', 'length' or 'rating' (value: the slug, code, status,
 * length or rating) and text is the
 * words as typed; or null when no filter is read, the search is over 12 words, or the whole search
 * is the title of a story the reader may see (a title match wins: "Fantasy in French" stays a
 * title search when a story has that title).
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
  if exists (
    select 1 from public.listed_stories('search', term, null, null, null) as listed
    where public.search_fold(listed.title) = public.search_fold(term)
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

comment on function public.understand_search(text) is
  'A search split into the filters it names (genre, category, language, status, length, rating) and the words left to search for; null when none or a title match (SEARCH-2c).';

revoke all on function public.understand_search(text) from public;
grant execute on function public.understand_search(text) to anon, authenticated;

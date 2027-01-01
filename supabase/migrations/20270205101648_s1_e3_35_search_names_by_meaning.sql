/*
 * S1-E3-35: a word finds names by their meaning (Robert, 31 Dec 2026, 23:19 UTC: "they put star and
 * then they find names like Estrella or Estelle").
 *
 * A writer types "star" on the English page, or "stea" on the Romanian one, and gets the names that
 * mean it. When no meaning has the word, names spelled almost like it come, and the answer says so.
 *
 * What is kept about the person who searches: nothing. The word comes in the request's body, is
 * never saved, counted or written to a log by these functions, and never leaves this database
 * (Laura and Vera, 31 Dec 2026). A name that was taken out is gone from the tables, so neither its
 * meaning nor a close spelling finds it.
 *
 * Flow: the page -> search_character_names() -> name_word_fit() for the meanings, or
 * names_spelled_like() -> character_name_card().
 * The extra words come from content/names/search-words.csv with the workflow "Load names".
 * Tested in: supabase/tests/database/749-search-names-by-meaning.test.sql.
 */

/* ---------- 1. Other words for the same meaning ---------- */

-- Somebody who types "curajos" looks for the names that say "curaj" (Robin, 1 Jan 2027). The page
-- never shows these words.
alter table public.name_meaning_words
  add column search_words jsonb not null default '{}',
  add constraint name_meaning_words_search_words_object check (jsonb_typeof(search_words) = 'object');
comment on column public.name_meaning_words.search_words is
  'Other words that find this meaning, by language of the website and with a space between them: {"ro": "curajos viteaz"}. Never shown (S1-E3-35).';

/* ---------- 2. Comparing what people type ---------- */

/*
 * name_search_fold(): a text without capitals and accents, so "Stjärna", "stjarna" and "STJÄRNA" are
 * the same.
 *
 * Input: any text. Returns: the text to compare, '' for null. Errors: none.
 * Flow: every function below, and the index on the names.
 */
create function public.name_search_fold(value text)
returns text
language sql immutable parallel safe set search_path = ''
as $$
  -- Letters that aren't made of a plain letter and an accent are exchanged by hand.
  select btrim(regexp_replace(
    normalize(replace(translate(lower(coalesce(value, '')), 'øłđıœæ', 'oldioa'), 'ß', 'ss'), nfd),
    U&'[\0300-\036F]', '', 'g'));
$$;
comment on function public.name_search_fold(text) is
  'Internal: a word without capitals and accents, to compare what somebody typed with a meaning or a name (S1-E3-35).';

-- Close spellings are found among more than 90,000 names without reading every one.
create index character_names_by_spelling on public.character_names
  using gin (public.name_search_fold(name) extensions.gin_trgm_ops);

/*
 * name_word_fit(): how well a meaning fits the word somebody typed.
 *
 * Inputs: the meaning, the language of the page and the typed word, folded.
 * Returns: 2 when the meaning is that word ("star"), 1 when it holds it in any form ("little star",
 * "stars"), else 0. A meaning without a translation shows in English, so its English words count.
 * Errors: none. Flow: search_character_names().
 */
create function public.name_word_fit(meant public.name_meaning_words, wanted_language text, folded_word text)
returns integer
language sql stable set search_path = ''
as $$
  select case
    when folded_word = public.name_search_fold(meant.texts ->> shown.language)
      or folded_word = any (string_to_array(shown.other_words, ' ')) then 2
    -- The dictionary of the language knows that "wolves" is "wolf", and leaves out "the" and "is".
    when to_tsvector(shown.dictionary,
           public.name_search_fold(meant.texts ->> shown.language) || ' ' || shown.other_words)
      @@ plainto_tsquery(shown.dictionary, folded_word) then 1
    else 0 end
  from (
    select spoken.language, public.search_dictionary_for(spoken.language) as dictionary,
      public.name_search_fold(meant.search_words ->> spoken.language) as other_words
    from (select case when meant.texts ? wanted_language then wanted_language else 'en' end as language)
      as spoken) as shown;
$$;
comment on function public.name_word_fit(public.name_meaning_words, text, text) is
  'Internal: 2 when a meaning is the typed word, 1 when it holds it, else 0 (S1-E3-35).';

/* ---------- 3. The two ways to find a name ---------- */

/*
 * names_that_mean(): the names whose meaning has one of the typed words.
 *
 * Inputs: the kind, the language of the page, the typed words, folded, and a name language or null.
 * Returns: at most 200 ids, the best first: names that mean exactly the word, then those whose
 * meaning holds it. Between equals the place is a mixed one that stays the same, so the first ten
 * come from several languages. Errors: none. Flow: search_character_names().
 */
create function public.names_that_mean(
  wanted_kind text, wanted_language text, folded_words text[], name_language text)
returns bigint[]
language sql stable set search_path = ''
as $$
  with fitting as (
    select meant.id, max(public.name_word_fit(meant, wanted_language, typed.word)) as fit
    from public.name_meaning_words as meant cross join unnest(folded_words) as typed (word)
    group by meant.id),
  found as (
    select names.id, names.never_random, names.spot, max(fitting.fit) as fit,
      min(meanings.position) as position
    from fitting
    join public.character_name_meanings as meanings on meanings.word_id = fitting.id
    join public.character_names as names on names.id = meanings.name_id
    where fitting.fit > 0 and names.kind = wanted_kind
      and (name_language is null or exists (
        select 1 from public.character_name_languages as links
        where links.name_id = names.id and links.language_slug = name_language))
    group by names.id)
  select coalesce(array_agg(best.id order by best.place), '{}')
  from (
    select found.id, row_number() over (
      order by found.fit desc, found.never_random, found.position, found.spot, found.id) as place
    from found) as best
  where best.place <= 200;
$$;
comment on function public.names_that_mean(text, text, text[], text) is
  'Internal: up to 200 names whose meaning has the typed word, the closest first (S1-E3-35).';

/*
 * names_spelled_like(): names that are written almost like the typed word.
 *
 * Inputs: the kind, the typed word, folded, and a name language or null. Returns: at most ten ids,
 * the closest first; none for a word of one letter. Names that never come by chance stay out here
 * too, because nobody asked for them (Laura, 31 Dec 2026). Errors: none.
 * Flow: search_character_names(), only when no meaning fits.
 */
create function public.names_spelled_like(wanted_kind text, folded_word text, name_language text)
returns bigint[]
language sql stable set search_path = '' set pg_trgm.similarity_threshold = 0.35
as $$
  select coalesce(array_agg(closest.id order by closest.place), '{}')
  from (
    select names.id, row_number() over (
      order by extensions.similarity(public.name_search_fold(names.name), folded_word) desc,
        names.has_meaning desc, names.name) as place
    from public.character_names as names
    where char_length(folded_word) > 1
      and public.name_search_fold(names.name) operator(extensions.%) folded_word
      and abs(char_length(names.name) - char_length(folded_word)) <= 2
      and names.kind = wanted_kind and not names.never_random
      and (name_language is null or exists (
        select 1 from public.character_name_languages as links
        where links.name_id = names.id and links.language_slug = name_language))) as closest
  where closest.place <= 10;
$$;
comment on function public.names_spelled_like(text, text, text) is
  'Internal: up to ten names written almost like the typed word, never one marked never_random (S1-E3-35).';

/* ---------- 4. What the page asks ---------- */

/*
 * search_character_names(): names that mean a word, or else names spelled like it.
 *
 * Inputs: the kind ('first' or 'last', never both together: LEGAL, 31 Dec 2026), the language of the
 * page, what somebody typed (the first 60 signs count; commas separate up to five words, as in
 * "star, wolf, winter") and a name language, or null for any.
 * Returns: {"names": [character_name_card()], "is_spelling": boolean}. is_spelling is true when no
 * meaning has the word and these names are only written like it; then there are ten at most, else
 * 200. An empty list when nothing fits or nothing was typed. Errors: none.
 * Who may call it: everybody, signed in or not. It reads only, and nothing about the caller or the
 * word is kept. It is a POST function on purpose ("volatile"): a GET would put the word in an address.
 */
create function public.search_character_names(
  wanted_kind text, wanted_language text, typed_words text, name_language text default null)
returns jsonb
-- "security definer", because the word forms come from search_dictionary_for(), which visitors can't
-- call themselves. It reads only the names, which are open to everybody.
language plpgsql volatile security definer set search_path = ''
-- A word such as "is" would give one notice for each meaning.
set client_min_messages = 'warning'
as $$
declare
  folded_words text[];
  found_names bigint[] := '{}';
  is_spelling boolean := false;
begin
  -- Step 1: the words, without capitals, accents and empty parts.
  select coalesce(array_agg(parts.word), '{}') into folded_words
  from (
    select public.name_search_fold(part.word) as word
    from unnest(string_to_array(translate(left(typed_words, 60), ';', ','), ',')) with ordinality as part (word, place)
    where public.name_search_fold(part.word) <> ''
    order by part.place limit 5) as parts;
  if cardinality(folded_words) > 0 then
    -- Step 2: names that mean it.
    found_names := public.names_that_mean(wanted_kind, wanted_language, folded_words, name_language);
    -- Step 3: none, so names written almost like the first word.
    if cardinality(found_names) = 0 then
      found_names := public.names_spelled_like(wanted_kind, folded_words[1], name_language);
      is_spelling := cardinality(found_names) > 0;
    end if;
  end if;
  return jsonb_build_object('is_spelling', is_spelling, 'names', coalesce((
    select jsonb_agg(public.character_name_card(chosen.id, wanted_language) order by chosen.place)
    from unnest(found_names) with ordinality as chosen (id, place)), '[]'::jsonb));
end;
$$;
comment on function public.search_character_names(text, text, text, text) is
  'Names that mean a typed word, or else names written like it, for everybody; the word is never kept and never in an address (S1-E3-35; Laura and Vera, 31 Dec 2026).';

-- Visitors and members call the one function of the page, never its helpers.
revoke all on function public.name_search_fold(text) from public, anon, authenticated;
revoke all on function public.name_word_fit(public.name_meaning_words, text, text) from public, anon, authenticated;
revoke all on function public.names_that_mean(text, text, text[], text) from public, anon, authenticated;
revoke all on function public.names_spelled_like(text, text, text) from public, anon, authenticated;
revoke all on function public.search_character_names(text, text, text, text) from public;
grant execute on function public.search_character_names(text, text, text, text) to anon, authenticated;

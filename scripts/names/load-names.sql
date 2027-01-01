-- Load the names for characters into a Supabase database (S1-E3-28, last names S1-E3-34).
--
-- Who runs it: the workflow "Load names" (.github/workflows/load-names.yml), from the repository's
-- root, after scripts/names/check-names.py found no problem; or a person, on a local database:
--   psql "$DATABASE" -v ON_ERROR_STOP=1 --file scripts/names/load-names.sql
-- What it reads: the eight files in content/names/. A name is always text here, never a part of a
-- command: psql copies the files into temporary tables first (Quinn, 31 Dec 2026).
-- What it writes: new names, new languages, and changed words, marks and meanings. Running it twice
-- changes nothing. A language that wrong-languages.csv names leaves its name. A last name in
-- removed-last-names.csv leaves the database (S1-E3-40); no other name is ever taken out.
-- What can go wrong: any error undoes the whole run, because it is one transaction.
-- What it calls: refresh_character_names(), which puts every list in order.

\set ON_ERROR_STOP on
set statement_timeout = 0;
begin;
-- One load at a time, whoever starts it.
select pg_advisory_xact_lock(hashtext('load-names')) as waited \gset

-- Step 1: the files, as they are.
create temporary table loaded_names (name text, languages text, never_random text, kind text default 'first') on commit drop;
create temporary table loaded_languages (language jsonb) on commit drop;
create temporary table loaded_words (texts jsonb) on commit drop;
create temporary table loaded_meanings (name text, meaning text, is_uncertain text, source text) on commit drop;
create temporary table loaded_wrong (name text, label text) on commit drop;
create temporary table loaded_removed (name text) on commit drop;
create temporary table loaded_search (meaning text, language text, words text) on commit drop;
\copy loaded_search from 'content/names/search-words.csv' with (format csv, header true)
\copy loaded_removed from 'content/names/removed-last-names.csv' with (format csv, header true)
\copy loaded_wrong from 'content/names/wrong-languages.csv' with (format csv, header true)
\copy loaded_names (name, languages, never_random) from 'content/names/first-names.csv' with (format csv, header true)
-- The rows of the next file are last names (S1-E3-34). The two kinds never stand in one row.
alter table loaded_names alter column kind set default 'last';
\copy loaded_names (name, languages, never_random) from 'content/names/last-names.csv' with (format csv, header true)
\copy loaded_meanings from 'content/names/first-name-meanings.csv' with (format csv, header true)
-- One JSON object a line: signs that no line holds stand for the quote and the comma.
\copy loaded_languages from 'content/names/languages.jsonl' with (format csv, quote e'\x01', delimiter e'\x02')
\copy loaded_words from 'content/names/meaning-words.jsonl' with (format csv, quote e'\x01', delimiter e'\x02')

analyze loaded_names, loaded_languages, loaded_words, loaded_meanings;

-- Step 2: the languages, and "not-known" for names without one.
insert into public.name_languages as spoken
  (slug, label, words, code, site_language, alphabet, own_letters)
select language ->> 'slug', language ->> 'label', language -> 'words', language ->> 'code',
  language ->> 'site_language',
  array(select jsonb_array_elements_text(language -> 'alphabet')), language -> 'own_letters'
from loaded_languages
union all
select 'not-known', 'Not known', '{}', null, null,
  array(select chr(letter) from generate_series(ascii('a'), ascii('z')) as letter), '{}'
on conflict (slug) do update
  set label = excluded.label, words = excluded.words, code = excluded.code,
    site_language = excluded.site_language, alphabet = excluded.alphabet, own_letters = excluded.own_letters
  where (spoken.label, spoken.words, spoken.code, spoken.site_language, spoken.alphabet, spoken.own_letters)
    is distinct from (excluded.label, excluded.words, excluded.code, excluded.site_language,
                      excluded.alphabet, excluded.own_letters);

-- Step 3: the names.
insert into public.character_names as known (kind, name, never_random)
select kind, name, coalesce(never_random, '') = 'yes' from loaded_names
on conflict (kind, name) do update set never_random = excluded.never_random
  where known.never_random is distinct from excluded.never_random;

-- A last name on the list of removed names goes, in capitals or small letters (S1-E3-40). Its languages
-- and meanings go with it, and step 6 writes the pages without it. First names always stay.
delete from public.character_names as known
using loaded_removed as gone
where known.kind = 'last' and lower(known.name) = lower(gone.name);

-- Step 4: the languages of each name. A language without a row of words is too small for a page, so
-- its names come up by chance only. A name without any language goes to "not-known".
insert into public.character_name_languages (name_id, language_slug, kind)
select distinct known.id, coalesce(spoken.slug, 'not-known'), known.kind
from loaded_names as loaded
join public.character_names as known on known.kind = loaded.kind and known.name = loaded.name
left join lateral unnest(string_to_array(loaded.languages, ';')) as used (label) on true
left join public.name_languages as spoken on spoken.label = used.label
where spoken.slug is not null or coalesce(loaded.languages, '') = ''
on conflict do nothing;
-- A name whose language was found since the last load leaves "not-known".
delete from public.character_name_languages as links
using public.character_names as known, loaded_names as loaded
where links.language_slug = 'not-known' and known.id = links.name_id and known.kind = loaded.kind
  and loaded.name = known.name and coalesce(loaded.languages, '') <> '';

-- A language that was found to be wrong leaves its name.
delete from public.character_name_languages as links
using loaded_wrong as wrong, public.character_names as known, public.name_languages as spoken
where known.kind = 'first' and known.name = wrong.name and spoken.label = wrong.label
  and links.name_id = known.id and links.language_slug = spoken.slug;

-- Step 5: the short words, then the meaning of each name, its source and its doubts.
insert into public.name_meaning_words as known (texts)
select texts from loaded_words
on conflict ((texts ->> 'en')) do update set texts = excluded.texts where known.texts is distinct from excluded.texts;
-- The other words that find a meaning (S1-E3-35). One that left the file leaves the search.
update public.name_meaning_words as known set search_words = fresh.search_words
from (
  select words.id, coalesce(jsonb_object_agg(loaded.language, loaded.words)
    filter (where loaded.language is not null), '{}'::jsonb) as search_words
  from public.name_meaning_words as words
  left join loaded_search as loaded on loaded.meaning = words.texts ->> 'en'
  group by words.id) as fresh
where known.id = fresh.id and known.search_words is distinct from fresh.search_words;
update public.character_names as known
set is_origin_uncertain = coalesce(loaded.is_uncertain, '') = 'yes', meaning_source = loaded.source
from loaded_meanings as loaded
where known.kind = 'first' and known.name = loaded.name
  and (known.is_origin_uncertain, known.meaning_source)
    is distinct from (coalesce(loaded.is_uncertain, '') = 'yes', loaded.source);
create temporary table wanted_meanings on commit drop as
select known.id as name_id, words.id as word_id, min(part.position)::smallint as position
from loaded_meanings as loaded
join public.character_names as known on known.kind = 'first' and known.name = loaded.name
cross join lateral unnest(string_to_array(loaded.meaning, ';')) with ordinality as part (word, position)
join public.name_meaning_words as words on words.texts ->> 'en' = part.word
group by known.id, words.id;
-- A meaning that was corrected loses its old words; names outside the file keep theirs.
delete from public.character_name_meanings as old
using public.character_names as known, loaded_meanings as loaded
where known.id = old.name_id and known.kind = 'first' and known.name = loaded.name
  and not exists (select 1 from wanted_meanings as wanted
                  where (wanted.name_id, wanted.word_id) = (old.name_id, old.word_id));
insert into public.character_name_meanings as known (name_id, word_id, position)
select name_id, word_id, position from wanted_meanings
on conflict (name_id, word_id) do update set position = excluded.position
  where known.position is distinct from excluded.position;

-- Postgres learns how many rows the tables hold before the big step. Without it, it plans for empty
-- tables, and the next step takes many minutes instead of seconds.
analyze public.character_names, public.name_languages, public.character_name_languages,
  public.name_meaning_words, public.character_name_meanings;

-- Step 6: every list in order, and the pages that exist.
select public.refresh_character_names() as refreshed \gset
commit;
-- Once more with the order and the pages, so the first visitors get a fast page (Quinn, 1 Jan 2027).
analyze public.character_names, public.name_languages, public.character_name_languages,
  public.name_meaning_words, public.character_name_meanings, public.character_name_pages;

-- Step 7: what the database holds now.
select (select count(*) from public.character_names where kind = 'first') as first_names,
  (select count(*) from public.character_names where kind = 'last') as last_names,
  (select count(*) from public.character_names where kind = 'first' and has_meaning) as say_something,
  (select count(*) from public.name_languages as spoken
   where spoken.slug <> 'not-known' and public.name_language_is_open(spoken, 'first')) as languages_with_a_page,
  (select count(*) from public.character_name_pages) as list_pages;

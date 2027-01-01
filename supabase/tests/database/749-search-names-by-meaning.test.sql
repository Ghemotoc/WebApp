-- Database tests for the search for names by their meaning (S1-E3-35).
-- What it proves:
-- - a visitor and a member may search; denied: nobody writes the words or calls the helpers;
-- - a word finds the names that mean it, in the language of the page, in any form, with or without
--   capitals and accents; the exact meaning comes first;
-- - other words for a meaning find it too, and never show;
-- - a chosen language gives only its names, and first and last names never mix;
-- - when no meaning fits, names spelled almost like the word come, and the answer says so; a name
--   marked never_random stays out of those;
-- - a name that was taken out is found neither by its meaning nor by its spelling;
-- - nothing typed, or only signs, gives an empty answer; the function can't be asked by address.
-- Test data: invented names and meanings. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(28);

create function pg_temp.become(persona_role text) returns void language sql as $$
  select set_config('role', persona_role, true), set_config('request.jwt.claims', '', true);
$$;
-- The names a search finds, in alphabetical order.
create function pg_temp.found(page_language text, typed text, name_language text default null, kind text default 'first')
returns text language sql as $$
  select coalesce(string_agg(listed ->> 'name', ' ' order by listed ->> 'name'), '')
  from jsonb_array_elements(public.search_character_names(kind, page_language, typed, name_language) -> 'names') as listed;
$$;

-- Step 1: a few names with meanings, in two languages.
delete from public.character_names;
delete from public.name_languages;
delete from public.name_meaning_words;
insert into public.name_languages (slug, label, words) values
  ('swedish', 'Swedish', '{"en": {"label": "Swedish"}}'), ('spanish', 'Spanish', '{"en": {"label": "Spanish"}}');
insert into public.character_names (kind, name, never_random) values
  ('first', 'Estrella', false), ('first', 'Stella', false), ('first', 'Starlet', false), ('first', 'Ylva', false),
  ('first', 'Andrei', false), ('first', 'Sofia', false), ('first', 'Sofka', true), ('first', 'Gorm', false),
  ('last', 'Sterner', false);
insert into public.character_name_languages (name_id, language_slug, kind)
select id, case when name in ('Estrella', 'Andrei') then 'spanish' else 'swedish' end, kind from public.character_names;
insert into public.name_meaning_words (texts, search_words) values
  ('{"en": "star", "ro": "stea", "sv": "stjärna"}', '{}'),
  ('{"en": "little star", "ro": "steluță", "sv": "liten stjärna"}', '{}'),
  ('{"en": "she-wolf", "ro": "lupoaică", "sv": "varghona"}', '{"ro": "lup", "sv": "varg"}'),
  ('{"en": "brave", "ro": "curaj"}', '{"ro": "curajos viteaz"}'),
  ('{"en": "army", "sv": "här"}', '{}');
insert into public.character_name_meanings (name_id, word_id)
select names.id, words.id from (values ('Estrella', 'star'), ('Stella', 'star'), ('Sterner', 'star'),
  ('Starlet', 'little star'), ('Ylva', 'she-wolf'), ('Andrei', 'brave'), ('Gorm', 'army')) as pairs (name, meaning)
join public.character_names as names on names.name = pairs.name
join public.name_meaning_words as words on words.texts ->> 'en' = pairs.meaning;

-- Step 2: who may search, and who may not write.
select pg_temp.become('anon');
select is(pg_temp.found('en', 'star'), 'Estrella Starlet Stella', 'a visitor finds the names that mean a word');
select throws_ok($$update public.name_meaning_words set search_words = '{}'$$, '42501', null, 'a visitor can''t change the words');
select throws_ok($$select public.names_that_mean('first', 'en', array['star'], null)$$, '42501', null, 'the helpers can''t be called');
select pg_temp.become('authenticated');
select is(pg_temp.found('en', 'star'), 'Estrella Starlet Stella', 'a member finds the same names');
select throws_ok($$update public.name_meaning_words set search_words = '{}'$$, '42501', null, 'a member can''t change them either');

-- Step 3: the word in its forms and languages.
select is(pg_temp.found('en', '  STARS '), 'Estrella Starlet Stella', 'another form, capitals and spaces don''t matter');
select is(pg_temp.found('ro', 'stea'), 'Estrella Stella', 'on a Romanian page the Romanian word finds them');
select is(pg_temp.found('ro', 'steluta'), 'Starlet', 'accents don''t matter');
select is(pg_temp.found('sv', 'stjarnor'), 'Estrella Starlet Stella', 'nor in Swedish, also in the plural');
select is(pg_temp.found('sv', 'brave'), 'Andrei', 'a meaning without a translation is found by the English word that the page shows');
select is(pg_temp.found('sv', 'här'), 'Gorm', 'a word that is also a small filler word finds its meaning');
select is(public.search_character_names('first', 'en', 'little star') -> 'names' -> 0 ->> 'name', 'Starlet', 'two words find the meaning with both');
select is(public.search_character_names('first', 'en', 'star') -> 'names' -> 2 ->> 'name', 'Starlet', 'the exact meaning comes before a longer one');
select is(pg_temp.found('en', 'wolf, brave'), 'Andrei Ylva', 'a comma separates two words, and each finds its names');
select is(public.search_character_names('first', 'en', 'star') -> 'is_spelling', 'false'::jsonb, 'the answer says that these names mean the word');

-- Step 4: other words for a meaning.
select is(pg_temp.found('ro', 'curajos'), 'Andrei', 'another word finds the meaning');
select is(pg_temp.found('ro', 'viteaz'), 'Andrei', 'and so does a second one');
select is(pg_temp.found('sv', 'varg'), 'Ylva', 'and a word inside a joined word');
select is(public.search_character_names('first', 'ro', 'curajos') -> 'names' -> 0 ->> 'meaning', 'Curaj', 'the other word never shows');

-- Step 5: one language, and one kind.
select is(pg_temp.found('en', 'star', 'spanish'), 'Estrella', 'a chosen language gives only its names');
select is(pg_temp.found('en', 'star', null, 'last'), 'Sterner', 'last names come alone');

-- Step 6: no meaning fits.
select is(public.search_character_names('first', 'en', 'sofa') -> 'is_spelling', 'true'::jsonb, 'without a meaning the answer says that it goes by spelling');
select is(pg_temp.found('en', 'sofa'), 'Sofia', 'close spellings come, without a name that never comes by chance');
select is(public.search_character_names('first', 'en', 'zzzqq'), '{"names": [], "is_spelling": false}'::jsonb, 'nothing at all gives an empty list');
select is(public.search_character_names('first', 'en', ' , ') || public.search_character_names('first', 'en', null)
  || public.search_character_names('first', 'en', '%'), '{"names": [], "is_spelling": false}'::jsonb, 'and so do an empty field and a sign');

-- Step 7: a name that was taken out.
select pg_temp.become('postgres');
delete from public.character_names where name = 'Estrella';
select is(pg_temp.found('en', 'star'), 'Starlet Stella', 'a name that was taken out isn''t found by its meaning');
select is(pg_temp.found('en', 'estrela'), '', 'nor by its spelling');

-- Step 8: the word never stands in an address.
select is((select provolatile::text from pg_catalog.pg_proc where oid = 'public.search_character_names(text, text, text, text)'::regprocedure),
  'v', 'the search answers only to a request with a body, so the word is in no address');

select * from finish();
rollback;

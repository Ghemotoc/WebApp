-- Database tests for real names for characters (S1-E3-28).
-- What it proves:
-- - everybody may read the names and the three page functions; denied: no visitor or member writes a
--   name, and the loader's helpers can't be called;
-- - before any name is loaded there is no page and no address in the sitemap;
-- - a language has a page from 20 names on, in every language of the website;
-- - a list is in the order of the language's alphabet, 200 names a page, with the letters it has;
-- - a name marked never_random stays in its list and never comes by chance;
-- - the languages stand in the alphabet of the page's language, and names without one come last;
-- - first and last names never mix;
-- - names that say something come first by chance; a meaning that isn't translated shows in English;
-- - the sitemap lists a page only when 20 of its names, or all of them, say something.
-- Test data: invented names in Swedish, Japanese and a language with too few. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(35);

create function pg_temp.become(persona_role text) returns void language sql as $$
  select set_config('role', persona_role, true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or 'ok' when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return 'ok';
exception when others then
  return sqlstate;
end;
$$;
-- The names of an answer, in its order.
create function pg_temp.names_in(answer jsonb) returns text language sql as $$
  select string_agg(listed.value ->> 'name', ' ' order by listed.place)
  from jsonb_array_elements(answer) with ordinality as listed (value, place);
$$;
-- The phrases of a language in English and Romanian.
create function pg_temp.words_for(english text) returns jsonb language sql as $$
  select jsonb_object_agg(site.code, jsonb_build_object('label', site.code || ' ' || english,
    'names', english, 'first_one', english, 'first_many', english, 'last_one', english, 'last_many', english))
  from unnest(array['en', 'ro']) as site (code);
$$;

-- Step 1: nothing is loaded yet.
delete from public.character_names;
delete from public.name_languages;
delete from public.name_meaning_words;
select public.refresh_character_names();
select is(public.character_names_page('first', 'en'), null, 'without names there is no page');
select is((select count(*)::integer from public.character_name_sitemap_paths()), 0, 'and no address for search engines');

-- Step 2: three languages and their names.
insert into public.name_languages (slug, label, words, code, site_language, alphabet, own_letters) values
  ('swedish', 'Swedish', pg_temp.words_for('Swedish'), 'sv', 'sv',
   array['a', 'b', 'o', 'z', 'a-ring', 'a-umlaut', 'o-umlaut'], '{"Å": "a-ring", "Ä": "a-umlaut", "Ö": "o-umlaut"}'),
  ('japanese', 'Japanese', pg_temp.words_for('Japanese'), 'ja', null, '{}', '{}'),
  ('tiny', 'Tiny', pg_temp.words_for('Tiny'), null, null, '{}', '{}');
-- 205 names with B, seven others in Swedish, one of them never by chance.
insert into public.character_names (kind, name)
select 'first', 'B' || chr(97 + number / 26) || chr(97 + number % 26) from generate_series(0, 204) as number;
insert into public.character_names (kind, name, never_random)
values ('first', 'Öa', false), ('first', 'Åa', false), ('first', 'Äa', false), ('first', 'Za', false),
  ('first', 'Ab', false), ('first', 'Áa', false), ('first', 'Ob', true);
insert into public.character_name_languages (name_id, language_slug, kind)
select id, 'swedish', kind from public.character_names;
-- 21 names in Japanese, 19 in the third language, and 20 last names in Japanese.
insert into public.character_names (kind, name) select 'first', 'J' || chr(97 + number) from generate_series(0, 20) as number;
insert into public.character_names (kind, name) select 'first', 'T' || chr(97 + number) from generate_series(0, 18) as number;
insert into public.character_names (kind, name) select 'last', 'L' || chr(97 + number) from generate_series(0, 19) as number;
insert into public.character_name_languages (name_id, language_slug, kind)
select id, case when name like 'T_' then 'tiny' else 'japanese' end, kind
from public.character_names where name like 'J_' or name like 'T_' or name like 'L_';
-- Meanings: "Star" for twenty Japanese names, translated into Romanian for one word only.
insert into public.name_meaning_words (texts) values ('{"en": "star"}'), ('{"en": "sea", "ro": "mare"}');
insert into public.character_name_meanings (name_id, word_id, position)
select names.id, words.id, 1 from public.character_names as names
join public.name_meaning_words as words on words.texts ->> 'en' = case when names.name = 'Ja' then 'sea' else 'star' end
where names.name like 'J_' and names.name <> 'Ju';
select public.refresh_character_names();

-- Step 3: what a visitor may do.
select pg_temp.become('anon');
select ok(public.character_names_page('first', 'en') is not null, 'a visitor reads the main page');
select ok(public.character_names_list('first', 'en', 'swedish', 'a', 1) is not null, 'a visitor reads a list');
select is(jsonb_array_length(public.random_character_names('first', 'en')), 10, 'a visitor gets ten names by chance');
select is(pg_temp.refusal($$insert into public.character_names (kind, name) values ('first', 'Xa')$$), '42501',
  'denied: a visitor adds a name');
select is(pg_temp.refusal($$select public.refresh_character_names()$$), '42501', 'denied: a visitor runs the loader''s helper');
select pg_temp.become('authenticated');
select ok(public.character_names_page('first', 'en') is not null, 'a member reads the main page');
select is(pg_temp.refusal($$update public.character_names set never_random = false$$), '42501',
  'denied: a member changes a name');
select is(pg_temp.refusal($$delete from public.character_name_languages$$), '42501', 'denied: a member deletes one');
select is(pg_temp.refusal($$select * from public.character_name_sitemap_paths()$$), '42501',
  'denied: a member reads the sitemap''s helper');

-- Step 4: languages and lists, as a visitor.
select pg_temp.become('anon');
select is((select string_agg(listed.value ->> 'label', ', ' order by listed.value ->> 'label')
           from jsonb_array_elements(public.character_names_page('first', 'ro') -> 'languages') as listed (value)),
  'ro Japanese, ro Swedish', 'a language has a page from 20 names on, named in the language of the page');
select is(public.character_names_page('first', 'en', 'tiny'), null, 'denied: a page for a language with 19 names');
select is(public.character_names_page('first', 'en') ->> 'language_count', '2', 'the page counts its languages');
select is(public.character_names_list('first', 'en', 'swedish', 'b', 1) -> 'letters',
  '["a", "b", "o", "z", "a-ring", "a-umlaut", "o-umlaut"]'::jsonb, 'letters are in the order of the alphabet');
select is(pg_temp.names_in(public.character_names_list('first', 'en', 'swedish', 'a', 1) -> 'names'), 'Áa Ab',
  'a letter the language doesn''t have counts as its plain letter');
select is(jsonb_array_length(public.character_names_list('first', 'en', 'swedish', 'b', 1) -> 'names'), 200, 'a page has 200 names');
select is(jsonb_array_length(public.character_names_list('first', 'en', 'swedish', 'b', 2) -> 'names'), 5, 'the next page has the rest');
select is(public.character_names_list('first', 'en', 'swedish', 'b', 3), null, 'there is no page after the last');
select is(public.character_names_list('first', 'en', 'japanese', '', 1) -> 'letters', '[]'::jsonb,
  'a language without letter pages has one list');
select is(pg_temp.names_in(public.character_names_list('first', 'en', 'swedish', 'o', 1) -> 'names'), 'Ob',
  'a name that never comes by chance stays in its list');
select is(public.random_character_names('first', 'en', 'swedish', 'o', 10), '[]'::jsonb, 'and it never comes by chance');
select is(public.character_names_page('first', 'en', 'japanese') ->> 'has_last_names', 'true', 'last names have a page of their own');
select ok(not exists (select 1 from generate_series(1, 20),
    jsonb_array_elements(public.random_character_names('first', 'en', 'japanese')) as picked (value)
  where picked.value ->> 'name' not like 'J_' or picked.value ->> 'meaning' is null),
  'by chance come first names only, and those that say something come first');
select is((select string_agg(distinct (picked.value ->> 'meaning_language') || ' ' || (picked.value ->> 'meaning'), ', ')
           from jsonb_array_elements(public.character_names_list('first', 'ro', 'japanese', '', 1) -> 'names') as picked (value)
           where picked.value ->> 'meaning' is not null),
  'en Star, ro Mare', 'a meaning without a translation shows in English and says so');

-- A page speaks of meanings and uncertain origins only when one of its names has one.
select is(public.character_names_page('first', 'en', 'japanese') -> 'has_meanings', 'true'::jsonb,
  'a language says that its names have meanings');
select is(public.character_names_page('first', 'en', 'swedish') -> 'has_meanings', 'false'::jsonb,
  'a language without a meaning says so, also when another language has some');
select is(public.character_names_list('first', 'en', 'swedish', 'b', 1) -> 'has_meanings', 'false'::jsonb,
  'and so does one page of a list');
select is(public.character_names_page('first', 'en') - 'languages' - 'names' - 'card' - 'list' - 'language'
    - 'language_count' - 'has_last_names' - 'has_other_kind' - 'is_worth_listing',
  '{"has_meanings": true, "has_uncertain": false}'::jsonb, 'the main page speaks for every name');

-- Step 5: the sitemap.
select pg_temp.become('postgres');
select is((select string_agg(path, ' ' order by path) from public.character_name_sitemap_paths()
           where path not like '/ro/%'), '/character-last-names /character-names /character-names/japanese',
  'the sitemap has each kind''s main page and the language whose names say something');
select is((select count(*)::integer from public.character_name_sitemap_paths() where path like '/ro/%'), 0,
  'and no page in a language its meanings aren''t translated into');

-- Step 6: the order of the languages. Ö is the last letter in Swedish and an O with dots in German.
update public.name_languages set words = words || jsonb_build_object(
  'sv', jsonb_build_object('label', case slug when 'swedish' then 'Österländska' else 'Zulu' end),
  'de', jsonb_build_object('label', case slug when 'swedish' then 'Österländska' else 'Zulu' end),
  'da', jsonb_build_object('label', case slug when 'swedish' then 'Øvresorbisk' else 'Zulu' end));
insert into public.name_languages (slug, label, words) values ('not-known', 'Not known', '{}');
insert into public.character_name_languages (name_id, language_slug, kind)
select id, 'not-known', kind from public.character_names where name = 'Ta';
select public.refresh_character_names();
create function pg_temp.languages_in(page_language text) returns text language sql as $$
  select string_agg(listed.value ->> 'slug', ' ' order by listed.place)
  from jsonb_array_elements(public.character_names_page('first', page_language) -> 'languages')
    with ordinality as listed (value, place);
$$;
select is(pg_temp.languages_in('sv'), 'japanese swedish not-known', 'in Swedish Ö comes after Z, and names without a language come last');
select is(pg_temp.languages_in('da'), 'japanese swedish not-known', 'in Danish Ø comes after Z');
select is(pg_temp.languages_in('de'), 'swedish japanese not-known', 'in German Ö stands beside O');
select ok(public.character_names_list('first', 'de', 'not-known', 't', 1) is not null or
  public.character_names_list('first', 'de', 'not-known', '', 1) is not null, 'names without a language have a page from the first name on');

select * from finish();
rollback;

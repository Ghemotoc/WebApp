-- Database tests for last names for characters (S1-E3-34).
-- What it proves:
-- - without last names their pages don't exist, nothing says that they do, and the sitemap has none;
-- - a visitor reads the last names' pages, and no first name ever stands on one;
-- - a language's page says whether the other kind has a page for that language, in both directions;
-- - the sitemap lists the pages of both kinds, each at its own address and by the same rule;
-- - a last name that is taken out leaves every list, and its language closes its page when too few stay;
-- - denied: a member still can't read the sitemap's helper.
-- Test data: invented names in two languages. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(17);

create function pg_temp.become(persona_role text) returns void language sql as $$
  select set_config('role', persona_role, true), set_config('request.jwt.claims', '', true);
$$;
-- The phrases of a language in English and Romanian.
create function pg_temp.words_for(english text) returns jsonb language sql as $$
  select jsonb_object_agg(site.code, jsonb_build_object('label', site.code || ' ' || english,
    'names', english, 'first_one', english, 'first_many', english, 'last_one', english, 'last_many', english))
  from unnest(array['en', 'ro']) as site (code);
$$;


-- Step 1: first names in Swedish and Japanese, and no last names.
delete from public.character_names;
delete from public.name_languages;
delete from public.name_meaning_words;
insert into public.name_languages (slug, label, words, code, site_language, alphabet, own_letters) values
  ('swedish', 'Swedish', pg_temp.words_for('Swedish'), 'sv', 'sv', '{}', '{}'),
  ('japanese', 'Japanese', pg_temp.words_for('Japanese'), 'ja', null, '{}', '{}');
insert into public.character_names (kind, name)
select 'first', start || chr(97 + number) from unnest(array['S', 'J']) as start, generate_series(0, 19) as number;
insert into public.character_name_languages (name_id, language_slug, kind)
select id, case when name like 'S_' then 'swedish' else 'japanese' end, kind from public.character_names;
select public.refresh_character_names();

select pg_temp.become('anon');
select is(public.character_names_page('last', 'en'), null, 'without last names their page is missing');
select is(public.character_names_page('first', 'en', 'swedish') -> 'has_last_names', 'false'::jsonb, 'and nothing leads there');
select is(public.character_names_page('first', 'en', 'swedish') -> 'has_other_kind', 'false'::jsonb, 'nor from a language');
select pg_temp.become('postgres');
select is((select count(*)::integer from public.character_name_sitemap_paths() where path like '%last-names%'), 0,
  'and the sitemap names none of their pages');

-- Step 2: twenty last names in Swedish, all with a meaning in English; none in Japanese.
insert into public.character_names (kind, name) select 'last', 'L' || chr(97 + number) from generate_series(0, 19) as number;
insert into public.character_name_languages (name_id, language_slug, kind)
select id, 'swedish', kind from public.character_names where kind = 'last';
insert into public.name_meaning_words (texts) values ('{"en": "twig"}');
insert into public.character_name_meanings (name_id, word_id, position)
select names.id, words.id, 1 from public.character_names as names cross join public.name_meaning_words as words
where names.kind = 'last';
select public.refresh_character_names();

select pg_temp.become('anon');
select is(public.character_names_page('last', 'en') ->> 'language_count', '1', 'a visitor reads the last names'' main page');
select ok(not exists (select 1 from jsonb_array_elements(public.character_names_page('last', 'en') -> 'names') as shown (value)
                      where shown.value ->> 'name' not like 'L_'), 'it shows last names only');
select is(public.character_names_page('first', 'en', 'swedish') -> 'has_other_kind', 'true'::jsonb,
  'Swedish first names lead to Swedish last names');
select is(public.character_names_page('last', 'en', 'swedish') -> 'has_other_kind', 'true'::jsonb, 'and back');
select is(public.character_names_page('first', 'en', 'japanese') -> 'has_other_kind', 'false'::jsonb,
  'Japanese has no page of last names, and says so');
select is(public.character_names_page('last', 'en', 'japanese'), null, 'denied: a page for a language without last names');
select is(public.character_names_page('last', 'en') -> 'has_other_kind', 'false'::jsonb, 'the main page belongs to no language');

-- Step 3: the sitemap.
select pg_temp.become('postgres');
select is((select string_agg(path, ' ' order by path) from public.character_name_sitemap_paths()),
  '/character-last-names /character-last-names/swedish /character-names',
  'each kind has its main page, and a language once its names say something');
select pg_temp.become('authenticated');
select throws_ok($$select * from public.character_name_sitemap_paths()$$, '42501', null,
  'denied: a member reads the sitemap''s helper');

-- Step 4: last names that are taken out (S1-E3-40), the way scripts/names/load-names.sql does it.
select pg_temp.become('postgres');
delete from public.character_names where kind = 'last' and lower(name) = lower('LA');
select public.refresh_character_names();
select is((select count(*)::integer from public.character_name_languages where kind = 'last'), 19,
  'a last name that is taken out leaves the list of its language');
select is((select last_names from public.name_languages where slug = 'swedish'), 19, 'and is no longer counted');
select ok(not exists (select 1 from public.character_name_meanings as meanings
                      where not exists (select 1 from public.character_names where id = meanings.name_id)),
  'and leaves no meaning behind');
delete from public.character_names where kind = 'last';
select public.refresh_character_names();
select pg_temp.become('anon');
select is(public.character_names_page('last', 'en', 'swedish'), null, 'a language without its last names has no page for them');

select * from finish();
rollback;

-- Database tests for a translation under an open license (story S1-E5-40, migration 101607).
-- What it proves:
-- - the license's name comes from its link: CC BY, CC BY-SA and CC0 are known, NC, ND and every
--   other address are not;
-- - an admin saves such a translation with its translator, and the story page gets the credit;
-- - the save is refused without the license, with a license that isn't open, and without the
--   translator, except for CC0; the table refuses the same when somebody writes past the form;
-- - a moderator and a member can't save one (denied), the admin can (allowed);
-- - a text in the language of its original is no translation: zh-TW and lzh are Chinese;
-- - any other translation has no license, also when the form still held a link;
-- - it may be downloaded wherever its original is free, and the file gets the license (LEGAL).
-- Test data: the seed persona "teacher" stands in for the classics account (the setting is
-- pointed at it inside this transaction, which is rolled back).
begin;

create extension if not exists pgtap with schema extensions;

select plan(35);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'postgres', true);
$$;
create temporary table saved (author_id uuid, story_id uuid);
grant all on saved to authenticated;
insert into saved default values;
-- The details staff type for an English translation of a French tale, plus what a test adds.
create function pg_temp.details(extra jsonb) returns jsonb language sql as $$
  select jsonb_build_object('title', 'The Lamp of the Quay', 'blurb', 'A lamp nobody lights.',
    'author_id', (select author_id from saved), 'kind', 'short_story', 'original_language', 'fr',
    'language_code', 'en', 'category_slug', 'fiction', 'rating', 'all_ages',
    'source_title', 'The Lamp of the Quay', 'source_url', 'https://en.wikisource.org/wiki/Lamp') || extra;
$$;
grant execute on all functions in schema pg_temp to authenticated;
update public.settings set value = '"teacher"'::jsonb where key = 'classics_account_handle';

/* ---------- 1. The name of a license ---------- */

select is(public.open_licence_name('https://creativecommons.org/licenses/by/4.0/'), 'CC BY 4.0', 'CC BY 4.0 is known');
select is(public.open_licence_name('https://creativecommons.org/licenses/by-sa/3.0/ro/'), 'CC BY-SA 3.0 RO',
  'an older license of one country keeps the country in its name');
select is(public.open_licence_name('https://creativecommons.org/publicdomain/zero/1.0/'), 'CC0 1.0', 'CC0 is known');
select is(public.open_licence_name('https://creativecommons.org/licenses/by-nc/4.0/'), null, 'NC is not an open license here');
select is(public.open_licence_name('https://creativecommons.org/licenses/by-nd/4.0/'), null, 'ND is not an open license here');
select is(public.open_licence_name('https://example.com/licenses/by/4.0/'), null, 'another site is not a license');

/* ---------- 2. Who may save one ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
update saved set author_id = public.admin_add_classic_author('Odette Quai', 1890);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_save_classic_work(pg_temp.details('{}')) $$, '42501', null,
  'denied: a moderator can''t save a classic');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.admin_save_classic_work(pg_temp.details('{}')) $$, '42501', null,
  'denied: a member can''t save a classic');

/* ---------- 3. A half credit is refused, with a hint for the form ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
create function pg_temp.hint_of(extra jsonb) returns text language plpgsql as $$
declare given_hint text;
begin
  perform public.admin_save_classic_work(pg_temp.details(extra));
  return 'saved';
exception when check_violation then
  get stacked diagnostics given_hint = pg_exception_hint;
  return given_hint;
end;
$$;
select is(pg_temp.hint_of('{"translation_rights": "open_licence", "translator_name": "Mira Lane"}'),
  'translation_licence_missing', 'refused without the license');
select is(pg_temp.hint_of('{"translation_rights": "open_licence", "translator_name": "Mira Lane",
  "translation_licence_url": "https://creativecommons.org/licenses/by-nc/4.0/"}'),
  'translation_licence_missing', 'refused with a license that isn''t open');
select is(pg_temp.hint_of('{"translation_rights": "open_licence", "translator_name": " ",
  "translation_licence_url": "https://creativecommons.org/licenses/by/4.0/"}'),
  'open_licence_translator_missing', 'refused without the translator');

/* ---------- 4. A whole credit is saved and reaches the page ---------- */

update saved set story_id = (public.admin_save_classic_work(pg_temp.details(
  '{"translation_rights": "open_licence", "translator_name": "Mira Lane",
    "translation_licence_url": " https://creativecommons.org/licenses/by-sa/4.0/ "}')) ->> 'story_id')::uuid;
select pg_temp.sign_out();
select is((select translation_licence_url from public.classic_works where story_id = (select story_id from saved)),
  'https://creativecommons.org/licenses/by-sa/4.0/', 'allowed: an admin saves the license, without the spaces');
select is(public.story_classic_author((select story_id from saved)) ->> 'translator_name', 'Mira Lane',
  'the story page gets the translator');
select is(public.story_classic_author((select story_id from saved)) ->> 'translation_licence_name', 'CC BY-SA 4.0',
  'the story page gets the license''s name');
select is(public.story_classic_author((select story_id from saved)) ->> 'translation_licence_url',
  'https://creativecommons.org/licenses/by-sa/4.0/', 'and its link');
select is((select public.story_edition_json(stories) ->> 'translation_licence_name' from public.stories
    where id = (select story_id from saved)), 'CC BY-SA 4.0', 'the edition facts name the license too');
select is(public.classic_work_json((select story_id from saved)) ->> 'translation_licence_url',
  'https://creativecommons.org/licenses/by-sa/4.0/', 'the staff form reads the link back');

/* ---------- 5. The download: the license opens the translation, not the original ---------- */

select is(public.classic_translator_download_problem((select story_id from saved), '{}', 2027), null,
  'the translator of an open-license translation stands in nobody''s way');
update public.classic_works set translator_died_year = 2001 where story_id = (select story_id from saved);
select is(public.classic_translator_download_problem((select story_id from saved), '{}', 2027), null,
  'not even one who died in 2001, because the license holds in every country');
update public.classic_authors set died_year = 1990 where id = (select author_id from saved);
select is(public.classic_writer_download_problem((select story_id from saved), '{}', 2027), 'writer',
  'but an original that isn''t free still has no download');
update public.classic_authors set died_year = 1890 where id = (select author_id from saved);
select is(public.classic_writer_download_problem((select story_id from saved), '{}', 2027), null,
  'and a free one has');
update public.classic_works set translation_rights = 'signed_licence', translation_licence_url = null
  where story_id = (select story_id from saved);
select is(public.classic_translator_download_problem((select story_id from saved), '{}', 2027), 'translation',
  'a license signed with us is still no');
update public.classic_works set translation_rights = 'open_licence',
  translation_licence_url = 'https://creativecommons.org/licenses/by-sa/4.0/'
  where story_id = (select story_id from saved);

/* ---------- 6. The table itself refuses a half credit ---------- */

select throws_ok($$ update public.classic_works set translation_licence_url = null
  where story_id = (select story_id from saved) $$, '23514', null, 'the table refuses an open license without its link');
select throws_ok($$ update public.classic_works set translator_name = null
  where story_id = (select story_id from saved) $$, '23514', null, 'the table refuses CC BY-SA without the translator');
select throws_ok($$ update public.classic_works set translation_rights = 'public_domain'
  where story_id = (select story_id from saved) $$, '23514', null, 'the table refuses a license on any other translation');

/* ---------- 7. CC0, and any other translation ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select lives_ok($$ select public.admin_save_classic_work(pg_temp.details('{"translation_rights": "open_licence",
  "translation_licence_url": "https://creativecommons.org/publicdomain/zero/1.0/"}'), (select story_id from saved)) $$,
  'CC0 needs no translator''s name');
select lives_ok($$ select public.admin_save_classic_work(pg_temp.details('{"translation_rights": "public_domain",
  "translator_name": "Mira Lane", "translator_died_year": 1901,
  "translation_licence_url": "https://creativecommons.org/licenses/by/4.0/"}'), (select story_id from saved)) $$,
  'a public-domain translation saves as before, also when the form still held a link');
select pg_temp.sign_out();
select is(public.story_classic_author((select story_id from saved)) -> 'translation_licence_name', 'null'::jsonb,
  'and it has no license on its page');

/* ---------- 8. A text in the language of its original is no translation (CLASSICS, 27 Dec 2026) ---------- */

select ok(public.is_language_of_original('zh-TW', 'zh'), 'Chinese as written in Taiwan is Chinese');
select ok(public.is_language_of_original('lzh', 'zh'), 'and so is classical Chinese');
select ok(public.is_language_of_original('pt-BR', 'pt'), 'Portuguese as written in Brazil is Portuguese');
select ok(public.is_language_of_original('fil', 'fil'), 'a language with three letters is compared whole');
select ok(not public.is_language_of_original('zh-TW', 'ru'), 'a Russian work in Chinese is a translation');
select ok(not public.is_language_of_original('fil', 'fi'), 'and Filipino is not Finnish');
update public.stories set language_code = 'lzh' where id = (select story_id from saved);
update public.classic_works set original_language = 'zh' where story_id = (select story_id from saved);
select ok((select public.edition_is_original(stories) from public.stories where id = (select story_id from saved)),
  'the story page calls a classical Chinese text an original');

select * from finish();
rollback;

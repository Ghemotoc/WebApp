-- Database tests: a page for each classic writer with three works or more (S1-E5-17; Robert,
-- 26 Dec 2026). Migration 20270205101601_s1_e5_17_writer_pages.
-- What it proves:
-- - three works make a page; two, a collection and an unknown address don't;
-- - a new name such as "Traditional (Danish)" is marked as a collection by itself;
-- - works are the different titles in the language that has the most, so translations and two
--   editions of one title count once;
-- - a book that is hidden in the reader's country, or rated above the reader's age, neither counts
--   nor shows; the database decides (allowed and denied);
-- - the byline carries the page's address exactly when this reader finds the page;
-- - the page brings the texts in every language and leaves "Start here" out of the kinds;
-- - the sitemap lists the pages a visitor in the United States can open;
-- - nobody reads the kept lines or runs their job from the app.
-- Test data: made up, rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(39);

/* ---------- The readers and the books ---------- */

-- Signs a persona in (null: a visitor), from a country with a genuine token (null: not known).
select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';
create function pg_temp.read_as(persona text, country text default null) returns void language sql as $$
  select set_config('request.jwt.claims', case when persona is null then '{"role": "anon"}'
      else json_build_object('sub', (select id from public.profiles where handle = persona),
        'role', 'authenticated')::text end, true),
    set_config('request.headers', (case when country is null then '{}'::jsonb
      else jsonb_build_object('x-viewer-country', token || '.'
        || encode(extensions.hmac(token, 'test-signup-secret', 'sha256'), 'hex')) end)::text, true)
  from (select 'v1.' || country || '.' || extract(epoch from now())::bigint as token) as parts;
$$;

create function pg_temp.book(number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-9702-' || lpad(number::text, 12, '0'))::uuid;
$$;
create function pg_temp.writer(address text) returns uuid language sql as $$
  select id from public.classic_authors where slug = address;
$$;
insert into public.classic_authors (name, slug, is_collection) values
  ('Ana Trei', 'ana-trei-702', false), ('Dan Doi', 'dan-doi-702', false),
  ('Ion Limbi', 'ion-limbi-702', false), ('Eva Matur', 'eva-matur-702', false),
  ('Gil Ascuns', 'gil-ascuns-702', false), ('Traditional (702)', 'traditional-702', false);

-- Adds one published book with one chapter.
create function pg_temp.add_book(number integer, address text, book_title text, language text default 'ro',
  book_rating public.story_rating default 'all_ages', hidden text[] default '{}', kind text default 'novel',
  edition_of integer default null)
returns void language plpgsql as $$
begin
  insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
    first_published_at, last_chapter_published_at, classic_author_id, hidden_in_countries, edition_of_story_id)
  values (pg_temp.book(number), '00000000-0000-4000-8000-000000000001', 'book702-' || number, book_title,
    language, (select id from public.categories where slug = 'fiction'), book_rating, now(), now(),
    pg_temp.writer(address), hidden, pg_temp.book(edition_of));
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at,
    translation_of_chapter_id)
  values (pg_temp.book(number), '00000000-0000-4000-8000-000000000001', 'b702' || lpad(number::text, 4, '0'),
    1, 'Unu', 'x', 1, 'published', 'Unu', 'Un capitol.', 2, now(),
    (select id from public.chapters where story_id = pg_temp.book(edition_of)));
  if edition_of is null then
    insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
      added_by_user_id)
    values (pg_temp.book(number), kind::public.classic_kind, language, 'Made up', 'https://example.com/702',
      '00000000-0000-4000-8000-000000000001');
  end if;
end;
$$;
-- The same work the job does every 10 minutes.
create function pg_temp.write_lines() returns void language sql as $$
  select public.refresh_story_row_entries();
  select public.refresh_classic_author_totals();
$$;
-- What a reader gets: the number of works on the page (null: no page), and the byline's address.
create function pg_temp.works_on(address text) returns integer language sql as $$
  select (public.classic_author_page(address) ->> 'works_count')::integer;
$$;
create function pg_temp.byline(number integer) returns text language sql as $$
  select public.story_classic_author(pg_temp.book(number)) ->> 'slug';
$$;

-- Ana: three works, one of them a poem. Dan: two. Traditional: three.
select pg_temp.add_book(1, 'ana-trei-702', 'Prima carte');
select pg_temp.add_book(2, 'ana-trei-702', 'A doua carte');
select pg_temp.add_book(3, 'ana-trei-702', 'Un poem', kind => 'poem');
select pg_temp.add_book(4, 'dan-doi-702', 'Prima carte');
select pg_temp.add_book(5, 'dan-doi-702', 'A doua carte');
select pg_temp.add_book(6, 'traditional-702', 'Un cântec');
select pg_temp.add_book(7, 'traditional-702', 'Alt cântec');
select pg_temp.add_book(8, 'traditional-702', 'Al treilea cântec');
-- Ion: one book in three languages under three titles, not linked, as the classics load them.
select pg_temp.add_book(9, 'ion-limbi-702', 'Cartea');
select pg_temp.add_book(10, 'ion-limbi-702', 'The Book', 'en');
select pg_temp.add_book(11, 'ion-limbi-702', 'Le Livre', 'fr');
-- Eva: two books for everyone and one from 16.
select pg_temp.add_book(12, 'eva-matur-702', 'Prima carte');
select pg_temp.add_book(13, 'eva-matur-702', 'A doua carte');
select pg_temp.add_book(14, 'eva-matur-702', 'Cartea neagră', book_rating => '16_plus');
-- Gil: three books, one of them hidden in Germany and in the United States.
select pg_temp.add_book(15, 'gil-ascuns-702', 'Prima carte');
select pg_temp.add_book(16, 'gil-ascuns-702', 'A doua carte');
select pg_temp.add_book(17, 'gil-ascuns-702', 'A treia carte', hidden => array['DE', 'US']);
select pg_temp.write_lines();

/* ---------- 1. Who has a page ---------- */

select pg_temp.read_as(null);
select is(pg_temp.works_on('ana-trei-702'), 3, 'a writer with three works has a page that says three');
select is(pg_temp.byline(1), 'ana-trei-702', 'and the byline of a book carries its address');
select is(public.classic_author_page('dan-doi-702'), null, 'a writer with two works has no page');
select is(pg_temp.byline(4), null, 'and the byline carries no address');
select is(public.classic_author_page('traditional-702'), null, 'a collection has no page, whatever it holds');
select is(pg_temp.byline(6), null, 'and its byline carries no address');
select is(public.classic_author_page('nobody-702'), null, 'an unknown address has no page');
select is((public.story_classic_author(pg_temp.book(6)) ->> 'classics_count')::integer, 3,
  'the card of a collection still counts its books');

select is((select is_collection from public.classic_authors where slug = 'traditional-702'), true,
  'a new writer called "Traditional (…)" is marked as a collection by itself');
select is((select array_agg(name order by name) from unnest(array['Anonymous (Arabic)', 'Hindu scripture',
    'Unknown lyricist', 'Folke Filbyter', 'Ana Scripturescu', 'Émile Zola']) as names (name)
  where public.classic_author_name_is_collection(name)), array['Anonymous (Arabic)', 'Hindu scripture', 'Unknown lyricist'],
  'names of a tradition are told from names of people');
update public.classic_authors set is_collection = false where slug = 'traditional-702';
select is((select is_collection from public.classic_authors where slug = 'traditional-702'), false,
  'staff can take the mark off and it stays off');
update public.classic_authors set is_collection = true where slug = 'traditional-702';

/* ---------- 2. Translations and editions count once ---------- */

select is(public.classic_author_page('ion-limbi-702'), null,
  'one book in three languages is one work, so there is no page');
select pg_temp.add_book(18, 'ion-limbi-702', 'Second Book', 'en');
select pg_temp.add_book(19, 'ion-limbi-702', 'the  BOOK', 'en');
select is(public.classic_author_page('ion-limbi-702'), null,
  'two books under one title are one work, whatever the capitals and spaces');
select pg_temp.add_book(20, 'ion-limbi-702', 'Third Book', 'en');
select is(pg_temp.works_on('ion-limbi-702'), 3,
  'the third different title in one language makes the page, and it says three, not five');
select is(pg_temp.byline(9), null, 'the byline follows at the next run of the job');
select pg_temp.write_lines();
select is(pg_temp.byline(9), 'ion-limbi-702', 'and then it carries the address, without anybody doing anything');
-- An English edition linked to a Romanian book: the reader sees one of them, English counts four.
select pg_temp.add_book(21, 'ana-trei-702', 'First Book', 'en', edition_of => 1);
select is(pg_temp.works_on('ana-trei-702'), 3, 'a linked language edition adds no work');

/* ---------- 3. Country and age ---------- */

select pg_temp.read_as(null, 'FR');
select is(pg_temp.works_on('gil-ascuns-702'), 3, 'allowed: a reader in France finds the page');
select is(pg_temp.byline(15), 'gil-ascuns-702', 'and the link to it');
select pg_temp.read_as(null, 'DE');
select is(public.classic_author_page('gil-ascuns-702'), null,
  'denied: in Germany, where one of the three is hidden, there is no page');
select is(pg_temp.byline(15), null, 'and no link to it');
select pg_temp.add_book(22, 'gil-ascuns-702', 'A patra carte');
select is(pg_temp.works_on('gil-ascuns-702'), 3, 'with a fourth book the page in Germany says three');
select is((select count(*)::integer from jsonb_array_elements(public.browse_stories('classic_author',
    pg_temp.writer('gil-ascuns-702')::text) -> 'stories') as story where story ->> 'slug' = 'book702-17'), 0,
  'and its list leaves the hidden book out');
delete from public.chapters where story_id = pg_temp.book(22);
delete from public.classic_works where story_id = pg_temp.book(22);
delete from public.stories where id = pg_temp.book(22);

select pg_temp.read_as('teen_17');
select is(pg_temp.works_on('eva-matur-702'), 3, 'allowed: at 17, a book from 16 counts');
select is(pg_temp.byline(12), 'eva-matur-702', 'and the byline carries the address');
select pg_temp.read_as('kid_14_ok');
select is(public.classic_author_page('eva-matur-702'), null, 'denied: at 14 it doesn''t, so there is no page');
select is(pg_temp.byline(12), null, 'and no link to it');

/* ---------- 4. What the page brings ---------- */

update public.classic_authors set best_story_id = pg_temp.book(3),
  bio_views = '{"en": "A made-up writer.", "ro": "O scriitoare inventată."}', lede_views = '{"en": "Made up"}'
where slug = 'ana-trei-702';
select pg_temp.read_as(null);
select is(public.classic_author_page('ana-trei-702') -> 'texts',
  '{"en": {"bio": "A made-up writer.", "lede": "Made up"}, "ro": {"bio": "O scriitoare inventată."}}'::jsonb,
  'the texts come in every language they are written in');
select is(public.classic_author_page('ion-limbi-702') -> 'texts', '{}'::jsonb,
  'a writer without a biography has no texts, not empty ones');
select is(public.classic_author_page('ana-trei-702') #>> '{best,slug}', 'book702-3',
  'staff''s pick is the work to start with');
select is(public.classic_author_page('ana-trei-702') -> 'kinds', '[{"kind": "novel", "count": 2}]'::jsonb,
  'the kinds count the other works only');
select is(public.story_classic_author((select id from public.stories where title = 'Un poem' limit 1)) ->> 'work_kind', 'poem',
  'a card says which kind of work it is, for the line under its cover');

/* ---------- 5. The sitemap ---------- */

select pg_temp.write_lines();
select is((select array_agg(path order by path) from public.sitemap_entries() where path like '/authors/%-702'),
  array['/authors/ana-trei-702', '/authors/ion-limbi-702'],
  'the sitemap lists the pages a visitor in the United States finds');

/* ---------- 6. The kept lines ---------- */

select is((select count(*)::integer from public.classic_author_totals
           where author_id = pg_temp.writer('gil-ascuns-702')), 3,
  'a writer has one line, and one more for each country where a book is hidden');
select is(public.refresh_classic_author_totals(), 0, 'a second run changes nothing (allowed: classic_author_totals_select_nobody, for the job alone)');
update public.stories set deleted_at = now() where id = pg_temp.book(3);
select pg_temp.write_lines();
select is(pg_temp.byline(1), null, 'when a third work goes, the link goes too');
set local role authenticated;
select throws_ok('select * from public.classic_author_totals', '42501', null,
  'denied: classic_author_totals_select_nobody (a member can''t read the lines)');
select throws_ok('select public.refresh_classic_author_totals()', '42501', null,
  'a member can''t run the job');
set local role anon;
select lives_ok($$ select public.classic_author_page('ana-trei-702') $$, 'a visitor may ask for a page');
reset role;

select * from finish();
rollback;

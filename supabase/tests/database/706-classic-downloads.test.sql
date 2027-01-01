-- Database tests: which classics a reader may download (S1-E5-31; Robert, 26 Dec 2026; the rules
-- about rights: Laura, 26 Dec 2026). Migration 20270205101606_s1_e5_31_classic_downloads.
-- What it proves:
-- - no download without the switch, without a check, for a member's story or for an unknown source;
-- - Laura's rules for sources, writers, old texts and translations, on both sides of a New Year;
-- - a changed text (edited, reordered, taken back, deleted, hidden by staff) closes the book;
-- - the same answer as the reader: country, age, a hidden book, an 18+ chapter;
-- - a source that must not be named never comes out;
-- - only the loader writes a check, and only for the text that is there now.
-- Test data: made up, rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(77);

-- The seed personas: 01 is adult_writer, 09 is admin, 10 is moderator.
create function pg_temp.sign_in(persona_number text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub',
      '00000000-0000-4000-8000-0000000000' || persona_number, 'role', 'authenticated')::text, true),
    set_config('role', 'authenticated', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "anon"}', true), set_config('role', 'anon', true);
$$;
create function pg_temp.as_loader() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'postgres', true);
$$;
create function pg_temp.book(number integer) returns uuid language sql immutable as $$
  select ('00000706-0000-4000-8000-' || lpad(number::text, 12, '0'))::uuid;
$$;
create function pg_temp.chapter(number integer, place integer) returns uuid language sql as $$
  select id from public.chapters where code = 'c706' || lpad(number::text, 3, '0') || place;
$$;

insert into public.classic_authors (name, slug, died_year) values
  ('Ana Veche', 'ana-veche-706', 1890), ('Ion Pragul', 'ion-pragul-706', 1956), ('Eva Vie', 'eva-vie-706', null);
insert into public.classic_authors (name, slug, is_collection) values ('Traditional (706)', 'traditional-706', true);

-- One classic with two chapters; the details can be changed afterwards.
create function pg_temp.add_book(number integer, address text default 'ana-veche-706',
  source text default 'https://ro.wikisource.org/wiki/Carte', book_language text default 'ro',
  first_language text default 'ro', first_year integer default 1880)
returns void language plpgsql as $$
begin
  insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
    first_published_at, last_chapter_published_at, classic_author_id)
  values (pg_temp.book(number), '00000000-0000-4000-8000-000000000001', 'book706-' || number, 'Cartea ' || number,
    book_language, (select id from public.categories where slug = 'fiction'), 'all_ages', now(), now(),
    (select id from public.classic_authors where slug = address));
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
    status, published_title, published_body, published_word_count, first_published_at)
  select pg_temp.book(number), '00000000-0000-4000-8000-000000000001', 'c706' || lpad(number::text, 3, '0') || place,
    place, 'Unu', 'x', 1, 'published', 'Capitolul ' || place, 'Text cu ș și ț, ' || place || '.', 4, now()
  from generate_series(1, 2) as place;
  insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
    first_published_year, added_by_user_id)
  values (pg_temp.book(number), 'novel', first_language, 'Ediția veche', source, first_year,
    '00000000-0000-4000-8000-000000000009');
end;
$$;
-- The loader's mark for the text that is there now.
create function pg_temp.mark(number integer, confirmed text[] default '{}') returns void language sql as $$
  select public.set_classic_download_check(pg_temp.book(number),
    public.classic_text_fingerprint(pg_temp.book(number)), true, null, confirmed);
$$;
create function pg_temp.answer(number integer) returns jsonb language sql as $$
  select public.classic_download('book706-' || number);
$$;
create function pg_temp.problem(number integer, on_day date default '2026-12-31') returns text language sql as $$
  select public.classic_download_rights_problem(pg_temp.book(number), on_day);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select pg_temp.add_book(1);

/* ---------- 1. The switch, the check and who may ask ---------- */

select is((select is_enabled from public.feature_flags where key = 'classic_downloads'), false,
  'the switch is off at first');
select pg_temp.mark(1);
select is(pg_temp.answer(1), null, 'a checked book has no download while the switch is off');
update public.feature_flags set is_enabled = true where key = 'classic_downloads';
select isnt(pg_temp.answer(1), null, 'and has one once it is on');
select pg_temp.sign_out();
select isnt(pg_temp.answer(1), null, 'a visitor may download it');
select pg_temp.sign_in('10');
select isnt(pg_temp.answer(1), null, 'and a member');
select pg_temp.as_loader();
select pg_temp.add_book(2);
select is(pg_temp.answer(2), null, 'a book without a check has none');
select public.set_classic_download_check(pg_temp.book(2), public.classic_text_fingerprint(pg_temp.book(2)),
  false, 'text_fault');
select is(pg_temp.answer(2), null, 'and neither has a book that failed it');
select pg_temp.mark(2);
select isnt(pg_temp.answer(2), null, 'a later check that passes replaces the one that failed');
select is(public.classic_download('no-such-book-706'), null, 'an unknown address answers null');
select is(public.classic_download_rights_problem((select id from public.stories
    where classic_author_id is null and deleted_at is null limit 1)), 'not_a_classic',
  'a member''s story never has a download');

/* ---------- 2. The facts for the publisher's page ---------- */

select is(pg_temp.answer(1) - 'version', jsonb_build_object(
    'page_text', 'cc_by_sa', 'source_title', 'Ediția veche', 'source_url', 'https://ro.wikisource.org/wiki/Carte',
    'licence_name', 'CC BY-SA 4.0', 'licence_url', 'https://creativecommons.org/licenses/by-sa/4.0/',
    'author', jsonb_build_object('name', 'Ana Veche', 'is_collection', false),
    'is_translation', false, 'original_language', 'ro', 'translator_name', null, 'first_published_year', 1880,
    'translation_licence_name', null, 'translation_licence_url', null),
  'a Wikisource book comes with its source, licence and writer');
select pg_temp.add_book(3, source => 'https://www.gutenberg.org/ebooks/706');
update public.classic_works set source_title = 'Project Gutenberg eBook 706' where story_id = pg_temp.book(3);
select pg_temp.mark(3);
select is(pg_temp.answer(3) ->> 'page_text', 'unnamed', 'a source that must not be named says so');
select ok(pg_temp.answer(3)::text !~* 'gutenberg', 'and its name and link never come out');

/* ---------- 3. The sources ---------- */

create function pg_temp.source_text(address text) returns text language sql as $$
  select page_text from public.classic_download_sources where id = public.classic_download_source_id(address);
$$;
select is(pg_temp.source_text('https://wikisource.org/wiki/X'), 'cc_by_sa', 'the site itself counts');
select is(pg_temp.source_text('https://www.zeno.org'), 'free_source', 'and with www, without a path');
select is(pg_temp.source_text('https://notwikisource.org/wiki/X'), null, 'a site that only ends the same doesn''t');
select is(pg_temp.source_text('https://wikisource.org.example.com/X'), null, 'nor one that only starts the same');
select is(pg_temp.source_text('https://wikisource.org@example.com/X'), null, 'nor a name in front of another site');
select is(pg_temp.source_text('https://example.com/https://wikisource.org/'), null, 'nor a name in the path');
select is(pg_temp.source_text('https://github.com/suttacentral/bilara-data/tree/x'), 'free_source',
  'on GitHub the folder counts');
select is(pg_temp.source_text('https://github.com/COST-ELTeC/ELTeC-rom'), 'cc_by', 'in capitals too');
select is(pg_temp.source_text('https://github.com/suttacentral/bilara-data-2/x'), null, 'a folder that only starts the same doesn''t');
select is(pg_temp.source_text('https://github.com/shabados/database'), 'none', 'a folder can say no');
select is(pg_temp.source_text('https://github.com/somebody/else'), null, 'and any other folder isn''t on the list');
select is(pg_temp.source_text(null), null, 'no source, no line');

select pg_temp.add_book(4, source => 'https://www.dbnl.org/tekst/x');
select is(pg_temp.problem(4), 'source', 'a source that says no gives no download');
update public.classic_works set source_url = 'https://example.com/x' where story_id = pg_temp.book(4);
select is(pg_temp.problem(4), 'source', 'and neither does a source that isn''t on the list');
select pg_temp.mark(4, array['public_domain_edition', 'licence_read', 'free_where_readable']);
select is(pg_temp.answer(4), null, 'whatever was confirmed for the book');
update public.classic_works set source_url = 'https://ebible.org/x' where story_id = pg_temp.book(4);
select is(pg_temp.problem(4), null, 'a Bible version marked as public domain may');
select pg_temp.mark(4, array['licence_read']);
select is(pg_temp.problem(4), 'source_unconfirmed', 'one without that mark may not');
update public.classic_works set source_url = 'https://github.com/COST-ELTeC/ELTeC-rom' where story_id = pg_temp.book(4);
select is(pg_temp.problem(4), null, 'an ELTeC text whose licence was read may');

/* ---------- 4. The writer, on both sides of a New Year ---------- */

select pg_temp.add_book(5, 'ion-pragul-706');
select is(pg_temp.problem(5, '2026-12-31'), 'writer', 'a writer who died in 1956 isn''t free in 2026');
select is(pg_temp.problem(5, '2027-01-01'), null, 'and is on 1 January 2027');
select pg_temp.add_book(6, 'eva-vie-706');
select is(pg_temp.problem(6), 'writer', 'a writer without a year of death gives no download');
select pg_temp.mark(6, array['free_where_readable']);
select is(pg_temp.problem(6), null, 'unless a checked country list hides the book where it isn''t free');

select pg_temp.add_book(7, 'traditional-706', first_year => 1927);
select pg_temp.mark(7, array['old_edition']);
select is(pg_temp.problem(7, '2026-12-31'), 'old_text', 'an unknown writer''s text of 1927 is too new in 2026');
select is(pg_temp.problem(7, '2027-01-01'), null, 'and old enough on 1 January 2027');
select pg_temp.mark(7);
select is(pg_temp.problem(7, '2027-01-01'), 'old_text', 'when nobody is named, somebody must confirm the edition''s age');
update public.classic_works set translator_name = 'Vasile Culegător', translator_died_year = 1956
where story_id = pg_temp.book(7);
select is(pg_temp.problem(7, '2027-01-01'), null, 'a named collector who died in 1956 is enough in 2027');
update public.classic_works set first_published_year = 1900 where story_id = pg_temp.book(7);
select is(pg_temp.problem(7, '2026-12-31'), 'translator', 'and not in 2026');
update public.classic_works set first_published_year = null, translator_died_year = 1900 where story_id = pg_temp.book(7);
select is(pg_temp.problem(7), 'old_text', 'without a year the answer is no');
select pg_temp.mark(7, array['ancient_work']);
select is(pg_temp.problem(7), null, 'unless the work is confirmed as ancient or medieval');

/* ---------- 5. Translations and the historical document ---------- */

select pg_temp.add_book(8, first_language => 'fr');
select is(pg_temp.problem(8), 'translation', 'a translation without its rights gives no download');
update public.classic_works set translation_rights = 'public_domain' where story_id = pg_temp.book(8);
select is(pg_temp.problem(8), 'translator', 'nor one that doesn''t name its translator');
select pg_temp.mark(8, array['translator_rights_ended']);
select is(pg_temp.problem(8), null, 'unless somebody confirmed that those rights ended');
update public.classic_works set translator_name = 'Petre Traducător', translator_died_year = 1955
where story_id = pg_temp.book(8);
select pg_temp.mark(8);
select is(pg_temp.problem(8), null, 'a translator who died in 1955 is free in 2026');
select is(pg_temp.answer(8) ->> 'translator_name', 'Petre Traducător', 'and the page names them');
select is(pg_temp.answer(8) -> 'is_translation', 'true'::jsonb, 'as a translation');
update public.classic_works set translator_died_year = null where story_id = pg_temp.book(8);
select is(pg_temp.problem(8), 'translator', 'one without a year of death isn''t');
update public.classic_works set translator_died_year = 1900, translation_rights = 'signed_licence'
where story_id = pg_temp.book(8);
select is(pg_temp.problem(8), 'translation', 'a licence to show a text isn''t one to hand out a file');
select pg_temp.add_book(9);
update public.stories set rating = '18_plus', context_note = 'extremist_historical' where id = pg_temp.book(9);
select is(pg_temp.problem(9), 'historical_note', 'a historical document has no download');

/* ---------- 6. A changed text closes the book ---------- */

-- The tests run in one transaction, where now() stands still. The trigger would give every change
-- the same time, so each step moves the chapter's clock itself, as a later transaction would.
create function pg_temp.reset_text() returns void language sql as $$
  update public.chapters set updated_at = updated_at - interval '1 day' where story_id = pg_temp.book(1);
  select pg_temp.mark(1);
$$;
alter table public.chapters disable trigger chapters_set_updated_at;
select pg_temp.reset_text();
select isnt(pg_temp.answer(1), null, 'open before the change');
alter table public.chapters enable trigger chapters_set_updated_at;
update public.chapters set published_body = 'Alt text.' where id = pg_temp.chapter(1, 1);
select is(pg_temp.answer(1), null, 'an edited chapter closes the book');
select throws_ok(format($$ select public.set_classic_download_check(%L, %L, true) $$, pg_temp.book(1),
    (select text_fingerprint from public.classic_download_checks where story_id = pg_temp.book(1))),
  '23514', 'The text changed since it was checked.', 'the old fingerprint is refused');
select pg_temp.mark(1);
select isnt(pg_temp.answer(1), null, 'a new check opens it again');
update public.chapters set position = 9 where id = pg_temp.chapter(1, 1);
select is(pg_temp.answer(1), null, 'a chapter in another place closes it');
select pg_temp.mark(1);
update public.chapters set status = 'draft' where id = pg_temp.chapter(1, 2);
select is(pg_temp.answer(1), null, 'a chapter taken back closes it');
update public.chapters set status = 'published' where id = pg_temp.chapter(1, 2);
select pg_temp.mark(1);
update public.chapters set deleted_at = now() where id = pg_temp.chapter(1, 2);
select is(pg_temp.answer(1), null, 'a deleted chapter closes it');
update public.chapters set deleted_at = null where id = pg_temp.chapter(1, 2);
select pg_temp.mark(1);
update public.stories set play_cast = '[{"name": "Ana", "note": ""}]' where id = pg_temp.book(1);
select is(pg_temp.answer(1), null, 'another list of characters closes it');
select pg_temp.mark(1);
update public.stories set blurb = 'Altă descriere.' where id = pg_temp.book(1);
select isnt(pg_temp.answer(1), null, 'another description doesn''t');

/* ---------- 7. The same answer as the reader ---------- */

insert into public.moderated_items (item_type, item_id, state, user_id, moderated_by_user_id, note)
values ('chapter', pg_temp.chapter(1, 1), 'hidden', '00000000-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000010', 'Test');
select pg_temp.sign_out();
select is(pg_temp.answer(1), null, 'a chapter that staff hid closes the whole book');
select pg_temp.as_loader();
update public.moderated_items set restored_at = now(), restored_by_user_id = moderated_by_user_id
where item_id = pg_temp.chapter(1, 1);
select pg_temp.sign_out();
select isnt(pg_temp.answer(1), null, 'and putting it back opens it');
select pg_temp.as_loader();
update public.stories set hidden_in_countries = array['MX'] where id = pg_temp.book(1);
update public.profiles set country_code = 'MX' where id = '00000000-0000-4000-8000-000000000010';
select pg_temp.sign_in('10');
select is(pg_temp.answer(1), null, 'a book hidden in the reader''s country has no download there');
-- S1-E5-51: a member who lives in another country; 734 tests a visitor, whose country must be known.
select pg_temp.sign_in('07');
select isnt(pg_temp.answer(1), null, 'and has one elsewhere');
select pg_temp.as_loader();
update public.stories set hidden_in_countries = '{}' where id = pg_temp.book(1);
update public.stories set visibility = 'unlisted' where id = pg_temp.book(1);
select is(pg_temp.answer(1), null, 'only a public book has a download');
update public.stories set visibility = 'public', deleted_at = now() where id = pg_temp.book(1);
select is(pg_temp.answer(1), null, 'and never a deleted one');
update public.stories set deleted_at = null where id = pg_temp.book(1);

-- S1-E5-40, migration 101607: 1,038 Chinese originals counted as translations.
select pg_temp.add_book(20, book_language => 'zh-TW', first_language => 'zh');
select pg_temp.mark(20);
select is(pg_temp.answer(20) ->> 'is_translation', 'false',
  'a Chinese original may be downloaded, and is no translation');
select pg_temp.add_book(21, book_language => 'zh-TW', first_language => 'ru');
select is(pg_temp.problem(21), 'translation', 'a Russian work in Chinese still needs its rights');

/* ---------- 8. The fingerprint, and who writes and reads the tables ---------- */

-- The shared case: scripts/classics/classic-downloads.test.ts works out the same value in Python.
select is(public.classic_text_fingerprint(pg_temp.book(2)),
  encode(sha256(convert_to('1:' || md5(E'Capitolul 1\nText cu ș și ț, 1.') || E'\n2:'
    || md5(E'Capitolul 2\nText cu ș și ț, 2.'), 'UTF8')), 'hex'),
  'the fingerprint follows its written recipe');
select throws_ok(format($$ select public.set_classic_download_check(%L, 'x', true) $$, pg_temp.book(706)),
  'P0002', null, 'a book that isn''t there is refused');
select throws_ok(format($$ select public.set_classic_download_check(%L, public.classic_text_fingerprint(%L), false) $$,
  pg_temp.book(2), pg_temp.book(2)), '23514', null, 'a no needs its reason');
select ok((select sum(books) from public.count_classic_downloads()) >= 9, 'the count covers the live classics');
select pg_temp.sign_in('09');
select ok((select count(*) from public.classic_download_checks) > 0,
  'allowed: classic_download_checks_select_staff lets an admin read the checks');
select ok((select count(*) from public.classic_download_sources) = 20,
  'allowed: classic_download_sources_select_staff lets an admin read the sources');
select throws_ok($$ select public.set_classic_download_check(pg_temp.book(2), 'x', true) $$, '42501', null,
  'even an admin can''t write a check');
select pg_temp.sign_in('01');
select is((select count(*) from public.classic_download_checks), 0::bigint,
  'denied: classic_download_checks_select_staff hides the checks from a member');
select is((select count(*) from public.classic_download_sources), 0::bigint,
  'denied: classic_download_sources_select_staff hides the sources from a member');

select * from finish();
rollback;

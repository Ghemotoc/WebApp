-- Database tests: a chapter opens once the reader's country is known (S1-E5-51; COUNTRY-1,
-- Robert, 21 Nov 2026). Migration 20270205101625_s1_e5_51_country_before_chapter.
-- What it proves:
-- - a story closed in some countries gives its text, its passages' comments, its download and its
--   print page to a visitor only from a known country where it is open;
-- - a member's own country counts when the connection sends none; the writer's own story always opens;
-- - a story that is open everywhere is as before, with or without a country;
-- - the book page, the lists and the link preview are as before;
-- - a shared passage's or picture's preview is given only for a story that is open everywhere;
-- - the page can tell "the country isn't known yet" from every other reason.
-- Allowed and denied for the three new functions; no new table or policy.
-- Test data: one classic with a text chapter and a picture, by adult_writer (01); teacher (07) reads.
-- Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(53);

create function pg_temp.sign_in(persona_number text) returns void language sql as $$
  select set_config('request.jwt.claims', json_build_object('sub',
      '00000000-0000-4000-8000-0000000000' || persona_number, 'role', 'authenticated')::text, true),
    set_config('role', 'authenticated', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '{"role": "anon"}', true), set_config('role', 'anon', true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'postgres', true);
$$;
-- The header the site sends with a request: a country signed the given seconds ago, or none.
create function pg_temp.connect_from(country text, age_seconds integer default 0) returns void
language sql as $$
  with signed as (
    select 'v1.' || country || '.' || (extract(epoch from now())::bigint - age_seconds)::text as words
  )
  select set_config('request.headers', case when country is null then '{}'
    else json_build_object('x-viewer-country', words || '.'
      || encode(extensions.hmac(words, 'test-signup-secret', 'sha256'), 'hex'))::text end, true)
  from signed;
$$;
-- What this reader gets, one answer for each way to the text.
create function pg_temp.reads() returns boolean language sql as $$
  select public.get_chapter('book-734', 'c7340001') is not null;
$$;
create function pg_temp.downloads() returns boolean language sql as $$
  select public.classic_download('book-734') is not null;
$$;
create function pg_temp.prints() returns boolean language sql as $$
  select public.cookbook_print('book-734') is not null;
$$;
create function pg_temp.passage() returns jsonb language sql as $$
  select public.get_shared_passage('book-734', 'c7340001', 1, 1);
$$;
create function pg_temp.picture() returns jsonb language sql as $$
  select public.get_shared_picture('book-734', 'c7340001', 2);
$$;
-- The internal functions behind comments, the kept place and sharing.
create function pg_temp.inside() returns integer language sql security definer as $$
  select (select count(*) from public.readable_chapter('book-734', 'c7340001'))::integer
    + (select count(*) from public.readable_chapter_for('book-734', 'c7340001'))::integer
    + (select count(*) from public.shareable_chapter('book-734', 'c7340001'))::integer;
$$;
create function pg_temp.listed() returns boolean language sql security definer as $$
  select exists (select 1 from public.listed_stories('new', null, null, null, null) as listed
                 where listed.slug = 'book-734');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The secret the Pages Function and the database share (as 393 sets it).
select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';

insert into public.classic_authors (name, slug, died_year) values ('Ana Veche', 'ana-veche-734', 1890);
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  first_published_at, last_chapter_published_at, classic_author_id)
values ('00000734-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', 'book-734', 'Cartea',
  'ro', (select id from public.categories where slug = 'fiction'), 'all_ages', now(), now(),
  (select id from public.classic_authors where slug = 'ana-veche-734'));
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000734-0000-4000-8000-000000000002', '00000734-0000-4000-8000-000000000001',
  '00000000-0000-4000-8000-000000000001', 'c7340001', 1, 'Unu', 'x', 1, 'published', 'Unu',
  E'Ploua peste oraș.\n\n![Un far în ceață](picture:00000734-0000-4000-8000-000000000003)', 3, now());
insert into public.picture_checks (id, user_id, bucket, path, kind, story_id, chapter_id, status, rights_confirmed_at)
values ('00000734-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000001', 'chapter-images',
  '00000734-0000-4000-8000-000000000002/a1.webp', 'chapter_picture', '00000734-0000-4000-8000-000000000001',
  '00000734-0000-4000-8000-000000000002', 'passed', now());
insert into public.classic_works (story_id, kind, original_language, source_title, source_url,
  first_published_year, added_by_user_id)
values ('00000734-0000-4000-8000-000000000001', 'novel', 'ro', 'Ediția veche',
  'https://ro.wikisource.org/wiki/Carte', 1880, '00000000-0000-4000-8000-000000000009');
update public.feature_flags set is_enabled = true where key = 'classic_downloads';
select public.set_classic_download_check('00000734-0000-4000-8000-000000000001',
  public.classic_text_fingerprint('00000734-0000-4000-8000-000000000001'), true, null);

/* ---------- 1. Open everywhere: as before, with or without a country ---------- */

select pg_temp.sign_out();
select pg_temp.connect_from(null);
select is(pg_temp.reads(), true, 'a visitor without a country reads a book that is open everywhere');
select is(pg_temp.downloads(), true, 'and downloads it');
select is(pg_temp.inside(), 3, 'and its comments, kept place and sharing work');
select isnt(pg_temp.passage(), null, 'a shared passage of it shows in a link');
select isnt(pg_temp.picture(), null, 'and a shared picture');
select is(public.story_needs_country('book-734'), false, 'and nothing waits for the country');
select pg_temp.connect_from('MD');
select is(pg_temp.reads(), true, 'a visitor with a country reads it too');
select pg_temp.sign_in('07');
select pg_temp.connect_from(null);
select is(pg_temp.prints(), true, 'a member prints it');

/* ---------- 2. Closed in Moldova: a visitor ---------- */

select pg_temp.as_owner();
update public.stories set hidden_in_countries = array['MD'] where slug = 'book-734';
select pg_temp.sign_out();
select pg_temp.connect_from(null);
select is(pg_temp.reads(), false, 'a visitor whose country isn''t known gets no chapter');
select is(pg_temp.downloads(), false, 'no download');
select is(pg_temp.inside(), 0, 'and no comments, kept place or sharing');
select is(public.story_needs_country('book-734'), true, 'the page learns that it waits for the country');
select is(public.story_unavailable_here('book-734'), false, 'and doesn''t say "not available here"');
select pg_temp.connect_from('SE');
select is(pg_temp.reads(), true, 'from Sweden the same visitor reads the chapter');
select is(pg_temp.downloads(), true, 'downloads the book');
select is(pg_temp.inside(), 3, 'and has the rest');
select is(public.story_needs_country('book-734'), false, 'nothing waits any more');
select pg_temp.connect_from('MD');
select is(pg_temp.reads(), false, 'from Moldova the visitor gets no chapter');
select is(pg_temp.downloads(), false, 'and no download');
select is(pg_temp.inside(), 0, 'and nothing of the rest');
select is(public.story_needs_country('book-734'), false, 'there the country is known');
select is(public.story_unavailable_here('book-734'), true, 'and is the reason');
select pg_temp.connect_from('SE', 7200);
select is(pg_temp.reads(), false, 'a country signed two hours ago counts as not known');
select is(public.story_needs_country('book-734'), true, 'so the page asks again');

/* ---------- 3. A member ---------- */

select pg_temp.sign_in('07');
select pg_temp.connect_from(null);
select is(pg_temp.reads(), true, 'a member who lives in Romania reads it when the connection sends no country');
select is(pg_temp.prints(), true, 'and prints it');
select is(public.story_needs_country('book-734'), false, 'their own country is enough');
select pg_temp.connect_from('MD');
select is(pg_temp.reads(), false, 'from Moldova the same member gets no chapter');
select is(pg_temp.prints(), false, 'and no print page');
select pg_temp.as_owner();
update public.profiles set country_code = 'MD' where id = '00000000-0000-4000-8000-000000000007';
select pg_temp.sign_in('07');
select pg_temp.connect_from(null);
select is(pg_temp.reads(), false, 'a member who lives in Moldova gets no chapter without a country');
select pg_temp.as_owner();
update public.profiles set country_code = null where id = '00000000-0000-4000-8000-000000000007';
select pg_temp.sign_in('07');
select is(pg_temp.reads(), false, 'a member with no country at all gets none either');
select is(pg_temp.prints(), false, 'and no print page');
select is(pg_temp.downloads(), false, 'and no download');
select is(public.story_needs_country('book-734'), true, 'their page asks again too');
select pg_temp.connect_from('SE');
select is(pg_temp.reads(), true, 'and the chapter opens once the connection says Sweden');

/* ---------- 4. The writer ---------- */

select pg_temp.as_owner();
update public.profiles set country_code = null where id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_in('01');
select pg_temp.connect_from(null);
select is(pg_temp.reads(), true, 'the writer opens their own story without a country');
select is(pg_temp.inside(), 3, 'with everything in it');
select is(public.story_needs_country('book-734'), false, 'and nothing waits');
select pg_temp.connect_from('MD');
select is(pg_temp.reads(), true, 'and from a country where it is closed');

/* ---------- 5. Links, the book page and the lists ---------- */

select pg_temp.sign_out();
select pg_temp.connect_from(null);
select is(pg_temp.passage(), null, 'a shared passage''s link shows no passage');
select is(pg_temp.picture(), null, 'a shared picture''s link shows no picture');
select pg_temp.connect_from('SE');
select is(pg_temp.passage(), null, 'from any country, because a link is read everywhere');
select is(pg_temp.picture(), null, 'the picture too');
select pg_temp.connect_from(null);
select isnt(public.get_link_preview('book-734', 'c7340001'), null, 'the usual link preview stays');
select isnt(public.get_story_page('book-734'), null, 'the book page opens as before');
select is(pg_temp.listed(), true, 'and the lists hold the book as before');
select is(public.get_chapter('book-734', 'nosuch01'), null, 'a chapter that doesn''t exist answers null');
select is(public.story_needs_country('no-such-story'), false, 'and an unknown book doesn''t wait for a country');

/* ---------- 6. Who may call the new functions ---------- */

select ok(has_function_privilege('anon', 'public.story_needs_country(text)', 'execute'),
  'allowed: a visitor asks whether the country is missing');
select ok(has_function_privilege('authenticated', 'public.story_needs_country(text)', 'execute'),
  'allowed: a member asks it');
select ok(not has_function_privilege('anon', 'public.reader_open_story(text)', 'execute'),
  'denied: a visitor can''t call the internal story function');
select ok(not has_function_privilege('authenticated', 'public.reader_open_story(text)', 'execute'),
  'denied: nor can a member');
select ok(not has_function_privilege('authenticated', 'public.country_settles_story(text[], uuid)', 'execute'),
  'denied: nor the small rule behind it');

select * from finish();
rollback;

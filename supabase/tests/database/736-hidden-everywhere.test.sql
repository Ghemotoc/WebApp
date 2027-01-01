-- Database tests for a book that is hidden in every country the site knows (S1-E5-50).
-- What it proves:
-- - the rule needs every country, not only many of them, and answers without a known country;
-- - for a visitor, a member and a visitor from a known country such a book is gone: its page, its
--   chapters, its preview, search, lists, its author's numbers, its shared plan, the sitemap, a
--   shared quote, other people's library and reading lists;
-- - a book hidden in some countries only stays as it was, also when the country isn't known;
-- - the writer and staff still open it, and staff can still restrict it;
-- - a shorter list brings it back.
-- Personas: adult_writer (…01, whose account holds the books), teacher (…07, a reader in Romania),
-- admin (…09, staff).
-- Test data: three classics by one invented author, made here; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(44);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
-- The header the app sends from a country, signed as server/signup-context.ts does, or none.
create function pg_temp.connect_from(country text) returns void language sql as $$
  select set_config('request.headers', case when country is null then '{}' else
    json_build_object('x-viewer-country', 'v1.' || country || '.' || extract(epoch from now())::bigint::text
      || '.' || encode(extensions.hmac('v1.' || country || '.' || extract(epoch from now())::bigint::text,
           'test-signup-secret', 'sha256'), 'hex'))::text end, true);
$$;
-- Whether a list holds the book (the lists are internal).
create function pg_temp.listed(list_kind text, list_key text) returns boolean
language sql security definer as $$
  select exists (select 1 from public.listed_stories(list_kind, list_key, null, null, null) as listed
                 where listed.slug = 'hidden-book-e550');
$$;
create function pg_temp.in_sitemap(address text) returns boolean language sql security definer as $$
  select exists (select 1 from public.sitemap_entries() where path = address);
$$;
create function pg_temp.hide_in(countries text[]) returns void language sql security definer as $$
  update public.stories set hidden_in_countries = countries where slug = 'hidden-book-e550';
  select public.refresh_story_row_entries();
  select public.refresh_classic_author_totals();
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';

insert into public.classic_authors (id, name, died_year, slug)
values ('00000000-0000-4000-9400-0000000e5500', 'Invented Author', 1889, 'invented-author-e550');
insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating,
  completion_status, first_published_at, last_chapter_published_at, classic_author_id)
select ('00000000-0000-4000-9000-0000000e550' || book.number)::uuid, '00000000-0000-4000-8000-000000000001',
  book.slug, book.title, 'A quiet book.', 'en', (select id from public.categories where slug = 'fiction'),
  'all_ages', 'completed', now() - interval '1 day', now() - interval '1 day',
  '00000000-0000-4000-9400-0000000e5500'
from (values (1, 'hidden-book-e550', 'The Lanternwick Ledger'),
             (2, 'open-book-e550', 'The Second Ledger'),
             (3, 'third-book-e550', 'The Third Ledger')) as book (number, slug, title);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'e550000' || right(stories.id::text, 1), 1, 'One', 'x', 120, 'published',
  'One', repeat('word ', 120), 120, now() - interval '1 day'
from public.stories where stories.classic_author_id = '00000000-0000-4000-9400-0000000e5500';
insert into public.story_plans (story_id, user_id, public_areas)
values ('00000000-0000-4000-9000-0000000e5501', '00000000-0000-4000-8000-000000000001', '{characters}')
on conflict (story_id) do update set public_areas = excluded.public_areas;
insert into public.library_entries (user_id, story_id, shelf)
values ('00000000-0000-4000-8000-000000000007', '00000000-0000-4000-9000-0000000e5501', 'saved');

/* ---------- 1. The rule ---------- */

select is(public.story_hidden_everywhere('{}', null), false, 'a book hidden nowhere is open');
select is(public.story_hidden_everywhere(array['US', 'RO'], null), false,
  'a book hidden in two countries is open somewhere');
select is(public.story_hidden_everywhere(array_remove(public.site_country_codes(), 'RO'), null), false,
  'one country that is left out keeps the book open');
select is(public.story_hidden_everywhere(
    array_remove(public.site_country_codes(), 'RO') || array['AQ', 'BV', 'HM'], null), false,
  'other codes don''t stand in for a country that is left out');
select is(public.story_hidden_everywhere(public.site_country_codes() || array['AQ'], null), true,
  'every country the site knows means everywhere, and a longer list does too');
select is(has_function_privilege('anon', 'public.story_hidden_everywhere(text[], uuid)', 'execute'), false,
  'a visitor can''t call the rule itself');

/* ---------- 2. Open, and hidden in some countries ---------- */

select pg_temp.hide_in(array['US', 'MX']);
select pg_temp.sign_out();
select pg_temp.connect_from(null);
select isnt(public.get_story_page('hidden-book-e550'), null,
  'a book hidden in two countries opens when the country isn''t known');
select isnt(public.get_link_preview('hidden-book-e550'), null, 'and has its preview');
select is(pg_temp.listed('new', null), true, 'and is in the lists');
select is(pg_temp.in_sitemap('/s/hidden-book-e550'), true, 'and its page is in the sitemap');
select is(public.get_public_story_plan('hidden-book-e550') ->> 'outcome', 'ok', 'and its shared plan opens');
select is(pg_temp.listed('search', 'Lanternwick'), true, 'and search finds it');
select pg_temp.connect_from('US');
select is(public.get_story_page('hidden-book-e550') ->> 'unavailable_here', 'true',
  'where it is hidden, its page says so, as before');

/* ---------- 3. Hidden everywhere: gone for a visitor, whose country isn't known ---------- */

reset role;
create temporary table counted as select public.landing_classics_count() as before_hiding;
grant select on counted to anon, authenticated;
select pg_temp.hide_in(public.site_country_codes());
select pg_temp.sign_out();
select pg_temp.connect_from(null);
select is(public.get_story_page('hidden-book-e550'), null, 'hidden everywhere: a visitor gets no page');
select is(public.get_chapter('hidden-book-e550', 'e5500001'), null, 'no chapter');
select is(public.get_link_preview('hidden-book-e550'), null, 'no title or description for a shared link');
select is(public.get_link_preview('hidden-book-e550', 'e5500001'), null, 'none for a chapter''s link either');
select is(public.get_shared_passage('hidden-book-e550', 'e5500001', 1, 1), null, 'no quote from it');
select is(public.story_unavailable_here('hidden-book-e550'), false,
  'and no word about countries, because the page isn''t found');
select is(public.get_public_story_plan('hidden-book-e550') ->> 'outcome', 'not_found', 'no shared plan');
select is(pg_temp.listed('new', null), false, 'it is missing from the lists');
select is(pg_temp.listed('search', 'Lanternwick'), false, 'search doesn''t find it');
select is(pg_temp.listed('category', 'fiction'), false, 'its category doesn''t list it');
select is(pg_temp.listed('classic_author', '00000000-0000-4000-9400-0000000e5500'), false,
  'its author''s books don''t list it');
select is(pg_temp.in_sitemap('/s/hidden-book-e550'), false, 'its page left the sitemap');
select is(pg_temp.in_sitemap('/s/hidden-book-e550/e5500001'), false, 'its chapter left the sitemap');
select is(pg_temp.in_sitemap('/s/open-book-e550'), true, 'another book by the author stays');
select is(public.landing_classics_count(), (select before_hiding - 1 from counted),
  'the number of classics is one lower');
select is(public.classic_author_page('invented-author-e550'), null,
  'an author with two books that can be read has no page (three are needed)');
select is(pg_temp.in_sitemap('/authors/invented-author-e550'), false, 'nor a row in the sitemap');

/* ---------- 4. The same from a known country, and for a member who saved it ---------- */

select pg_temp.connect_from('SE');
select is(public.get_story_page('hidden-book-e550'), null, 'a visitor from a known country gets no page either');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select pg_temp.connect_from(null);
select is(public.get_story_page('hidden-book-e550'), null, 'nor does a member');
select is(pg_temp.listed('library', 'saved'), false, 'it isn''t a card in the library of who saved it');
select lives_ok($$ select public.my_library() $$, 'and their library still opens');
reset role;
select is((select count(*)::integer from public.library_entries
           where story_id = '00000000-0000-4000-9000-0000000e5501'), 1, 'their saved row is kept');

/* ---------- 5. The writer and staff ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select isnt(public.get_story_page('hidden-book-e550'), null, 'the writer opens the page');
select isnt(public.get_chapter('hidden-book-e550', 'e5500001'), null, 'and the chapter');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select isnt(public.get_story_page('hidden-book-e550'), null, 'staff open the page');
reset role;
select set_config('request.jwt.claims', '', true);
select lives_ok($$ select public.require_story_restrictable_by_case(
    jsonb_populate_record(null::public.cases, '{"item_type": "story",
      "item_id": "00000000-0000-4000-9000-0000000e5501"}'::jsonb)) $$,
  'staff can still restrict it, because nobody hid or removed it by a decision');

/* ---------- 6. A shorter list brings it back ---------- */

select pg_temp.hide_in(array_remove(public.site_country_codes(), 'RO'));
select pg_temp.sign_out();
select isnt(public.get_story_page('hidden-book-e550'), null, 'with one country open again, the page is back');
select is(pg_temp.listed('search', 'Lanternwick'), true, 'search finds it again');
select is(pg_temp.in_sitemap('/s/hidden-book-e550'), true, 'the sitemap has it again');
select isnt(public.classic_author_page('invented-author-e550'), null, 'and its author''s page is back');
select pg_temp.connect_from('SE');
select is(pg_temp.listed('new', null), false, 'and in a country on the list it stays hidden, as before');

select * from finish();
rollback;

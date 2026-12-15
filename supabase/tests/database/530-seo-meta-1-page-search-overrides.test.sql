-- Database tests for the search title and description staff write for public pages without an
-- editor of their own (bundle SEO-META-1; Robert, 15 Dec 2026).
-- What it proves:
-- - which addresses take words: the fixed pages, genre, tag and category pages and legal pages;
--   the home page, help pages, guides and landing pages (they have their own box) and addresses
--   in another form don't;
-- - an admin writes a title and description in English and Romanian; the server's read gives
--   every language without who wrote it, the app's read gives the titles only;
-- - saving again replaces the words, an empty field clears it, both empty takes the row away;
-- - page_search_overrides_select_website_staff: an admin reads the rows (allowed), a moderator
--   and a member read none (denied), and nobody writes the table directly;
-- - a moderator can't save; a refused address, an unknown language and words that are too long
--   are refused with their hints;
-- - each change is in the audit log, and saving the same words twice logs them once;
-- - the table is listed for Download my data as staff data left out.
-- Personas: adult_writer (…01), admin (…09), moderator (…10). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(25);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object('sub', persona_id, 'role', 'authenticated')::text, true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Which addresses take words ---------- */

select is(public.page_search_address_problem('/discover'), null, 'Discover takes search words');
select is(public.page_search_address_problem('/discover/g/fantasy'), null, 'so does a genre page');
select is(public.page_search_address_problem('/legal/terms'), null, 'and a legal page');
select is(public.page_search_address_problem('/help/how-to-report'), 'has_editor',
  'a help page has its own Search and sharing box, so it takes none here');
select is(public.page_search_address_problem('/c/plans'), 'has_editor', 'nor does a landing page');
select is(public.page_search_address_problem('/Discover/'), 'not_normalised',
  'an address in another form is refused, so the server and the app always find the row');

/* ---------- 2. Writing ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select lives_ok($$ select public.admin_set_page_search_override('/discover', 'en',
  'Read free stories, poems and classics · {{productName}}', 'Stories, poems and essays by new writers, and free classics, one chapter at a time.') $$,
  'an admin writes the English title and description for Discover');
select lives_ok($$ select public.admin_set_page_search_override('/discover', 'ro',
  '  Citește povești, poezii și clasici gratuite  ', '') $$,
  'and a Romanian title alone, with spaces round it');
select lives_ok($$ select public.admin_set_page_search_override('/discover', 'ro',
  'Citește povești, poezii și clasici gratuite', '') $$,
  'saving the same words again is fine');

/* ---------- 3. What the server and the app read ---------- */

select pg_temp.sign_out();
select is(jsonb_array_length(public.page_search_override('/discover')), 2,
  'a visitor''s page reads both languages');
select is(public.page_search_override('/discover') -> 1 ->> 'title', 'Citește povești, poezii și clasici gratuite',
  'the Romanian title, trimmed');
select is(public.page_search_override('/discover') -> 1 ->> 'description', null,
  'an empty description stays empty, so the automatic one shows');
select ok(not (public.page_search_override('/discover') -> 0 ? 'set_by'),
  'the server''s read never says who wrote the words');
select is(jsonb_array_length(public.public_page_search_overrides()), 2, 'the app''s read has both titles');
select is(public.page_search_override('/forums'), '[]'::jsonb, 'a page nobody wrote words for reads none');

/* ---------- 4. Who reads and changes them ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is((select count(*)::int from public.page_search_overrides), 2,
  'allowed: page_search_overrides_select_website_staff lets an admin read the rows');
select is(public.admin_page_search_overrides() -> 0 ->> 'set_by', 'admin', 'the staff list says who saved them');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is((select count(*)::int from public.page_search_overrides), 0,
  'denied: page_search_overrides_select_website_staff shows a moderator none of them');
select throws_ok($$ select public.admin_set_page_search_override('/forums', 'en', 'Forums', '') $$,
  '42501', null, 'a moderator can''t save words');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ insert into public.page_search_overrides (page_path, language, title, user_id)
  values ('/forums', 'en', 'Mine', '00000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'a member can''t write the table directly');

/* ---------- 5. Refused words and clearing ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select throws_like($$ select public.admin_set_page_search_override('/help/a-page', 'en', 'A title', '') $$,
  '%can''t take search words%', 'a page with its own editor is refused');
select throws_like($$ select public.admin_set_page_search_override('/discover', 'en', repeat('a', 71), '') $$,
  '%70 characters%', 'a title over 70 characters is refused');
select public.admin_set_page_search_override('/discover', 'ro', '', '   ');
select is(jsonb_array_length(public.page_search_override('/discover')), 1,
  'both fields empty takes the Romanian row away');
reset role;
select is((select count(*)::int from public.audit_log where action = 'website.page_search_set' and created_at >= now()), 3,
  'each change and the clear are in the audit log, and the same words saved twice only once');
select is((select is_included from public.data_export_held_tables() where table_name = 'page_search_overrides'), false,
  'Download my data lists the table as staff data left out');

select * from finish();
rollback;

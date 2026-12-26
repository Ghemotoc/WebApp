-- Database tests: a page for every classic author (bundle AUTHOR-1a; Robert, 18 Dec 2026, 20:43 to
-- 20:45 UTC; board A20). Migration 20270205101238_author1_classic_author_pages.
-- What it proves:
-- - a new author gets an address from the name, diacritics taken off; a second person with the
--   same name gets the year of death added; a rename keeps the old address for a redirect;
-- - admin_update_classic_author() (allowed for an admin, denied for a member) changes the page,
--   needs a reason, refuses an unknown field and writes the audit log; the fields staff set are
--   then theirs, and the loader's fill_classic_author_details() leaves them alone while filling
--   the rest; no client role may run the loader's function;
-- - a portrait is refused for an author with no year of death (living or unknown);
-- - classic_author_old_slugs: anyone may read an old address (allowed), nobody may write one
--   (denied);
-- - classic_author_page(): null while no work can be opened, the page with its counts once three
--   works are published (S1-E5-17: a page needs three), a redirect for an old address, and null again for a reader in a country where
--   one of the three works is hidden; browse_stories('classic_author') lists the work and its Kind filter
--   leaves it out of another kind.
-- Personas: admin (…09), adult_writer (…01); "teacher" stands in for the classics account. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(22);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.visitor() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'postgres', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;
create temporary table saved (author_id uuid, twin_id uuid, story_id uuid);
grant all on saved to anon, authenticated;
update public.settings set value = '"teacher"'::jsonb where key = 'classics_account_handle';

/* ---------- 1. Addresses ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
insert into saved (author_id, twin_id) values (
  public.admin_add_classic_author('Ion Creangă Testul', 1889),
  public.admin_add_classic_author('Ion Creanga Testul', 1901));
select pg_temp.as_owner();

select is((select slug from public.classic_authors where id = (select author_id from saved)),
  'ion-creanga-testul', 'a new author''s address comes from the name, without diacritics');
select is((select slug from public.classic_authors where id = (select twin_id from saved)),
  'ion-creanga-testul-1901', 'a second author with the same address gets the year of death added');

/* ---------- 2. Staff change the page; the loader leaves staff's fields alone ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select lives_ok($$ select public.admin_update_classic_author((select author_id from saved),
    '{"bio_views": {"en": "A storyteller from Humulești.", "ro": "Povestitor din Humulești."},
      "birth_year": 1837, "pronoun": "he"}'::jsonb, 'Bio from the board') $$,
  'an admin can change an author''s page');
select throws_ok($$ select public.admin_update_classic_author((select author_id from saved),
    '{"birth_year": 1838}'::jsonb, ' ') $$,
  '22023', null, 'a change without a reason is refused');
select throws_ok($$ select public.admin_update_classic_author((select author_id from saved),
    '{"died_year": 1890}'::jsonb, 'Year') $$,
  '22023', null, 'the year of death can''t be changed on the page form');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.admin_update_classic_author((select author_id from saved),
    '{"birth_year": 1838}'::jsonb, 'Not staff') $$,
  '42501', null, 'a member can''t change an author''s page');
select throws_ok($$ select public.fill_classic_author_details('Ion Creangă Testul', '{"birth_year": 1838}'::jsonb) $$,
  '42501', null, 'a member can''t run the loader''s fill');
select pg_temp.as_owner();

select ok(exists (select 1 from public.audit_log
                  where action = 'classics.author_updated' and target_id = (select author_id::text from saved)
                    and reason = 'Bio from the board'),
  'a staff change writes the audit log');
select is((select staff_edited_fields from public.classic_authors where id = (select author_id from saved)),
  array['bio_views', 'birth_year', 'pronoun'], 'the fields staff set are remembered as theirs');

select is(public.fill_classic_author_details('Ion Creangă Testul',
    '{"bio_views": {"en": "Loader text."}, "fun_fact_views": {"en": "He was expelled for pranks."}}'::jsonb),
  'Ion Creangă Testul: set fun_fact_views; kept staff''s bio_views',
  'the loader fills an empty field and keeps the one staff wrote');
select is((select bio_views ->> 'en' from public.classic_authors where id = (select author_id from saved)),
  'A storyteller from Humulești.', 'staff''s bio is still there after the loader ran');

select throws_like($$ update public.classic_authors set portrait_path = 'p/x.jpg', portrait_licence = 'cc0',
    portrait_source_url = 'https://commons.wikimedia.org/x', died_year = null
    where id = (select twin_id from saved) $$,
  '%classic_authors_portrait_rules%', 'an author with no year of death can''t have a portrait');

/* ---------- 3. The page as a reader sees it ---------- */

select pg_temp.visitor();
select is(public.classic_author_page('ion-creanga-testul'), null,
  'an author with no work to open has no page');
select pg_temp.as_owner();

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
-- Three novels, because a page needs three works (S1-E5-17); the first is the one hidden later.
create function pg_temp.publish_novel(novel_title text) returns uuid language plpgsql as $$
declare
  new_story_id uuid;
begin
  new_story_id := (public.admin_save_classic_work(jsonb_build_object(
    'title', novel_title, 'author_id', (select author_id from saved), 'kind', 'novel',
    'original_language', 'ro', 'language_code', 'ro', 'category_slug', 'fiction', 'rating', 'all_ages',
    'source_title', 'Ediția 1892', 'source_url', 'https://example.com/sursa')) ->> 'story_id')::uuid;
  perform public.admin_set_classic_chapters(new_story_id, '[{"title": "I", "body": "A fost odată."}]'::jsonb);
  perform public.admin_publish_classic(new_story_id);
  return new_story_id;
end;
$$;
update saved set story_id = pg_temp.publish_novel('Amintiri de test');
select pg_temp.publish_novel('Povești de test');
select pg_temp.publish_novel('Povestiri de test');
select pg_temp.as_owner();

select pg_temp.visitor();
select is((public.classic_author_page('ion-creanga-testul') ->> 'works_count')::integer, 3,
  'once three works are published the page counts them');
select is(public.classic_author_page('ion-creanga-testul') #>> '{texts,ro,bio}', 'Povestitor din Humulești.',
  'the page brings the bio in Romanian');
select is(public.classic_author_page('ion-creanga-testul') -> 'kinds',
  '[{"kind": "novel", "count": 2}]'::jsonb, 'the page counts the other works by kind');
select is((public.browse_stories('classic_author', (select author_id::text from saved)) ->> 'total')::integer, 3,
  'the author''s works list holds the works');
select is((public.browse_stories('classic_author', (select author_id::text from saved) || ':poem') ->> 'total')::integer, 0,
  'the Kind filter leaves out works of another kind');
select pg_temp.as_owner();

-- A rename keeps the old address; it answers with the new one.
update public.classic_authors set name = 'Ion Creangă Testul Nou' where id = (select author_id from saved);
select pg_temp.visitor();
select is(public.classic_author_page('ion-creanga-testul'), '{"moved_to": "ion-creanga-testul-nou"}'::jsonb,
  'an old address answers with the author''s address today');
select ok(exists (select 1 from public.classic_author_old_slugs where slug = 'ion-creanga-testul'),
  'allowed: classic_author_old_slugs_select_everyone (a visitor can read the old addresses)');
select throws_ok($$ insert into public.classic_author_old_slugs (slug, author_id)
    values ('made-up', (select twin_id from saved)) $$,
  '42501', null, 'denied: classic_author_old_slugs_select_everyone (a visitor can''t add an old address)');
select pg_temp.as_owner();

-- COUNTRY-1: one work hidden in the reader's country leaves two, and so no page.
update public.stories set hidden_in_countries = array['SE'] where id = (select story_id from saved);
update public.profiles set country_code = 'SE' where id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.classic_author_page('ion-creanga-testul-nou'), null,
  'a reader where one of the three works is hidden gets no page');
select pg_temp.as_owner();

select * from finish();
rollback;

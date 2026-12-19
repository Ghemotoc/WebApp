-- Database tests for COOK-4f: search finds a cookbook by an ingredient and a guide by a material
-- or tool (cookbooks plan YFJRH3naopEcA5ej2SaAQG, Review finding 4: "recipes with plums").
-- What it proves:
-- - a published recipe's title and ingredients reach the book's search text, and search through
--   browse_stories() finds the book by an ingredient, alone or with the word "recipes";
-- - an ingredient group heading and an ingredient only in the draft stay out;
-- - a how-to's materials and tools reach search;
-- - unpublishing the chapter takes its ingredients out again;
-- - a chapter staff hid adds nothing, and its words come back when it is restored (rule 6);
-- - an unlisted book is never found by its ingredients;
-- - the new functions are internal.
-- No new table or policy.
-- Personas: adult_writer (…01, the writer), teacher (…07, a reader), moderator (…10, staff).
-- Test data is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- The stored search text of the test book, read as postgres.
create function pg_temp.search_text() returns text language sql as $$
  select search_text from public.story_search_documents where story_id = '00000000-0000-4000-9562-000000000001';
$$;
-- How many stories a search finds, as the current caller.
create function pg_temp.found(term text) returns integer language sql as $$
  select (public.browse_stories('search', term) ->> 'total')::integer;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Test data, written as postgres ---------- */

-- A public book with a published recipe (two ingredients under a heading; the draft adds a third)
-- and a published how-to with a material and a tool.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, first_published_at)
values ('00000000-0000-4000-9562-000000000001', '00000000-0000-4000-8000-000000000001',
  'Bucătăria de duminică', 'bucataria-de-duminica-cook4f', 'all_ages', 'ro',
  (select id from public.categories limit 1), now());
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body,
  word_count, status, published_title, published_body, published_word_count, first_published_at,
  layout, draft_layout_fields, published_layout_fields)
values
  ('00000000-0000-4000-9562-000000000011', '00000000-0000-4000-9562-000000000001',
   '00000000-0000-4000-8000-000000000001', 'cook4f01', 1, 'Zarzavatcake', 'x', 1, 'published',
   'Zarzavatcake', 'Bake it.', 2, now(), 'recipe',
   '{"ingredients": [{"heading": "Glazurquix"}, {"item": "prunquix"}, {"item": "nucquix"}, {"item": "draftquix"}]}',
   '{"ingredients": [{"heading": "Glazurquix"}, {"item": "prunquix"}, {"item": "nucquix"}]}'),
  ('00000000-0000-4000-9562-000000000012', '00000000-0000-4000-9562-000000000001',
   '00000000-0000-4000-8000-000000000001', 'cook4f02', 2, 'Raft', 'x', 1, 'published',
   'Raft', 'Build it.', 2, now(), 'how_to',
   '{"materials": [{"item": "plywoodquix"}], "tools": ["jigsawquix"]}',
   '{"materials": [{"item": "plywoodquix"}], "tools": ["jigsawquix"]}');

/* ---------- 1. What the search text holds ---------- */

select ok(pg_temp.search_text() like '%zarzavatcake%' and pg_temp.search_text() like '%prunquix%',
  'a published recipe''s title and ingredients reach the book''s search text');
select ok(pg_temp.search_text() not like '%glazurquix%',
  'an ingredient group heading stays out of search');
select ok(pg_temp.search_text() not like '%draftquix%',
  'an ingredient only in the draft stays out of search');
select ok(pg_temp.search_text() like '%plywoodquix%' and pg_temp.search_text() like '%jigsawquix%',
  'a how-to''s materials and tools reach search');

/* ---------- 2. Search finds the book ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.found('prunquix'), 1, 'a reader finds the cookbook by an ingredient');
select is(pg_temp.found('recipes prunquix'), 1, 'a reader finds it by "recipes" and an ingredient');
select is(pg_temp.found('rețete nucquix'), 1, 'and by the Romanian "rețete" and an ingredient');
select is(pg_temp.found('jigsawquix'), 1, 'a reader finds the guide by a tool');
reset role;

/* ---------- 3. Unpublished and moderated chapters ---------- */

update public.chapters set status = 'draft' where id = '00000000-0000-4000-9562-000000000012';
select ok(pg_temp.search_text() not like '%plywoodquix%',
  'unpublishing the how-to takes its materials out of search');

insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-8000-000000000001', 'chapter', '00000000-0000-4000-9562-000000000011',
  'hidden', '00000000-0000-4000-8000-000000000010', 'COOK-4f test.');
select ok(pg_temp.search_text() not like '%prunquix%',
  'a recipe staff hid adds nothing to search (rule 6)');
update public.moderated_items set restored_at = now(), restored_by_user_id = '00000000-0000-4000-8000-000000000010',
  restore_reason = 'COOK-4f test.'
where item_id = '00000000-0000-4000-9562-000000000011';
select ok(pg_temp.search_text() like '%prunquix%',
  'restoring the recipe brings its ingredients back');

/* ---------- 4. Unlisted books and internal functions ---------- */

update public.stories set visibility = 'unlisted' where id = '00000000-0000-4000-9562-000000000001';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.found('prunquix'), 0, 'an unlisted cookbook is never found by its ingredients');
select ok(not has_function_privilege('authenticated', 'public.story_layout_search_text(uuid)', 'execute'),
  'story_layout_search_text() is internal');
reset role;

select * from finish();
rollback;

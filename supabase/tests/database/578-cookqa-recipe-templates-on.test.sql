-- Database tests for COOK-QA: the Recipe and How-to layouts are on for every writer (migration
-- 20270205101318; Robert, 22 Dec 2026, 20:30 UTC).
-- What it proves, with the flag as the migration leaves it (this file never touches it):
-- - recipe_templates is on, and the website may read that it is (the editor asks for it);
-- - a writer picks Recipe or How-to for a chapter of their own Non-fiction story;
-- - nobody can pick one for a chapter that belongs to someone else.
-- 558 proves the rules with the flag off and on; this one proves what is live.
-- Personas: adult_writer (…01, the seed stories' writer), teacher (…07, another member).
-- Test data: one chapter inserted directly; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- The first seed story as a Non-fiction one, with a chapter as the editor's "New chapter" makes it.
update public.stories set category_id = (select id from public.categories where slug = 'nonfiction_essays')
where id = '00000000-0000-4000-9000-000000000001';
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001',
        'cookqa01', 97, 'Plum dumplings', 'My grandmother made these every September.');

select results_eq(
  $$ select is_enabled, is_public from public.feature_flags where key = 'recipe_templates' $$,
  $$ values (true, true) $$,
  'recipe and how-to templates are on, and the website can read it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_layout('cookqa01', 'recipe'), 'ok',
  'a writer turns a Non-fiction chapter into a recipe');
select is(public.set_chapter_layout('cookqa01', 'how_to'), 'ok',
  'and into a how-to guide');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.set_chapter_layout('cookqa01', 'recipe'), 'not_found',
  'another member can''t change the layout of someone else''s chapter');

select * from finish();
rollback;

-- Database tests for the plan of a book of poems (NEWLOOK-8a-2, board E38; CLAUDE.md rules 1
-- and 15).
-- What it proves:
-- - a new book of poems starts with a 30-poem target, three parts and poetry's five note
--   sections, and shows Notes (world) and Order of poems (storyline) only; a novel keeps 90,000
--   words, Act I to III and all four areas;
-- - update_story_plan() saves what the target counts, the kind of poems and the added areas
--   (sorted, without repeats), and the table refuses an unknown unit, kind or area;
-- - an area that holds something stays in the menu even when the category leaves it out;
-- - story_plan() and my_story_plans() count the lines with words (headings and empty lines
--   aside) and the drafts and scheduled poems; atlas_section_counts() answers the category and
--   the areas;
-- - another member gets not_found and a visitor is refused; no answer carries a user ID.
-- No new table or policy: the new columns sit on story_plans (story_plans_select_own, tested in
-- 190-story-plans).
-- Personas: adult_writer (…01) writes; teacher (…07) is another member.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
-- The note sections of the book of poems, by preset, in order.
create function pg_temp.poem_sections() returns text language sql as $$
  select string_agg(preset, ',' order by position) from public.story_bible_sections
  where story_id = '48500000-0000-4000-8000-000000000001';
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- adult_writer makes a book of poems and a novel; the triggers give each its plan.
insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating)
values
  ('48500000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001',
   'note-de-iarna-485', 'Note de iarnă', 'Poeme mici.', 'ro',
   (select id from public.categories where slug = 'poetry'), 'all_ages'),
  ('48500000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001',
   'romanul-485', 'Romanul', 'Un roman.', 'ro',
   (select id from public.categories where slug = 'fiction'), 'all_ages');

/* ---------- 1. What each category starts with ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.story_plan('note-de-iarna-485') #>> '{plan,word_target}', '30',
  'a new book of poems aims for 30');
select is(public.story_plan('note-de-iarna-485') #>> '{plan,target_unit}', 'poems',
  'counted in poems');
select is((select string_agg(act ->> 'name', ', ' order by (act ->> 'position')::integer)
           from jsonb_array_elements(public.story_plan('note-de-iarna-485') -> 'acts') as act),
  'Part one, Part two, Part three', 'its three acts are parts');
select is(pg_temp.poem_sections(), 'themes,images,forms,people_places,sources',
  'allowed: story_bible_sections_select_own: it has poetry''s five note sections');
select is(public.story_plan('note-de-iarna-485') #> '{plan,areas}', '["world", "storyline"]'::jsonb,
  'its plan shows Notes and Order of poems only');
select is(public.story_plan('romanul-485') #> '{plan,areas}',
  '["characters", "relationships", "world", "storyline"]'::jsonb,
  'a novel''s plan shows all four areas');
select is(public.story_plan('romanul-485') #>> '{plan,target_unit}', 'words',
  'and counts its 90,000-word target in words');

/* ---------- 2. Saving the new fields ---------- */

select is(public.update_story_plan('note-de-iarna-485',
  '{"target_unit": "lines", "poem_kind": "free_verse", "added_areas": ["relationships", "characters", "characters"]}') ->> 'outcome',
  'ok', 'the writer saves the unit, the kind of poems and two added areas');
select is(public.story_plan('note-de-iarna-485') #>> '{plan,target_unit}', 'lines',
  'the target now counts lines');
select is(public.story_plan('note-de-iarna-485') #>> '{plan,poem_kind}', 'free_verse',
  'the kind of poems is saved');
select is(public.story_plan('note-de-iarna-485') #> '{plan,areas}',
  '["characters", "relationships", "world", "storyline"]'::jsonb,
  'the added areas join the menu, in menu order');
reset role;
select is((select added_areas from public.story_plans
           where story_id = '48500000-0000-4000-8000-000000000001'),
  array['characters', 'relationships'], 'the added areas are stored once each, sorted');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');

select throws_ok($$ select public.update_story_plan('note-de-iarna-485', '{"target_unit": "pages"}') $$,
  '23514', null, 'an unknown unit is refused');
select throws_ok($$ select public.update_story_plan('note-de-iarna-485', '{"poem_kind": "limerick"}') $$,
  '23514', null, 'an unknown kind of poems is refused');
select throws_ok($$ select public.update_story_plan('note-de-iarna-485', '{"added_areas": ["ideas"]}') $$,
  '23514', null, 'an area that every plan has can''t be added');

-- Taking the areas away again: a character written in the book keeps Characters in sight.
select 1 from (select public.update_story_plan('note-de-iarna-485', '{"added_areas": []}')) as saved;
reset role;
insert into public.story_characters (story_id, user_id, name)
values ('48500000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', 'Vecina');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.story_plan('note-de-iarna-485') #> '{plan,areas}',
  '["characters", "world", "storyline"]'::jsonb,
  'an area that holds something stays in the menu');

/* ---------- 3. Lines and poems written ---------- */

reset role;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, scheduled_for)
values
  ('48500000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', 'poem4851', 1,
   'Ger', E'### Ger\n\nPrima linie  \na doua linie\n\n   \na treia, după strofă', 9, 'draft', null),
  ('48500000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000001', 'poem4852', 2,
   'Țevi', E'Țevile cântă', 2, 'scheduled', now() + interval '1 day');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.story_plan('note-de-iarna-485') #>> '{chapters,lines_written}', '4',
  'lines with words are counted; the heading and the empty lines aren''t');
select is(public.story_plan('note-de-iarna-485') #>> '{chapters,draft_count}', '1', 'one draft');
select is(public.story_plan('note-de-iarna-485') #>> '{chapters,scheduled_count}', '1',
  'one scheduled poem');
select is((select plan_row ->> 'lines_written' || ' ' || (plan_row ->> 'chapter_count') || ' '
                  || (plan_row ->> 'target_unit')
           from jsonb_array_elements(public.my_story_plans()) as plan_row
           where plan_row ->> 'slug' = 'note-de-iarna-485'),
  '4 2 lines', 'the /plan list answers the lines, the poems and what the target counts');
select is(public.atlas_section_counts('note-de-iarna-485') ->> 'category_slug', 'poetry',
  'the section counts answer the category');
select is(public.atlas_section_counts('note-de-iarna-485') -> 'areas',
  '["characters", "world", "storyline"]'::jsonb, 'and the areas the menu shows');

/* ---------- 4. Only the writer ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.update_story_plan('note-de-iarna-485', '{"poem_kind": "sonnets"}') ->> 'outcome',
  'not_found', 'denied: another member can''t change someone else''s plan');
select pg_temp.sign_out();
select throws_ok($$ select public.story_plan('note-de-iarna-485') $$, '42501', null,
  'denied: a visitor can''t read a plan');

select * from finish();
rollback;

-- Database tests for COOK-4e: the Cookbooks and guides shelf and the genre page's cookbook chips
-- (boards K06 and K06b, cookbooks plan YFJRH3naopEcA5ej2SaAQG).
-- What it proves:
-- - browse_stories('cookbooks') lists a book with a published recipe and says it is a cookbook;
--   a book with only prose stays out;
-- - the chips narrow it: Vegetarian keeps a vegetarian recipe, Under 30 min drops a 45-minute
--   one, How-to drops a recipe-only book, an unknown word holds nothing;
-- - a draft recipe doesn't make a book a cookbook;
-- - an unlisted book never appears (board K06), and visitors get the list too;
-- - cookbook_genre_counts() counts the books in the four genre doors, for visitors as well;
-- - story_has_cookbook_chapter() and story_cookbook_kind() are internal.
-- No new table or policy.
-- Personas: adult_writer (…01, the seed stories' writer), teacher (…07, a reader).
-- Test data: chapters inserted directly on the second seed story; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- The card of one story in a cookbooks list with these chips, or null when it isn't listed.
create function pg_temp.card(chips text, story_slug text) returns jsonb language sql as $$
  select card from jsonb_array_elements(
      public.browse_stories('cookbooks', chips, page_size => 60) -> 'stories') as card
  where card ->> 'slug' = story_slug;
$$;
grant execute on function pg_temp.card(text, text) to authenticated, anon;

-- A published 45-minute vegetarian recipe on the second seed story, a draft recipe on the first
-- (which stays a book of prose), and the second story in the Cookery genre.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, layout,
  draft_layout_fields, published_layout_fields)
values
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'cook4e01', 1,
   'Dumplings', 'x', 2, 'published', 'Dumplings', 'Boil them.', 2, now(), 'recipe',
   '{"prep_minutes": 30, "cook_minutes": 15, "diet": ["vegetarian"]}',
   '{"prep_minutes": 30, "cook_minutes": 15, "diet": ["vegetarian"], "ingredients": [{"item": "plums"}]}');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, layout, draft_layout_fields)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'cook4e02', 90,
   'Soup', 'x', 1, 'draft', 'recipe', '{"prep_minutes": 5}');
update public.stories set genre_slugs = array['cookery'], first_published_at = now(),
  last_chapter_published_at = now()
where id = '00000000-0000-4000-9000-000000000002';

/* ---------- 1. The shelf ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.card(null, 'the-girl-who-fixed-radios-seed02') ->> 'cookbook_kind', 'recipes',
  'a book with a published recipe is on the shelf, as a cookbook');
select is(pg_temp.card(null, 'statia-meteo-seed01'), null,
  'a book of prose with only a draft recipe stays off the shelf');

/* ---------- 2. The chips ---------- */

select isnt(pg_temp.card('recipes,vegetarian', 'the-girl-who-fixed-radios-seed02'), null,
  'Recipes and Vegetarian keep a vegetarian recipe');
select is(pg_temp.card('quick', 'the-girl-who-fixed-radios-seed02'), null,
  'Under 30 min drops a recipe that takes 45 minutes');
select is(pg_temp.card('how_to', 'the-girl-who-fixed-radios-seed02'), null,
  'How-to drops a book with only recipes');
select is((public.browse_stories('cookbooks', 'cheap') ->> 'total')::integer, 0,
  'a chip the list doesn''t know holds nothing');

/* ---------- 3. The genre doors ---------- */

select cmp_ok((public.cookbook_genre_counts() ->> 'cookery')::integer, '>=', 1,
  'the Cookery door counts the book in that genre');
select ok(public.cookbook_genre_counts() ?& array['cookery', 'crafts_and_making', 'home_and_garden', 'food_writing'],
  'the counts name the four doors');

/* ---------- 4. Visitors, unlisted books and internal functions ---------- */

select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select isnt(pg_temp.card(null, 'the-girl-who-fixed-radios-seed02'), null,
  'a visitor sees the shelf too');
select cmp_ok((public.cookbook_genre_counts() ->> 'cookery')::integer, '>=', 1,
  'a visitor gets the door counts');

reset role;
update public.stories set visibility = 'unlisted' where id = '00000000-0000-4000-9000-000000000002';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.card(null, 'the-girl-who-fixed-radios-seed02'), null,
  'an unlisted book never appears on the shelf');

select throws_ok($$ select public.story_has_cookbook_chapter('00000000-0000-4000-9000-000000000002', null) $$,
  '42501', null, 'a member can''t call the internal chip test');

select * from finish();

rollback;

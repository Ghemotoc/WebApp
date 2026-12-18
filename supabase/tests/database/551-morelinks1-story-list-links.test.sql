-- Database test: a story page's "More like this" links (MORELINKS-1; migration
-- 20270205101226_morelinks1_story_list_links; Robert, 17 Dec 2026: each story page links to its
-- own combinations, "More sad poems").
-- Covers: the links follow the story's form, first genre and moods in the page's order; only
-- listed pages are linked; an 18+ genre is never linked; a visitor reads them through the
-- only a story search engines may list has links (story_is_searchable()).
-- No policy or table is added, so there is no allowed and denied pair; the visitor, unlisted and
-- draft cases below play that part. Test data: the seed's story seed01 made a searchable romance
-- poem marked sad and hopeful; every change is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

-- 1. seed01 becomes a searchable romance poem marked sad and hopeful.
update public.stories
set category_id = (select categories.id from public.categories where categories.slug = 'poetry'),
    genre_slugs = array['romance'], mood_slugs = array['sad', 'hopeful'],
    first_published_at = coalesce(first_published_at, now()),
    visibility = 'public', class_only = false, is_app_only = false
where stories.id = '00000000-0000-4000-9000-000000000001';

select results_eq(
  $$ select * from public.story_list_links('statia-meteo-seed01') $$,
  $$ values ('poetry'::text, null::text, 'sad'::text), ('poetry', null, 'hopeful'),
            ('poetry', 'romance', null), ('poetry', 'romance', 'sad') $$,
  'the links are the form with each mood, the form with the genre, then all three');

select is_empty($$ select * from public.story_list_links('no-such-story') $$,
  'an unknown story has no links');

-- 2. An 18+ genre in front is skipped; the first genre open to every age is used.
update public.stories set genre_slugs = array['erotica', 'romance']
where stories.id = '00000000-0000-4000-9000-000000000001';
select ok(
  not exists (select 1 from public.story_list_links('statia-meteo-seed01')
              where genre_slug = 'erotica'),
  'an 18+ genre is never linked');
update public.stories set genre_slugs = array['romance']
where stories.id = '00000000-0000-4000-9000-000000000001';

-- 3. A visitor, signed out, reads the links of a public story.
set local role anon;
select is((select count(*)::integer from public.story_list_links('statia-meteo-seed01')), 4,
  'a visitor gets the links of a story they may read');
reset role;

-- 4. An unlisted story, which search engines may not list, gives no links.
update public.stories set visibility = 'unlisted'
where stories.id = '00000000-0000-4000-9000-000000000001';
select is_empty($$ select * from public.story_list_links('statia-meteo-seed01') $$,
  'an unlisted story gives no links');

-- 5. A draft, which no visitor may read, gives no links either.
update public.stories set first_published_at = null, visibility = 'public'
where stories.id = '00000000-0000-4000-9000-000000000001';
set local role anon;
select is_empty($$ select * from public.story_list_links('statia-meteo-seed01') $$,
  'a story the visitor may not read gives no links');
reset role;

select * from finish();
rollback;

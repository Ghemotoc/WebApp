-- Database test: a list page's head checks its stories as one set (story S1-E5-19; migration
-- 20270205101347_s1_e5_19_list_page_heads).
-- Covers: searchable_stories_among() gives the same answer as story_is_searchable() for every
-- story, with one story for each reason to leave one out; a list page counts only those stories;
-- members and visitors can't call the internal function.
-- No policy or table is added, so there is no allowed and denied pair. Test data: the seed's
-- stories and personas, plus the stories made here; everything is rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(9);

-- One story for each reason. The writer is the seed's adult, who allows search engines.
create temporary table made (reason text, story_id uuid default gen_random_uuid());
insert into made (reason) values
  ('listed'), ('never published'), ('deleted'), ('private'), ('class only'), ('removed'),
  ('classic'), ('young writer');
insert into public.classic_authors (id, name, died_year)
values ('00000000-0000-4000-9999-000000000609', 'Test Classic Author', 1889);
insert into public.stories
  (id, user_id, slug, title, language_code, category_id, rating, first_published_at,
   visibility)
select made.story_id,
  (select profiles.id from public.profiles
   where profiles.handle = case when made.reason in ('classic', 'young writer')
                                then 'kid_14_ok' else 'adult_writer' end),
  'head-test-' || replace(made.reason, ' ', '-'), made.reason, 'en',
  (select categories.id from public.categories where categories.slug = 'poetry'),
  'all_ages', case when made.reason <> 'never published' then now() end, 'public'
from made;
update public.stories set deleted_at = now() where slug = 'head-test-deleted';
update public.stories set visibility = 'private' where slug = 'head-test-private';
update public.stories set class_only = true where slug = 'head-test-class-only';
update public.stories set classic_author_id = '00000000-0000-4000-9999-000000000609'
where slug = 'head-test-classic';
insert into public.moderated_items (item_type, item_id, user_id, moderated_by_user_id, state, note)
select 'story', made.story_id,
  (select profiles.id from public.profiles where profiles.handle = 'adult_writer'),
  (select profiles.id from public.profiles where profiles.handle = 'moderator'), 'removed', 'Made for this test'
from made where made.reason = 'removed';

-- 1. The one rule, asked in two ways.
select set_eq(
  $$ select unnest(public.searchable_stories_among(array(select stories.id from public.stories))) $$,
  $$ select stories.id from public.stories where public.story_is_searchable(stories.id) $$,
  'the set and the single check agree about every story');
select set_eq(
  $$ select made.reason from made
     where made.story_id = any (public.searchable_stories_among(array(select story_id from made))) $$,
  array['listed', 'classic'],
  'only the published public story and the classic may be listed');
select is(public.searchable_stories_among('{}'), '{}'::uuid[], 'no stories in, an empty list out');
select is(public.searchable_stories_among(null), '{}'::uuid[], 'nothing in, an empty list out');

-- 2. A list page counts exactly those stories, and names the newest.
select is(
  (public.story_list_search_head('category', 'poetry') ->> 'story_count')::integer,
  (select count(*)::integer from public.stories
   where stories.category_id = (select id from public.categories where slug = 'poetry')
     and public.story_is_searchable(stories.id)),
  'the category page counts the stories search engines may list');
select ok(
  not (public.story_list_search_head('category', 'poetry') -> 'stories')
    @> '[{"slug": "head-test-removed"}]',
  'a story moderators removed is not named on the page');

-- 3. Who may call what.
select ok(not has_function_privilege('anon', 'public.searchable_stories_among(uuid[])', 'execute'),
  'a visitor can''t call the internal function');
select ok(
  not has_function_privilege('authenticated', 'public.searchable_stories_among(uuid[])', 'execute'),
  'a member can''t call the internal function');
select ok(has_function_privilege('anon', 'public.story_list_search_head(text, text)', 'execute'),
  'a visitor''s page can still ask for its head');

select * from finish();
rollback;

-- Database test: each list of plays has one address for search engines (S1-E5-45; migration
-- …_s1_e5_45_one_address_per_list).
-- Covers: while "/discover/plays/plays/sad" and "/discover/plays/sad" hold the same works, the longer
-- page names the shorter one and the sitemap has only the shorter one; the longer page still answers;
-- once a play misses the genre the lists differ and both stay; other forms and a list without a
-- mood are untouched; visitors and members can't call the rule itself.
-- Test data: the seed's two stories of adult_writer, made searchable plays marked sad. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

-- Setup: two listed plays, both with the genre "plays".
update public.stories
set category_id = (select categories.id from public.categories where categories.slug = 'plays'),
    genre_slugs = array['plays'], mood_slugs = array['sad'], rating = 'all_ages',
    first_published_at = coalesce(first_published_at, now()),
    visibility = 'public', class_only = false, is_app_only = false
where stories.id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002');

-- 1. The same works under both addresses.
select is(public.saved_search_head('plays/plays/sad') ->> 'key', 'plays/sad',
  'the longer page names the shorter address');
select is(public.saved_search_head('plays/plays/sad') ->> 'story_count',
  public.saved_search_head('plays/sad') ->> 'story_count', 'both pages count the same works');
select is((public.saved_search_head('plays/plays/sad') ->> 'is_listed')::boolean, true,
  'the longer page still answers for old links');
select is(public.saved_search_head('plays/sad') ->> 'key', 'plays/sad',
  'the shorter page names itself');
select ok(exists (select 1 from public.sitemap_entries() where path = '/discover/plays/sad'),
  'the sitemap has the shorter address');
select ok(not exists (select 1 from public.sitemap_entries() where path = '/discover/plays/plays/sad'),
  'the sitemap leaves the longer address out');

-- 2. A form and a genre without a mood keep their address, and so does another genre.
select is(public.saved_search_head('plays/plays') ->> 'key', 'plays/plays',
  'a list without a mood stays as it is');
select is(public.saved_search_head('plays/romance/sad') ->> 'key', 'plays/romance/sad',
  'another genre stays in the address');

-- 3. One play without the genre makes the lists differ, so both stay.
update public.stories set genre_slugs = array['romance']
where stories.id = '00000000-0000-4000-9000-000000000002';
select is(public.saved_search_head('plays/plays/sad') ->> 'key', 'plays/plays/sad',
  'lists that differ keep both addresses');
select ok(exists (select 1 from public.sitemap_entries() where path = '/discover/plays/plays/sad'),
  'and the sitemap has the longer one again');

-- 4. Nobody outside the database asks for the rule itself.
select ok(not has_function_privilege('anon',
  'public.saved_search_repeats_shorter(text, text, text)', 'execute'), 'a visitor can''t call the rule');
select ok(not has_function_privilege('authenticated',
  'public.saved_search_repeats_shorter(text, text, text)', 'execute'), 'a member can''t call it either');

select * from finish();
rollback;

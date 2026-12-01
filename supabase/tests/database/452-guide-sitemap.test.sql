-- Database tests for the writing guides in the sitemap (story GUIDES-3).
-- What it proves:
-- - a published English guide is listed at Romania's English place, with its area, its author and
--   the Guides home, each with the day the guide went live;
-- - it is not listed at the Romanian place while it has no Romanian text (no duplicates);
-- - a guide staff hid from search engines is left out, and so is an unpublished one.
begin;

create extension if not exists pgtap with schema extensions;

select plan(7);

-- The launch guides (guides6_launch_guides) are cleared inside this transaction, so these
-- tests start from no guides at all; the rollback at the end brings them back.
delete from public.cms_versions where content_kind in ('guide', 'guide_area', 'guide_author');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- A complete guide in the Start area by Robert, ready to publish.
create function pg_temp.full_guide() returns jsonb language sql as $$
  select jsonb_build_object(
    'title', 'How to start a story',
    'summary', 'Start when something changes, and end the first scene on a question.',
    'area', 'start', 'level', 'first_steps', 'order', 1, 'minutes', 5,
    'intro', 'A good opening makes one promise: something is about to change.',
    'steps', jsonb_build_array(
      jsonb_build_object('heading', 'Start when something changes.', 'body', 'Begin on the day that is different.')),
    'tryIt', jsonb_build_object('title', 'Your first 150 words', 'text', 'Write the first 150 words.', 'minutes', 10),
    'related', jsonb_build_array(), 'author', 'robert', 'reviewBy', '2027-05-28');
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The admin publishes the area, the author and two guides, one of them hidden from search engines.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_publish_guide(public.admin_save_guide_draft('guide_area', 'start', 'en',
  '{"title": "Start", "summary": "Begin a story, find an idea and keep going.", "order": 1}'::jsonb));
select public.admin_publish_guide(public.admin_save_guide_draft('guide_author', 'robert', 'en',
  '{"name": "Robert", "role": "Founder", "bio": "Wrote the first guides."}'::jsonb));
select public.admin_publish_guide(public.admin_save_guide_draft('guide', 'how-to-start-a-story', 'en',
  pg_temp.full_guide()));
select public.admin_publish_guide(public.admin_save_guide_draft('guide', 'a-hidden-guide', 'en',
  pg_temp.full_guide() || '{"search": {"title": "", "description": "", "hidden": true}}'::jsonb));

reset role;
create temporary table listed on commit drop as
select entries.path, entries.changed_on from public.sitemap_entries() as entries;

select ok(exists (select 1 from listed where path = '/ro/en/guides/start/how-to-start-a-story'
  and changed_on = public.romania_today()),
  'a published guide is listed in its language, with the day it went live');
select ok(exists (select 1 from listed where path = '/ro/en/guides/start'), 'its area page is listed');
select ok(exists (select 1 from listed where path = '/ro/en/guides/authors/robert'), 'its author page is listed');
select ok(exists (select 1 from listed where path = '/ro/en/guides'), 'the Guides home is listed');
select ok(not exists (select 1 from listed where path like '/ro/ro/guides%'),
  'a language the guides are not written in is left out');
select ok(not exists (select 1 from listed where path like '%/a-hidden-guide'),
  'a guide hidden from search engines is left out');

-- Taken down, it leaves the sitemap.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_unpublish_guide('guide', 'how-to-start-a-story', 'en');
reset role;
select ok(not exists (select 1 from public.sitemap_entries() as entries
                      where entries.path like '%/guides/%'),
  'an unpublished guide is gone, and with it its area, author and the Guides home');

select * from finish();
rollback;

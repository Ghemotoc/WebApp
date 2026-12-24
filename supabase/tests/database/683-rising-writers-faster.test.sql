-- Database tests for the faster "New and rising writers" (story S1-E5-23).
-- What it proves:
-- - the costly check on a story is asked only about members' stories, never about a classic. That
--   was the reason Read waited: 21,742 classics were checked to answer "nobody";
-- - the row still shows the same writers in the same order with the same card: a new adult writer,
--   and not a writer whose first story is older than the window, a deleted account or the classics
--   account, for a visitor and for a signed-in reader.
-- The other rules (age, the parent's yes, the switch, blocks) are proven in test 304.
-- Personas: adult_writer (…01), teacher (…07, stands in for the classics account) and blocker (…15).
-- Test data: stories named "faster-…-qa683"; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- The handles rising_writers() returns, in order, for whoever is signed in.
create function pg_temp.rising(page_size integer default 20) returns text[] language sql as $$
  select coalesce(array_agg(writer ->> 'handle' order by place), '{}')
  from jsonb_array_elements(public.rising_writers(page_size)) with ordinality as writers (writer, place);
$$;
create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- A fresh database has no classics account, so teacher stands in for it (as in test 304).
update public.settings set value = '"teacher"'::jsonb where key = 'classics_account_handle';
-- Only the stories below count: the seed's own ones move out of the window.
update public.stories set first_published_at = now() - interval '400 days'
where first_published_at is not null;

-- Fifty classics, one new story each for two members, first chapter out some days ago.
insert into public.stories (user_id, title, slug, rating, language_code, category_id,
  first_published_at, last_chapter_published_at)
select '00000000-0000-4000-8000-000000000007', 'Classic ' || number, 'faster-classic-' || number || '-qa683',
  'all_ages', 'en', (select id from public.categories where slug = 'fiction'),
  now() - interval '5 days', now() - interval '5 days'
from generate_series(1, 50) as numbers (number);
insert into public.stories (user_id, title, slug, rating, language_code, category_id,
  first_published_at, last_chapter_published_at)
select writer_id::uuid, 'New ' || right(writer_id, 2), 'faster-new-' || right(writer_id, 2) || '-qa683',
  'all_ages', 'en', (select id from public.categories where slug = 'fiction'),
  now() - interval '2 days', now() - interval '2 days'
from unnest(array['00000000-0000-4000-8000-000000000001',
                  '00000000-0000-4000-8000-000000000015']) as writers (writer_id);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q683' || lpad((row_number() over (order by stories.slug))::text, 4, '0'), 1,
  'One', 'x', 1, 'published', 'One', 'Text.', 1, stories.first_published_at
from public.stories where stories.slug like 'faster-%-qa683';
-- Nobody has older stories in this test: a persona's seeded ones go private.
update public.stories set visibility = 'private'
where slug not like 'faster-%-qa683'
  and user_id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000015');

/* ---------- 1. The same writers and cards ---------- */

select pg_temp.sign_out();
select is(pg_temp.rising(), array['adult_writer', 'blocker'],
  'a visitor sees both new writers, in order, and not the classics account');
select is(pg_temp.rising(1), array['adult_writer'], 'a page of one holds the first writer');
select is((select jsonb_build_object('story', writer -> 'latest_story' ->> 'title',
             'category', writer ->> 'category_slug', 'stories', writer -> 'story_count')
           from jsonb_array_elements(public.rising_writers(1)) as writers (writer)),
  '{"story": "New 01", "category": "fiction", "stories": 1}'::jsonb,
  'the card carries the latest story, its category and how many stories there are');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.rising(), array['blocker'], 'a signed-in writer sees the other one, not themselves');

/* ---------- 2. Who isn't new ---------- */

select pg_temp.as_postgres();
insert into public.stories (user_id, title, slug, rating, language_code, category_id,
  first_published_at, last_chapter_published_at)
values ('00000000-0000-4000-8000-000000000015', 'Old', 'faster-old-qa683', 'all_ages', 'en',
  (select id from public.categories where slug = 'fiction'), now() - interval '300 days', now() - interval '300 days');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q6839999', 1, 'One', 'x', 1, 'published', 'One', 'Text.', 1,
  stories.first_published_at
from public.stories where stories.slug = 'faster-old-qa683';
select pg_temp.sign_out();
select is(pg_temp.rising(), array['adult_writer'],
  'a writer whose first story is older than the window isn''t new, whatever they published since');

/* ---------- 3. No costly check on a classic ---------- */

select pg_temp.as_postgres();
-- For this test only, the check refuses to look at a story of the classics account.
create or replace function public.story_has_readable_chapter(target_story_id uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
begin
  if exists (select 1 from public.stories where stories.id = target_story_id
             and stories.user_id = '00000000-0000-4000-8000-000000000007') then
    raise exception 'a classic was checked';
  end if;
  return true;
end;
$$;
select throws_ok($$ select public.story_has_readable_chapter(stories.id) from public.stories
                    where stories.slug = 'faster-classic-1-qa683' $$,
  'P0001', 'a classic was checked', 'the test''s own check does refuse a classic');
select pg_temp.sign_out();
select lives_ok($$ select public.rising_writers() $$, 'the row is built without checking one classic');

select pg_temp.as_postgres();
update public.profiles set deleted_at = now() where id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_out();
select is(pg_temp.rising(), '{}'::text[], 'a deleted account leaves the row, and then nobody is in it');

select * from finish();
rollback;

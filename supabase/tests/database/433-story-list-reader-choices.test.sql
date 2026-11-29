-- Database tests for the "Ratings up to" and "Leave out" choices of a story list (user story 1.5,
-- board A05-ReadList; CLAUDE.md rule 18).
-- What it proves:
-- - "Ratings up to 13+" keeps All ages and 13+ stories and drops 16+ and 18+, and the total counts
--   only what is kept;
-- - leaving out a label drops every story that carries it and keeps the rest, and an empty list
--   leaves nothing out;
-- - a 14-year-old asking for "up to 18+" still never sees a 16+ story;
-- - the helper isn't callable from the app.
-- Personas: kid_14_ok (…03), teacher (…07, an adult reader). Seed stories: seed01 "Stația meteo"
-- (All ages), seed02 (made 16+ with graphic violence here) and seed03 (13+).
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
-- Whether a list holds one story, by its slug.
create function pg_temp.lists(answer jsonb, wanted_slug text) returns boolean language sql as $$
  select exists (select 1 from jsonb_array_elements(answer -> 'stories') as story
                 where story ->> 'slug' = wanted_slug);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Every seed story gets one published chapter so it is listed; seed02 becomes 16+ for graphic
-- violence.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values
  ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'rch00010', 1, 'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now()),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'rch00020', 1, 'One', 'x', 1, 'published', 'One', 'Text.', 1, now()),
  ('00000000-0000-4000-9000-000000000003', '00000000-0000-4000-8000-000000000002', 'rch00030', 1, 'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now());
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-9000-000000000002',
             '00000000-0000-4000-9000-000000000003');
update public.stories set rating = '16_plus', rating_reasons = '{graphic_violence}'
where id = '00000000-0000-4000-9000-000000000002';

/* ---------- 1. Ratings up to (an adult reader, who may see every rating) ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok(not pg_temp.lists(public.browse_stories('updated', highest_rating => '13_plus'), 'the-girl-who-fixed-radios-seed02'),
  'Ratings up to 13+ leaves the 16+ story out');
select ok(pg_temp.lists(public.browse_stories('updated', highest_rating => '13_plus'), 'statia-meteo-seed01')
    and pg_temp.lists(public.browse_stories('updated', highest_rating => '13_plus'), 'scrisori-din-cutia-postala-seed03'),
  'and keeps the All ages and 13+ stories');
select is((public.browse_stories('updated', highest_rating => '13_plus') ->> 'total')::integer,
  (public.browse_stories('updated') ->> 'total')::integer - 1,
  'the total counts one story fewer');

/* ---------- 2. Leave out ---------- */

select ok(not pg_temp.lists(public.browse_stories('updated', left_out_labels => '{graphic_violence}'), 'the-girl-who-fixed-radios-seed02'),
  'leaving out graphic violence drops the story that carries it');
select ok(pg_temp.lists(public.browse_stories('updated', left_out_labels => '{drugs,graphic_violence}'), 'statia-meteo-seed01'),
  'and keeps a story with no labels');
select is((public.browse_stories('updated', left_out_labels => '{}') ->> 'total')::integer,
  (public.browse_stories('updated') ->> 'total')::integer,
  'an empty list leaves nothing out');

/* ---------- 3. A rating above the reader's age stays out (rule 18) ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select ok(not pg_temp.lists(public.browse_stories('updated', highest_rating => '18_plus'), 'the-girl-who-fixed-radios-seed02'),
  'a 14-year-old asking for ratings up to 18+ still never sees the 16+ story');

/* ---------- 4. The helper is the database's own ---------- */

select pg_temp.sign_out();
select throws_ok($$ select public.story_passes_reader_choices('all_ages', '{}', null, null) $$,
  '42501', null, 'the helper isn''t callable from the app');

select * from finish();
rollback;

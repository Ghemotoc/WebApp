-- Database tests for the play reader (LAYOUTS-3; Robert, 27 Nov 2026, 17:34 UTC; board B16).
-- What it proves:
-- - get_chapter() answers a play chapter with layout 'play' and the story's cast, in order;
-- - a prose chapter of the same story answers layout 'prose' and an empty cast, so the cast is
--   only sent with a play;
-- - a reader who may not read the story (a 14-year-old on a 16+ story) gets no answer at all, so
--   the cast never leaks past the reader checks.
-- No new table or policy: get_chapter() keeps its own checks, tested since S1-E4-01a.
-- Personas: adult_writer (…01, the writer), teacher (…07, an adult reader), kid_14_ok (…03).
-- Test data: two published chapters on the seed story 'the-girl-who-fixed-radios-seed02' and a
-- two-name cast; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(6);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- A published play chapter and a published prose chapter, and the story's cast.
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, layout)
values
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'plread01', 1,
   'Act one', 'x', 4, 'published', 'Act one', '**MARA:** Eleven. Twelve.', 4, now(), 'play'),
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'plread02', 2,
   'After', 'x', 3, 'published', 'After', 'The lift stopped.', 3, now(), 'prose');
update public.stories
set first_published_at = now(), last_chapter_published_at = now(),
  play_cast = '[{"name": "Mara", "note": "sings alto"}, {"name": "Teo", "note": ""}]'
where id = '00000000-0000-4000-9000-000000000002';

/* ---------- 1. A play carries its layout and cast ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'plread01') ->> 'layout', 'play',
  'a play chapter says it is a play');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'plread01') -> 'play_cast',
  '[{"name": "Mara", "note": "sings alto"}, {"name": "Teo", "note": ""}]'::jsonb,
  'a play chapter carries the story''s cast, in the writer''s order');

/* ---------- 2. Prose carries no cast ---------- */

select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'plread02') ->> 'layout', 'prose',
  'a prose chapter says it is prose');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'plread02') -> 'play_cast',
  '[]'::jsonb, 'a prose chapter of the same story carries no cast');

/* ---------- 3. The reader checks still decide ---------- */

-- Break test: a 14-year-old asks for the play chapter of a 16+ story and gets nothing, cast included.
reset role;
update public.stories set rating = '16_plus' where id = '00000000-0000-4000-9000-000000000002';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'plread01'), null,
  'a reader too young for the story gets no chapter and no cast');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'plread01') ->> 'layout', 'play',
  'an adult still reads the 16+ play');

select * from finish();
rollback;

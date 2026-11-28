-- Database tests for the poem alignment (LAYOUTS-4; Robert, 27 Nov 2026, 17:34 UTC; board D15).
-- What it proves:
-- - a new chapter's poem is left-aligned;
-- - the writer can centre their own poem with set_chapter_poem_alignment() (allowed), and
--   get_chapter() then tells readers it is centred;
-- - another writer can't change it (denied: 'not_found', nothing given away), a signed-out
--   visitor is refused, and an unknown alignment is refused, both by the function and the column.
-- No new table or policy: the column is read through chapters_select_own and get_chapter().
-- Personas: adult_writer (…01, the writer), teacher (…07, another adult).
-- Test data: one published poem chapter on the seed story 'the-girl-who-fixed-radios-seed02'.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, layout)
values
  ('00000000-0000-4000-9000-000000000002', '00000000-0000-4000-8000-000000000001', 'poemal01', 1,
   'Rain', 'x', 3, 'published', 'Rain', 'The rain<br>came down', 3, now(), 'poem');
update public.stories set first_published_at = now(), last_chapter_published_at = now()
where id = '00000000-0000-4000-9000-000000000002';

/* ---------- 1. Left by default ---------- */

select is((select poem_alignment from public.chapters where code = 'poemal01'), 'left',
  'a new poem is left-aligned');

/* ---------- 2. The writer centres it ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_poem_alignment('poemal01', 'centre'), 'ok',
  'the writer can centre their own poem');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(public.get_chapter('the-girl-who-fixed-radios-seed02', 'poemal01') ->> 'poem_alignment',
  'centre', 'a reader is told the poem is centred');

/* ---------- 3. Nobody else can ---------- */

-- Break test: another adult tries to put the writer's poem back to the left.
select is(public.set_chapter_poem_alignment('poemal01', 'left'), 'not_found',
  'another writer can''t change someone else''s poem');
reset role;
select is((select poem_alignment from public.chapters where code = 'poemal01'), 'centre',
  'the poem stays centred after the refused change');

-- Break test: a signed-out visitor.
set local role anon;
select throws_ok($$ select public.set_chapter_poem_alignment('poemal01', 'left') $$, '42501',
  null, 'a signed-out visitor can''t call it');
reset role;

/* ---------- 4. Only the two alignments ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.set_chapter_poem_alignment('poemal01', 'right'), 'unknown_alignment',
  'an unknown alignment is refused');
reset role;
select throws_ok($$ update public.chapters set poem_alignment = 'justify' where code = 'poemal01' $$,
  '23514', null, 'the column refuses anything but left or centre');

select * from finish();
rollback;

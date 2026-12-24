-- Database tests for the prompt's tag and the stories of a prompt (S1-E11-105).
-- What it proves:
-- - a story started from a prompt carries it, with its short names; other stories carry none, and
--   a prompt staff deleted leaves no tag;
-- - prompt_stories() lists a prompt's stories, newest first, with their number; a prompt that hasn't
--   started, or that staff deleted, has no row;
-- - for each rule an allowed and a denied case: draft, deleted, removed by staff, above the reader's
--   rating, a block, hidden in the reader's country; a story in two languages is there once;
-- - a signed-out caller can't ask for the row, and nobody can call the shared check directly;
-- - only the writer reads the prompt of their own story and takes the tag off.
-- Personas: adult_writer (…01), teen_17 (…02), moderator (…10). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(34);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.be_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or 'ok' when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return 'ok';
exception when others then
  return sqlstate;
end;
$$;
-- The titles in a prompt's row, in order.
create function pg_temp.row_of(prompt_id uuid) returns text language sql as $$
  select coalesce(string_agg(card.value ->> 'title', ', ' order by card.place), 'none')
  from jsonb_array_elements(public.prompt_stories(prompt_id) -> 'stories')
    with ordinality as card (value, place);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The teen persona is active only once the March flags are off.
update public.feature_flags set is_enabled = false where key in ('adults_only', 'parental_consent');
update public.profiles set birth_date = make_date(birth_year, 1, 1)
where id = '00000000-0000-4000-8000-000000000001';

-- The loaded prompts step aside, so that the start days below are free on every date.
update public.writing_prompts set deleted_at = now() where deleted_at is null;
insert into public.writing_prompts (id, prompt_ro, prompt_en, starts_on, tag_names) values
  ('00000000-0000-4000-9688-0000000000a1', 'O scrisoare.', 'A letter.', public.romania_today() - 8,
   '{"en": "The letter", "ro": "Scrisoarea"}'),
  ('00000000-0000-4000-9688-0000000000a2', 'Un tren.', 'A train.', public.romania_today() - 30, '{}'),
  ('00000000-0000-4000-9688-0000000000a3', 'O ușă.', 'A door.', public.romania_today() + 7, '{}');

-- Three published stories from the letter (One, Two, Adult), one from no prompt, one from a prompt
-- that hasn't started, and one draft from the letter.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id,
  first_published_at, writing_prompt_id)
select ids.id, '00000000-0000-4000-8000-000000000001', ids.title, ids.slug, ids.rating::public.story_rating,
  'en', (select id from public.categories where slug = 'fiction'), ids.published_at, ids.prompt_id
from (values
  ('00000000-0000-4000-9688-00000000000a'::uuid, 'One', 'one-qa688', 'all_ages', now() - interval '5 days', '00000000-0000-4000-9688-0000000000a1'::uuid),
  ('00000000-0000-4000-9688-00000000000b'::uuid, 'Two', 'two-qa688', 'all_ages', now() - interval '2 days', '00000000-0000-4000-9688-0000000000a1'::uuid),
  ('00000000-0000-4000-9688-00000000000c'::uuid, 'Adult', 'adult-qa688', '18_plus', now() - interval '3 days', '00000000-0000-4000-9688-0000000000a1'::uuid),
  ('00000000-0000-4000-9688-00000000000d'::uuid, 'Plain', 'plain-qa688', 'all_ages', now() - interval '3 days', null),
  ('00000000-0000-4000-9688-00000000000e'::uuid, 'Early', 'early-qa688', 'all_ages', now() - interval '3 days', '00000000-0000-4000-9688-0000000000a3'::uuid),
  ('00000000-0000-4000-9688-00000000000f'::uuid, 'Draft', 'draft-qa688', 'all_ages', null, '00000000-0000-4000-9688-0000000000a1'::uuid)
) as ids (id, title, slug, rating, published_at, prompt_id);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q688' || right(stories.id::text, 1) || 'aa1', 1,
  'One', 'x', 1, 'published', 'One', 'Text.', 1, stories.first_published_at
from public.stories where stories.slug like '%-qa688' and stories.slug <> 'draft-qa688';

/* ---------- 1. The tag on the story page ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.get_story_page('one-qa688') -> 'writing_prompt',
  '{"prompt_id": "00000000-0000-4000-9688-0000000000a1", "prompt_kind": "weekly", "names": {"en": "The letter", "ro": "Scrisoarea"}}'::jsonb,
  'a story carries its prompt, with the short names');
select is(public.get_story_page('plain-qa688') -> 'writing_prompt', 'null'::jsonb,
  'a story started without a prompt carries none');
select pg_temp.sign_out();
select is(public.get_story_page('one-qa688') #>> '{writing_prompt,names,en}', 'The letter',
  'a visitor reads the tag too');

/* ---------- 2. The row ---------- */

select is(pg_temp.refusal($$ select public.prompt_stories('00000000-0000-4000-9688-0000000000a1') $$), '42501',
  'denied: a signed-out caller can''t ask for the row');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal($$ select * from public.prompt_story_ids('00000000-0000-4000-9688-0000000000a1') $$), '42501',
  'denied: nobody calls the shared check directly');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'Two, Adult, One',
  'allowed: an adult sees every published story of the prompt, newest first, and no draft');
select is(public.prompt_stories('00000000-0000-4000-9688-0000000000a1', 1) ->> 'total', '3',
  'the number counts them all, however many cards were asked for');
select is(jsonb_array_length(public.prompt_stories('00000000-0000-4000-9688-0000000000a1', 1) -> 'stories'), 1,
  'and only the cards asked for come');
select is(public.prompt_stories('00000000-0000-4000-9688-0000000000a2'), '{"total": 0, "stories": []}'::jsonb,
  'a prompt nobody wrote from has an empty row');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a3'), 'none',
  'denied: a prompt that hasn''t started has no row');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'Two, One',
  'denied: a reader under 18 doesn''t see the 18+ story');
select is(public.prompt_stories('00000000-0000-4000-9688-0000000000a1') ->> 'total', '2',
  'and the number leaves it out');

-- A draft that gets published joins the row.
select pg_temp.be_postgres();
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9688-00000000000f', '00000000-0000-4000-8000-000000000001', 'q688faa1', 1,
  'One', 'x', 1, 'published', 'One', 'Text.', 1, now());
update public.stories set first_published_at = now() where slug = 'draft-qa688';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'Draft, Two, One',
  'allowed: once published, the draft is in the row');

-- Deleted by its writer.
select pg_temp.be_postgres();
update public.stories set deleted_at = now() where slug = 'draft-qa688';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'Two, One',
  'denied: a deleted story leaves the row');

-- Hidden by staff, then put back.
select pg_temp.be_postgres();
insert into public.moderated_items (id, user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-9688-0000000000b1', '00000000-0000-4000-8000-000000000001', 'story',
  '00000000-0000-4000-9688-00000000000b', 'hidden', '00000000-0000-4000-8000-000000000010', 'S1-E11-105 test.');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'One',
  'denied: a story staff hid is not in the row');
select pg_temp.be_postgres();
update public.moderated_items set state = 'removed' where id = '00000000-0000-4000-9688-0000000000b1';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'One', 'denied: nor one they removed');
select pg_temp.be_postgres();
delete from public.moderated_items where id = '00000000-0000-4000-9688-0000000000b1';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'Two, One', 'allowed: put back, it returns');

-- Hidden in the reader's country, then not.
select pg_temp.be_postgres();
update public.profiles set country_code = 'SE' where id = '00000000-0000-4000-8000-000000000002';
update public.stories set hidden_in_countries = '{SE}' where slug = 'two-qa688';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'One',
  'denied: a story hidden in the reader''s country is not in the row');
select pg_temp.be_postgres();
update public.stories set hidden_in_countries = '{DE}' where slug = 'two-qa688';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'Two, One',
  'allowed: hidden in another country, it is');

-- A block, then none.
select pg_temp.be_postgres();
insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'none',
  'denied: across a block nobody sees the other''s stories');
select pg_temp.be_postgres();
delete from public.blocks where user_id = '00000000-0000-4000-8000-000000000002';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'Two, One', 'allowed: without the block they do');

-- "One" also in Romanian: a story in two languages is one story.
select pg_temp.be_postgres();
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id,
  first_published_at, edition_of_story_id)
values ('00000000-0000-4000-9688-000000000010', '00000000-0000-4000-8000-000000000001', 'Unu', 'unu-qa688',
  'all_ages', 'ro', (select id from public.categories where slug = 'fiction'), now() - interval '1 day',
  '00000000-0000-4000-9688-00000000000a');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, translation_of_chapter_id)
values ('00000000-0000-4000-9688-000000000010', '00000000-0000-4000-8000-000000000001', 'q688gaa1', 1,
  'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now() - interval '1 day',
  (select id from public.chapters where code = 'q688aaa1'));
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.prompt_stories('00000000-0000-4000-9688-0000000000a1') ->> 'total', '2',
  'a story in two languages counts once');
select is(public.get_story_page('unu-qa688') #>> '{writing_prompt,names,en}', 'The letter',
  'and its other language carries the same tag');

/* ---------- 3. The writer's own story ---------- */

select is(public.my_story_prompt('one-qa688'), null, 'denied: nobody reads the prompt of another writer''s story settings');
select is(public.leave_story_prompt('one-qa688'), false, 'denied: nor takes its tag off');
select pg_temp.sign_out();
select is(pg_temp.refusal($$ select public.leave_story_prompt('one-qa688') $$), '42501', 'denied: nor does a visitor');
select is(pg_temp.refusal($$ select public.my_story_prompt('one-qa688') $$), '42501', 'who can''t read the settings either');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.my_story_prompt('one-qa688') #>> '{names,en}', 'The letter', 'allowed: the writer reads it');
select is(public.leave_story_prompt('one-qa688'), true, 'and takes the tag off');
select is(public.my_story_prompt('one-qa688'), null, 'then the story has no prompt');
select is(public.leave_story_prompt('one-qa688'), false, 'a second press changes nothing');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'Two, Adult', 'and the story has left the row');

-- A prompt staff deleted leaves no tag and no row.
select pg_temp.be_postgres();
update public.writing_prompts set deleted_at = now() where id = '00000000-0000-4000-9688-0000000000a1';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.get_story_page('two-qa688') -> 'writing_prompt', 'null'::jsonb, 'a deleted prompt leaves no tag');
select is(pg_temp.row_of('00000000-0000-4000-9688-0000000000a1'), 'none', 'and no row');

select * from finish();
rollback;

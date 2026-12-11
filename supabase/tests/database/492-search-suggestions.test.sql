-- Database tests for typo fixes and "Did you mean" (SEARCH-2a; doc "Search: smart search with
-- typo fixes and meaning", approved by Robert on 10 Dec 2026, 10:16 UTC).
-- What it proves:
-- - a published story's words reach search_words with a count, and leave it with the story;
-- - search_suggestion() offers "Pride and Prejudice" for "Pride and Prejudise", keeps known
--   words and capitals as typed, and offers nothing for a correct or hopeless search;
-- - it offers nothing that would only find a story the reader may not see: an Adult story for a
--   visitor or a 14-year-old, or a story by a writer the reader blocked;
-- - search_writers() finds a writer by a close spelling of the username, and search_tags() a tag;
-- - search_words_select_staff and story_search_words_select_staff: staff who may view stories read
--   the words, a member and a visitor don't, and nobody writes them directly.
-- Personas: adult_writer (…01), kid_14_ok (…03), admin (…09), teen_17 (…02). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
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
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. A story to find, and its words ---------- */

insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, first_published_at, blurb)
values ('00000000-0000-4000-9492-00000000000a', '00000000-0000-4000-8000-000000000001',
        'Pride and Prejudice', 'pride-qa492', 'all_ages', 'en',
        (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
        'Elizabeth Bennet and Mr Darcy.');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9492-00000000000a', '00000000-0000-4000-8000-000000000001', 'q492aaa1', 1,
        'One', 'x', 1, 'published', 'One', 'Text.', 1, now() - interval '1 day');
update public.stories set last_chapter_published_at = now() - interval '1 day'
where id = '00000000-0000-4000-9492-00000000000a';
-- An approved tag on it, for the Tags tab.
insert into public.tags (id, name, normalised_name, status)
values ('00000000-0000-4000-9492-0000000000a1', 'lighthouses', 'lighthouses', 'approved');
insert into public.story_tags (story_id, tag_id, user_id)
values ('00000000-0000-4000-9492-00000000000a', '00000000-0000-4000-9492-0000000000a1',
        '00000000-0000-4000-8000-000000000001');

select ok((select story_count from public.search_words where word = 'prejudice') >= 1,
  'a story''s words reach the word list with a count');
select ok(exists (select 1 from public.story_search_words
                  where story_id = '00000000-0000-4000-9492-00000000000a' and word = 'bennet'),
  'the blurb''s words are the story''s too');
select ok(not exists (select 1 from public.story_search_words
                      where story_id = '00000000-0000-4000-9492-00000000000a' and word = 'mr'),
  'words under 3 letters are left out');

/* ---------- 2. Did you mean ---------- */

select pg_temp.sign_out();
select is(public.search_suggestion('Pride and Prejudise'), 'Pride and Prejudice',
  'a misspelt word becomes the closest word a story uses, with its capital');
select is(public.search_suggestion('pridee and prejudise'), 'pride and prejudice',
  'two misspelt words are both fixed, in lower case as typed');
select is(public.search_suggestion('Pride and Prejudice'), null,
  'a search spelt right has no suggestion');
select is(public.search_suggestion('qzxwvy'), null,
  'a word with no close spelling has no suggestion');
select is(public.search_suggestion('a'), null, 'a term of 1 letter has none');

-- Adult: a visitor and a 14-year-old may not see it, so no suggestion leads there.
reset role;
update public.stories set rating = '18_plus' where id = '00000000-0000-4000-9492-00000000000a';
select pg_temp.sign_out();
select is(public.search_suggestion('Pride and Prejudise'), null,
  'a visitor gets no suggestion that only finds an Adult story');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(public.search_suggestion('Pride and Prejudise'), null,
  'nor does a 14-year-old');
reset role;
update public.stories set rating = 'all_ages' where id = '00000000-0000-4000-9492-00000000000a';

-- Blocks: a reader who blocked the writer gets no suggestion leading to the writer's story.
insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.search_suggestion('Pride and Prejudise'), null,
  'a reader who blocked the writer gets no suggestion that only finds their story');
reset role;
delete from public.blocks where user_id = '00000000-0000-4000-8000-000000000002';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.search_suggestion('Pride and Prejudise'), 'Pride and Prejudice',
  'and gets it again once the block is gone');

/* ---------- 3. Writers and tags by a close spelling ---------- */

select pg_temp.sign_out();
select ok(public.search_writers('adult_writr') -> 'writers' @> '[{"handle": "adult_writer"}]'::jsonb,
  'a close spelling of a username finds the writer');
select ok(public.search_writers('adult_wri') -> 'writers' @> '[{"handle": "adult_writer"}]'::jsonb,
  'part of the username still finds them, as before');
select ok(public.search_tags('lighthuses') -> 'tags' @> '[{"name": "lighthouses"}]'::jsonb,
  'a close spelling of a tag finds the tag');
select is((public.search_writers('qzxwvy') ->> 'total')::integer, 0,
  'a name with no close spelling finds no writer');

/* ---------- 4. Who reads the words ---------- */

select is(pg_temp.refusal($$ select count(*) from public.search_words $$), '42501',
  'a visitor can''t read the word list');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select ok((select count(*) from public.search_words where word = 'prejudice') = 1,
  'allowed: search_words_select_staff: staff who may view stories read the word list');
select ok((select count(*) from public.story_search_words
           where story_id = '00000000-0000-4000-9492-00000000000a') > 0,
  'allowed: story_search_words_select_staff: and each story''s words');
select is(pg_temp.refusal($$ insert into public.search_words (word) values ('direct') $$), '42501',
  'nobody writes the word list directly, staff included');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.search_words), 0,
  'denied: search_words_select_staff: a member reads no word');
select is((select count(*)::integer from public.story_search_words), 0,
  'denied: story_search_words_select_staff: nor a story''s words, their own included');

/* ---------- 5. Words leave with the story ---------- */

reset role;
update public.stories set blurb = 'Only Darcy now.' where id = '00000000-0000-4000-9492-00000000000a';
select ok(not exists (select 1 from public.story_search_words
                      where story_id = '00000000-0000-4000-9492-00000000000a' and word = 'bennet'),
  'a word taken out of the blurb leaves the story''s words');
delete from public.story_tags where story_id = '00000000-0000-4000-9492-00000000000a';
delete from public.chapters where story_id = '00000000-0000-4000-9492-00000000000a';
delete from public.stories where id = '00000000-0000-4000-9492-00000000000a';
select is((select story_count from public.search_words where word = 'prejudice'), null,
  'a word no story uses any more leaves the word list');

select * from finish();
rollback;

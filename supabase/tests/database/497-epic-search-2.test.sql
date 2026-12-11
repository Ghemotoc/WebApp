-- The SEARCH-2 epic check (SEARCH-2-QA; doc "Search: smart search with typo fixes and meaning",
-- Summary, "Safety and privacy rules", approved by Robert on 10 Dec 2026, 10:16 UTC).
-- It runs the stories' database parts together (typo fixes 2a, word forms 2b, plain-word filters
-- 2c, meaning 2d, counts 2e) and proves the doc's rules end to end:
-- - rule 1: every story result passes listed_stories(): by words, by a plain-word filter and by
--   meaning, a 14-year-old never gets an Adult story and a reader never gets a story by a writer
--   they blocked;
-- - rule 2: "Did you mean" shows only when the corrected search finds a story for that reader;
-- - rule 3: the word list holds only published stories staff have not hidden or removed, and a
--   story leaves it at once when hidden or unpublished, and comes back when restored;
-- - rule 4: the server keeps counts only, never the words typed;
-- - rule 5: a draft never goes to the meaning model, and a hidden or deleted story loses its
--   vector at once;
-- - rule 6: meaning search is off until the switch is turned on.
-- Rules 7 and 8 (the 300 ms wait, no hosted search company) are in
-- src/features/search/searchSafetyRules.test.ts.
-- Vectors are made up, as in 495: one direction per story, so "closest" is known without the
-- model. Personas: adult_writer (…01), kid_14_ok (…03), moderator (…10), blocker (…15) and
-- blocked (…16): blocker blocks blocked in the seed. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(31);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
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
-- A made-up vector of 1,024 numbers pointing one way: 1 at one place, a little at the next.
create function pg_temp.direction(place integer) returns text language sql as $$
  select '[' || array_to_string(array(
    select case when position = place then 1 when position = place + 1 then 0.1 else 0 end
    from generate_series(1, 1024) as position), ',') || ']';
$$;
-- The slugs a search finds, in order, for the signed-in reader (a rating filter and a query
-- vector are optional).
create function pg_temp.found(term text, query_meaning text default null,
                              rating public.story_rating default null) returns text
language sql as $$
  select coalesce(string_agg(card ->> 'slug', ' ' order by place), '')
  from jsonb_array_elements(
         public.browse_stories('search', term, sort_order => 'relevance', story_rating => rating,
                               query_meaning => query_meaning) -> 'stories')
       with ordinality as rows (card, place);
$$;
-- Whether a word is in the "Did you mean" list (read as the database owner).
create function pg_temp.listed(target_word text) returns boolean language sql as $$
  select exists (select 1 from public.search_words where word = target_word);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Five stories, each with a word no seeded story uses ---------- */

-- a: Adult, by adult_writer. b: All ages, by blocked. c: All ages, staff will hide it.
-- d: drafts only. e: All ages, the control.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id,
  first_published_at, last_chapter_published_at, blurb)
values
  ('00000000-0000-4000-9497-00000000000a', '00000000-0000-4000-8000-000000000001',
   'Quillmarrow Vespers', 'quill-qa497', '18_plus', 'en',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   now() - interval '1 day', 'Night songs.'),
  ('00000000-0000-4000-9497-00000000000b', '00000000-0000-4000-8000-000000000016',
   'Brindlewick Harbour', 'brindle-qa497', 'all_ages', 'en',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   now() - interval '1 day', 'Boats.'),
  ('00000000-0000-4000-9497-00000000000c', '00000000-0000-4000-8000-000000000001',
   'Thistlegrove Lantern', 'thistle-qa497', 'all_ages', 'en',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   now() - interval '1 day', 'A light.'),
  ('00000000-0000-4000-9497-00000000000d', '00000000-0000-4000-8000-000000000001',
   'Marrowfen Sketches', 'marrow-qa497', 'all_ages', 'en',
   (select id from public.categories where slug = 'fiction'), null, null, 'Not out yet.'),
  ('00000000-0000-4000-9497-00000000000e', '00000000-0000-4000-8000-000000000001',
   'Copperfinch Meadow', 'copper-qa497', 'all_ages', 'en',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   now() - interval '1 day', 'Birds.');
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body,
  word_count, status, published_title, published_body, published_word_count, first_published_at)
select ('00000000-0000-4000-9497-0000000001' || right(stories.id::text, 2))::uuid,
       stories.id, stories.user_id, 'q4970' || right(stories.id::text, 3), 1, 'One', 'x', 1,
       'published', 'One', 'Text.', 1, now() - interval '1 day'
from public.stories where stories.slug in ('quill-qa497', 'brindle-qa497', 'thistle-qa497',
                                           'copper-qa497');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
  word_count, status)
values ('00000000-0000-4000-9497-00000000000d', '00000000-0000-4000-8000-000000000001',
        'q497000d', 1, 'One', 'x', 1, 'draft');
-- Made-up vectors: a 10, b 20, c 30, e 40.
update public.story_search_documents
set meaning = pg_temp.direction(case story_id
                when '00000000-0000-4000-9497-00000000000a' then 10
                when '00000000-0000-4000-9497-00000000000b' then 20
                when '00000000-0000-4000-9497-00000000000c' then 30
                else 40 end)::extensions.halfvec(1024),
    meaning_stale = false
where story_id in ('00000000-0000-4000-9497-00000000000a', '00000000-0000-4000-9497-00000000000b',
                   '00000000-0000-4000-9497-00000000000c', '00000000-0000-4000-9497-00000000000e');

/* ---------- 2. Rule 6: meaning search is off until switched on ---------- */

select is((select is_enabled from public.feature_flags where key = 'semantic_search'), false,
  'rule 6: meaning search is off until the switch is turned on');
update public.feature_flags set is_enabled = true where key = 'semantic_search';

/* ---------- 3. Rule 1: every result passes listed_stories() ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.found('quillmarrow'), 'quill-qa497', 'rule 1: an adult finds the Adult story by its words');
select is(pg_temp.found('misty orchard ballad', pg_temp.direction(10)), 'quill-qa497',
  'rule 1: and by meaning');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(pg_temp.found('copperfinch'), 'copper-qa497', 'rule 1: a 14-year-old finds an All ages story');
select is(pg_temp.found('quillmarrow'), '', 'rule 1: but not the Adult story by its words');
select is(pg_temp.found('quillmarrow', rating => '18_plus'), '',
  'rule 1: nor with "for adults" read as the Adult filter');
select is(pg_temp.found('misty orchard ballad', pg_temp.direction(10)), '',
  'rule 1: nor by meaning');
select is(pg_temp.found('brindlewick'), 'brindle-qa497',
  'rule 1: a reader who blocked nobody finds the 17-year-old writer''s story');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000015');
select is(pg_temp.found('brindlewick'), '', 'rule 1: a reader who blocked its writer doesn''t, by words');
select is(pg_temp.found('harbour boats', pg_temp.direction(20)), '', 'rule 1: nor by meaning');

/* ---------- 4. Rule 2: "Did you mean" only when it finds a story for this reader ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.search_suggestion('Quillmarow'), 'Quillmarrow',
  'rule 2: an adult''s misspelling of the Adult title is corrected');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(public.search_suggestion('Quillmarow'), null,
  'rule 2: a 14-year-old''s misspelling never brings up the Adult title');
select is(public.search_suggestion('Brindlewik'), 'Brindlewick',
  'rule 2: a reader who blocked nobody gets the correction');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000015');
select is(public.search_suggestion('Brindlewik'), null,
  'rule 2: a reader who blocked the writer never gets their title');

reset role;

/* ---------- 5. Rule 3: only published, unhidden stories feed the word list ---------- */

select ok(not pg_temp.listed('marrowfen')
          and not exists (select 1 from public.story_search_words
                          where story_id = '00000000-0000-4000-9497-00000000000d'),
  'rule 3: a story with drafts only puts no word in the list');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.search_suggestion('Marrowfenn'), null,
  'rule 3: so its title is never offered, not even to its writer');
reset role;

select ok(pg_temp.listed('thistlegrove'), 'rule 3: a published story''s words are in the list');
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-8000-000000000001', 'story', '00000000-0000-4000-9497-00000000000c',
        'hidden', '00000000-0000-4000-8000-000000000010', 'Epic check: hidden.');
select ok(not pg_temp.listed('thistlegrove'), 'rule 3: a story staff hide leaves the list at once');
select is((select meaning from public.story_search_documents
           where story_id = '00000000-0000-4000-9497-00000000000c'), null,
  'rule 5: and loses its meaning vector at once');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.found('lantern light', pg_temp.direction(30)), '',
  'rule 1: a hidden story isn''t found by meaning either');
reset role;
update public.moderated_items
set restored_at = now(), restored_by_user_id = '00000000-0000-4000-8000-000000000010',
    restore_reason = 'Epic check: restored.'
where item_id = '00000000-0000-4000-9497-00000000000c' and restored_at is null;
select ok(pg_temp.listed('thistlegrove'), 'rule 3: a restored story''s words come back');
select ok((select meaning_stale from public.story_search_documents
           where story_id = '00000000-0000-4000-9497-00000000000c'),
  'rule 5: and a new vector is due for it');

-- A chapter of the control story hidden by staff, then the chapter unpublished.
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-8000-000000000001', 'chapter', '00000000-0000-4000-9497-00000000010e',
        'removed', '00000000-0000-4000-8000-000000000010', 'Epic check: removed.');
select ok(not pg_temp.listed('copperfinch'),
  'rule 3: a story whose only chapter staff removed leaves the list');
delete from public.moderated_items where item_id = '00000000-0000-4000-9497-00000000010e';
select ok(pg_temp.listed('copperfinch'), 'rule 3: and comes back when the chapter does');
update public.chapters set status = 'draft' where id = '00000000-0000-4000-9497-00000000010e';
select ok(not pg_temp.listed('copperfinch'), 'rule 3: an unpublished story leaves the list');
update public.chapters set status = 'published' where id = '00000000-0000-4000-9497-00000000010e';
select ok(pg_temp.listed('copperfinch'), 'rule 3: and comes back when published again');

/* ---------- 6. Rule 5: only published text goes to the meaning model ---------- */

select vault.create_secret('test-meaning-key', 'meaning_worker_key')
  where not exists (select 1 from vault.secrets where name = 'meaning_worker_key');
select vault.update_secret(id, 'test-meaning-key') from vault.secrets where name = 'meaning_worker_key';

-- Only the draft story and the control are due; the draft changed first.
update public.story_search_documents set meaning_stale = false
where story_id not in ('00000000-0000-4000-9497-00000000000d', '00000000-0000-4000-9497-00000000000e');
update public.story_search_documents set meaning_stale = true, meaning = null
where story_id in ('00000000-0000-4000-9497-00000000000d', '00000000-0000-4000-9497-00000000000e');
select is((select string_agg(item ->> 'story_id', ' ')
           from jsonb_array_elements(public.meaning_worker_claim('test-meaning-key', 1)) as item),
  '00000000-0000-4000-9497-00000000000e',
  'rule 5: the worker never claims a draft, and a draft doesn''t take the place of a published story');

update public.story_search_documents
set meaning = pg_temp.direction(10)::extensions.halfvec(1024), meaning_stale = false
where story_id = '00000000-0000-4000-9497-00000000000a';
update public.stories set deleted_at = now() where id = '00000000-0000-4000-9497-00000000000a';
select is((select meaning from public.story_search_documents
           where story_id = '00000000-0000-4000-9497-00000000000a'), null,
  'rule 5: a deleted story loses its vector at once, without waiting for the worker');

/* ---------- 7. Rule 4: counts only, never the words ---------- */

select is((select array_agg(column_name::text order by column_name::text)
           from information_schema.columns
           where table_schema = 'public' and table_name = 'search_counts'),
  array['counted_on', 'result_size', 'searches', 'with_correction', 'with_filters'],
  'rule 4: the search counts have no column for what was typed');
select is(pg_get_function_identity_arguments('public.count_search(text, boolean, boolean)'::regprocedure),
  'result_size text, used_correction boolean, used_filters boolean',
  'rule 4: counting a search takes its size and two yes-or-no answers only');
select is(pg_temp.refusal($$select public.count_search('quillmarrow', false, false)$$), '23514',
  'rule 4: words sent as a size are refused, so they are never kept');

select * from finish();
rollback;

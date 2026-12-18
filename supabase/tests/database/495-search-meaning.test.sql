-- Database tests for meaning-based search (SEARCH-2d; doc "Search: smart search with typo fixes
-- and meaning", approved by Robert on 10 Dec 2026, 10:16 UTC).
-- What it proves:
-- - the semantic_search switch exists and is off, and while it is off a query vector changes
--   nothing;
-- - with it on, a story whose vector is closest to the query is found even when no word matches,
--   and a story far in meaning is not;
-- - a 14-year-old never gets a 16+ story by meaning; an adult does (rule 18: listed_stories());
-- - "Best match" puts a story found by both words and meaning first;
-- - a query that isn't 1,024 numbers is refused;
-- - a story's vector goes stale when its words change; the worker (with the Vault key only)
--   claims stale rows with their words, saves vectors only for unchanged words, and drops the
--   vector of a deleted story;
-- - nothing runs without the worker's address, and only the worker functions and browse_stories()
--   are open to the app.
-- Vectors are made up: one direction per story (1 in one place, 0 elsewhere), so "closest" is
-- known without the model. Personas: adult_writer (…01), kid_14_ok (…03). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(22);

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
-- The slugs a search finds, in order, for the signed-in reader.
create function pg_temp.found(term text, query_meaning text) returns text language sql as $$
  select coalesce(string_agg(card ->> 'slug', ' ' order by place), '')
  from jsonb_array_elements(
         public.browse_stories('search', term, sort_order => 'relevance',
                               query_meaning => query_meaning) -> 'stories')
       with ordinality as rows (card, place);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Three stories with made-up vectors ---------- */

-- Lighthouse (All ages, direction 10), sea (16+, direction 20) and dragons (All ages, 30).
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id,
  first_published_at, blurb)
values
  ('00000000-0000-4000-9495-00000000000a', '00000000-0000-4000-8000-000000000001',
   'The Keeper', 'keeper-qa495', 'all_ages', 'en',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   'A man tends a light on an island.'),
  ('00000000-0000-4000-9495-00000000000b', '00000000-0000-4000-8000-000000000001',
   'Salt Nights', 'salt-qa495', '16_plus', 'ro',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   'Marea, noaptea.'),
  ('00000000-0000-4000-9495-00000000000c', '00000000-0000-4000-8000-000000000001',
   'Wyrmquill Keeper', 'wyrm-qa495', 'all_ages', 'en',
   (select id from public.categories where slug = 'fiction'), now() - interval '5 days',
   'Dragons.');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q4950' || right(stories.id::text, 3), 1, 'One', 'x', 1,
       'published', 'One', 'Text.', 1, now() - interval '1 day'
from public.stories where stories.slug like '%-qa495';
update public.story_search_documents set meaning = pg_temp.direction(10)::extensions.halfvec(1024),
  meaning_stale = false where story_id = '00000000-0000-4000-9495-00000000000a';
update public.story_search_documents set meaning = pg_temp.direction(20)::extensions.halfvec(1024),
  meaning_stale = false where story_id = '00000000-0000-4000-9495-00000000000b';
update public.story_search_documents set meaning = pg_temp.direction(30)::extensions.halfvec(1024),
  meaning_stale = false where story_id = '00000000-0000-4000-9495-00000000000c';

/* ---------- 2. The switch ---------- */

select is((select is_enabled from public.feature_flags where key = 'semantic_search'), false,
  'the semantic_search switch exists and is off');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.found('lonely beacon warden', pg_temp.direction(10)), '',
  'with the switch off, a query vector finds nothing the words don''t');

reset role;
update public.feature_flags set is_enabled = true where key = 'semantic_search';

/* ---------- 3. Found by meaning ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.found('lonely beacon warden', pg_temp.direction(10)), 'keeper-qa495',
  'with the switch on, the story closest in meaning is found though no word matches');
select is(pg_temp.found('lonely beacon warden', pg_temp.direction(500)), '',
  'a story far in meaning is not found');
select is(pg_temp.found('lonely beacon warden', null), '',
  'without a query vector the search is words only');
select is(pg_temp.found('keeper', pg_temp.direction(10)), 'keeper-qa495 wyrm-qa495',
  'Best match puts the story found by words and meaning before the one found by words alone');
select is(pg_temp.found('sea at night', pg_temp.direction(20)), 'salt-qa495',
  'an adult finds the 16+ Romanian story by meaning from English words');

-- Rule 18: a 14-year-old never gets the 16+ story, by meaning or otherwise.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(pg_temp.found('sea at night', pg_temp.direction(20)), '',
  'a 14-year-old does not get the 16+ story by meaning');
select is(pg_temp.refusal($$select public.browse_stories('search', 'sea', query_meaning => '[1,2,3]')$$),
  '22023', 'a query that isn''t 1,024 numbers is refused');

reset role;

/* ---------- 4. Stale vectors ---------- */

update public.stories set blurb = 'A woman keeps the lamp on a rock.'
where id = '00000000-0000-4000-9495-00000000000a';
select ok((select meaning_stale from public.story_search_documents
           where story_id = '00000000-0000-4000-9495-00000000000a'),
  'a blurb change makes the story''s vector stale');
select ok(not (select meaning_stale from public.story_search_documents
               where story_id = '00000000-0000-4000-9495-00000000000c'),
  'an unchanged story''s vector stays fresh');

/* ---------- 5. The worker ---------- */

select is(pg_temp.refusal($$select public.meaning_worker_claim('wrong-key')$$), '42501',
  'without the Vault key nobody claims stale vectors');

select vault.create_secret('test-meaning-key', 'meaning_worker_key')
  where not exists (select 1 from vault.secrets where name = 'meaning_worker_key');
select vault.update_secret(id, 'test-meaning-key') from vault.secrets where name = 'meaning_worker_key';

create temporary table claimed as
  select item from jsonb_array_elements(public.meaning_worker_claim('test-meaning-key', 50)) as item
  where item ->> 'story_id' = '00000000-0000-4000-9495-00000000000a';
select is((select item ->> 'text' from claimed),
  'The Keeper. A woman keeps the lamp on a rock.',
  'the worker claims the stale story with its title and blurb');

select is(public.meaning_worker_save('test-meaning-key', jsonb_build_array(jsonb_build_object(
    'story_id', '00000000-0000-4000-9495-00000000000a',
    'version', 'an-old-fingerprint',
    'meaning', pg_temp.direction(40)::jsonb))), 0,
  'a vector made from words that changed meanwhile is not saved');
select is(public.meaning_worker_save('test-meaning-key', jsonb_build_array(jsonb_build_object(
    'story_id', '00000000-0000-4000-9495-00000000000a',
    'version', (select item ->> 'version' from claimed),
    'meaning', pg_temp.direction(40)::jsonb))), 1,
  'a vector for unchanged words is saved');
select ok(not (select meaning_stale from public.story_search_documents
               where story_id = '00000000-0000-4000-9495-00000000000a'),
  'a saved vector is fresh again');
select is(pg_temp.refusal($$select public.meaning_worker_save('test-meaning-key',
    '[{"story_id": "00000000-0000-4000-9495-00000000000a", "version": "x", "meaning": [1, 2]}]')$$),
  '22023', 'a saved vector that isn''t 1,024 numbers is refused');

-- A deleted story loses its vector at the next claim.
update public.stories set deleted_at = now() where id = '00000000-0000-4000-9495-00000000000c';
select public.meaning_worker_claim('test-meaning-key', 1);
select is((select meaning from public.story_search_documents
           where story_id = '00000000-0000-4000-9495-00000000000c'), null,
  'a deleted story''s vector is gone at the next claim');

select is(public.run_meaning_worker(), false,
  'nothing is sent while the worker''s address is unset');

/* ---------- 6. Who may call what ---------- */

select ok(has_function_privilege('anon',
    'public.browse_stories(text, text, text, public.completion_status, text, text, integer, integer, text, public.story_rating, text, text, text, public.story_rating, public.story_rating_reason[], text, text)',
    'execute'),
  'allowed: a visitor may list and search stories, by meaning too');
select ok(not has_function_privilege('anon', 'public.stories_closest_in_meaning(text)', 'execute')
          and not has_function_privilege('authenticated', 'public.story_meaning_text(uuid)', 'execute'),
  'denied: the app may not read vectors or story words for vectors directly');
select ok(not has_function_privilege('authenticated', 'public.run_meaning_worker()', 'execute'),
  'denied: only the database''s own job calls the worker');

select * from finish();
rollback;

-- Database tests for the quicker search (S1-E5-41).
-- Migration 20270205101617 changes how search finds its answers, never which answers. So each part is
-- held to the older, slower way of asking the same question, for a visitor, a member of 14 and an adult:
-- - a word with two English spellings comes back as before;
-- - a search finds the stories whose words match, after every rule about who may see them;
-- - a typed title counts only when this reader may see a story with that title;
-- - the Writers tab holds the writers, and their number of stories, that this reader may see;
-- - the language list holds each language with a story this reader can open, live.
-- Test data: ten stories of the spec's own, changed only inside this transaction.
begin;

create extension if not exists pgtap with schema extensions;

select plan(48);

create function pg_temp.sign_in(persona_number text) returns void language sql as $$
  select set_config('request.jwt.claims', case when persona_number is null then '{"role": "anon"}'
    else json_build_object('sub', '00000000-0000-4000-8000-0000000000' || persona_number,
                           'role', 'authenticated')::text end, true);
$$;

/* ---------- 0. Test data ---------- */

-- adult_writer (01) is known to be an adult, so 18+ opens. teacher (07) blocks blocked (16).
update public.profiles set birth_date = make_date(birth_year, 1, 1) where handle = 'adult_writer';
insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000016')
on conflict do nothing;

-- Titles that are also filters in plain words, one for each rule that can hide a story.
create temporary table made (number integer primary key, writer text, title text, language_code text,
  rating public.story_rating, visibility public.story_visibility);
insert into made values
  (1, '07', 'Fantasy short',   'isl', 'all_ages', 'public'),
  (2, '07', 'Horror long',     'mlt', '18_plus',  'public'),
  (3, '16', 'Mystery short',   'gle', 'all_ages', 'public'),
  (4, '07', 'Romance long',    'eus', 'all_ages', 'private'),
  (5, '07', 'Fantasy long',    'cat', 'all_ages', 'public'),   -- its title is hidden by moderators
  (6, '07', 'Horror short',    'glg', 'all_ages', 'public'),   -- removed by moderators
  (7, '07', 'Quillwharf',      'swa', 'all_ages', 'public'),
  (8, '07', 'Quillwharf două', 'zul', 'all_ages', 'public'),   -- another language of story 7
  (9, '16', 'Quillwharf colour', 'swa', '13_plus', 'public'),
  (10, '07', 'Mystery long',   'xho', 'all_ages', 'public');   -- hidden in Sweden
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, visibility,
  edition_of_story_id, first_published_at, last_chapter_published_at)
select ('00000000-0000-4000-9717-' || lpad(made.number::text, 12, '0'))::uuid,
  ('00000000-0000-4000-8000-0000000000' || made.writer)::uuid, 'quick717-' || made.number, made.title,
  made.language_code, (select id from public.categories where slug = 'fiction'), made.rating,
  made.visibility, case when made.number = 8 then '00000000-0000-4000-9717-000000000007'::uuid end,
  now(), now()
from made order by made.number;
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at,
  translation_of_chapter_id)
select replace(stories.id::text, '-9717-', '-9718-')::uuid, stories.id, stories.user_id, 'qs7170' || lpad(substr(stories.slug, 10), 2, '0'), 1, 'One', 'x', 1,
  'published', 'One', 'A chapter.', 2, now(),
  case when stories.slug = 'quick717-8' then '00000000-0000-4000-9718-000000000007'::uuid end
from public.stories where stories.slug like 'quick717-%' order by stories.id;
update public.stories set title_hidden_at = now() where slug = 'quick717-5';
update public.stories set hidden_in_countries = array['SE'] where slug = 'quick717-10';
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
values ('00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000008', 'story',
  '00000000-0000-4000-9717-000000000006', 'removed', 'A test');

/* ---------- 1. Words with two English spellings ---------- */

-- The older way: every pair tried on every text (S1-E18-19).
create function pg_temp.spellings_tried_one_by_one(folded_text text) returns text[] language plpgsql as $$
declare
  american_text text := folded_text;
  british_text text := folded_text;
  pair record;
  spellings text[] := array[folded_text];
begin
  for pair in select * from public.english_spelling_pairs() loop
    american_text := regexp_replace(american_text, '\m' || pair.british || '(?![dr])', pair.american, 'g');
    british_text := regexp_replace(british_text, '\m' || pair.american || '(?![drmu])', pair.british, 'g');
  end loop;
  if american_text <> folded_text then spellings := spellings || american_text; end if;
  if british_text <> folded_text then spellings := spellings || british_text; end if;
  return spellings;
end;
$$;
select is_empty($$
  select texts.name from (
    select public.search_fold(name_en) as name from public.genres
    union select public.search_fold(name) from public.tag_names
    union select british || 's' from public.english_spelling_pairs()
    union select 'a ' || american from public.english_spelling_pairs()
    union select unnest(array['programmer', 'centred', 'xcolour', '', 'gray grey', 'recolor'])) as texts
  where public.english_spellings(texts.name) is distinct from pg_temp.spellings_tried_one_by_one(texts.name)
$$, 'every genre, tag and British or American word has the spellings it had');

/* ---------- 2. A search finds the same stories ---------- */

select is_empty($$
  select terms.term, documents.story_id
  from unnest(array['quillwharf', 'color', 'short stories', 'the', 'fantasy long', '"horror short"',
                    'quillwharf -colour', 'două']) as terms (term)
  cross join public.story_search_documents as documents
  where (documents.document @@ public.search_match_query(terms.term))
    is distinct from (documents.document @@ public.search_query(terms.term))
$$, 'the query with each word form once matches the same stories');

-- The older way: the whole open list, kept where the words of any edition match.
create function pg_temp.search_agrees(term text) returns boolean language sql as $$
  with quick as (
    select story_id from public.listed_story_ids('search', term, null, null, null)
  ), one_by_one as (
    select open_list.story_id
    from public.listed_story_ids('popular', null, null, null, null) as open_list
    join public.stories as shown on shown.id = open_list.story_id
    where exists (
      select 1 from public.stories as editions
      join public.story_search_documents as documents on documents.story_id = editions.id
      where coalesce(editions.edition_of_story_id, editions.id) = coalesce(shown.edition_of_story_id, shown.id)
        and (documents.document @@ public.search_query(term)
             or documents.search_text like public.search_like_pattern(term)))
  )
  select not exists ((table quick except table one_by_one) union all (table one_by_one except table quick));
$$;
-- The numbers of our ten stories that a search finds for the reader who is signed in.
create function pg_temp.found(term text) returns integer[] language sql as $$
  select coalesce(array_agg(substr(stories.slug, 10)::integer order by substr(stories.slug, 10)::integer), '{}')
  from public.listed_story_ids('search', term, null, null, null) as listed
  join public.stories on stories.id = listed.story_id
  where stories.slug like 'quick717-%';
$$;

select pg_temp.sign_in(null);
select is(pg_temp.found('quillwharf'), array[7, 9], 'a visitor finds the story once, in one of its languages');
select is(pg_temp.found('două'), array[7], 'and by a word of its other language');
select is(pg_temp.found('quillwharf color'), array[9], 'and by the other English spelling');
select is(pg_temp.found('horror'), '{}'::integer[], 'a visitor finds no 18+ and no removed story');
select ok(pg_temp.search_agrees('quillwharf') and pg_temp.search_agrees('horror') and pg_temp.search_agrees('teacher'),
  'the older way finds the same for a visitor');
select pg_temp.sign_in('03');
select is(pg_temp.found('horror'), '{}'::integer[], 'a member of 14 finds no 18+ story either');
select ok(pg_temp.search_agrees('quillwharf') and pg_temp.search_agrees('horror') and pg_temp.search_agrees('teacher'),
  'the older way finds the same for a member of 14');
select pg_temp.sign_in('01');
select is(pg_temp.found('horror'), array[2], 'an adult finds the 18+ story, not the removed one');
select ok(pg_temp.search_agrees('quillwharf') and pg_temp.search_agrees('horror') and pg_temp.search_agrees('teacher'),
  'the older way finds the same for an adult');
select pg_temp.sign_in('07');
select is(pg_temp.found('quillwharf'), array[7], 'nobody finds the story of a writer they blocked');
select is(pg_temp.found('romance'), array[4], 'a writer finds their own private story');
select pg_temp.sign_in(null);
select is((select count(*)::integer from public.listed_story_ids('search', 'quillwharf', null, null, null, null,
    array['00000000-0000-4000-9717-000000000009', '00000000-0000-4000-9717-000000000001']::uuid[])), 1,
  'asked about some stories only, the search answers for those');
select is((select count(*)::integer from public.listed_story_ids('search', 'quillwharf', null, null, null,
    array['00000000-0000-4000-9717-000000000001', '00000000-0000-4000-9717-000000000002']::uuid[]) as listed
    join public.stories on stories.id = listed.story_id where stories.slug in ('quick717-1', 'quick717-2')), 1,
  'a story found by meaning joins, unless its rating hides it');

/* ---------- 3. A typed title ---------- */

-- Null means a title match: the words are not read as filters.
select is(public.understand_search('Fantasy short'), null, 'a title a visitor may see stays a title search');
select is(public.understand_search('  fantasy  SHORT '), null, 'whatever the capitals and spaces');
select isnt(public.understand_search('horror long'), null, 'an 18+ title says nothing about itself to a visitor');
select isnt(public.understand_search('romance long'), null, 'nor does a private one');
select isnt(public.understand_search('fantasy long'), null, 'nor a title that moderators hid');
select isnt(public.understand_search('horror short'), null, 'nor a removed story');
select pg_temp.sign_in('03');
select isnt(public.understand_search('horror long'), null, 'a member of 14 gets filters for the 18+ title');
select pg_temp.sign_in('01');
select is(public.understand_search('horror long'), null, 'an adult gets the title');
select is(public.understand_search('mystery short'), null, 'and a title of a writer nobody blocked');
select pg_temp.sign_in('07');
select isnt(public.understand_search('mystery short'), null, 'who blocked the writer gets filters');
select is(public.understand_search('romance long'), null, 'a writer gets their own private title');
select is(public.understand_search('horror fantasy') -> 'parts' -> 0 ->> 'value', 'horror', 'filters are read as before');

/* ---------- 4. Writers ---------- */

-- The older way: every story this reader may see, its writer's name compared, then counted.
create function pg_temp.writers_agree(term text) returns boolean language sql as $$
  with quick as (
    select writer ->> 'handle' as handle, (writer ->> 'story_count')::integer as story_count
    from jsonb_array_elements(public.search_writers(term, 60) -> 'writers') as writer
  ), one_by_one as (
    select profiles.handle, count(*)::integer as story_count
    from public.listed_story_ids('popular', null, null, null, null) as listed
    join public.stories on stories.id = listed.story_id
    join public.profiles on profiles.id = stories.user_id
    where not public.is_moderated_away('profile', profiles.id)
      and (public.search_fold(profiles.handle) like public.search_like_pattern(term)
        or public.search_fold(profiles.pen_name) like public.search_like_pattern(term)
        or public.search_name_is_close(public.search_fold(term), public.search_fold(profiles.handle))
        or public.search_name_is_close(public.search_fold(term), public.search_fold(profiles.pen_name)))
    group by profiles.handle
  )
  select not exists ((table quick except table one_by_one) union all (table one_by_one except table quick));
$$;
select pg_temp.sign_in(null);
select ok(pg_temp.writers_agree('teacher') and pg_temp.writers_agree('techer') and pg_temp.writers_agree('blocked')
  and pg_temp.writers_agree('er'), 'a visitor finds the writers of the older way, close spellings too');
select isnt(public.search_writers('teacher') ->> 'total', '0', 'and there are some');
select pg_temp.sign_in('03');
select ok(pg_temp.writers_agree('teacher') and pg_temp.writers_agree('blocked') and pg_temp.writers_agree('er'),
  'so does a member of 14');
select pg_temp.sign_in('01');
select ok(pg_temp.writers_agree('teacher') and pg_temp.writers_agree('blocked') and pg_temp.writers_agree('er'),
  'and an adult');
select pg_temp.sign_in('07');
select is(public.search_writers('blocked') ->> 'total', '0', 'a writer someone blocked is not found');
select pg_temp.sign_in(null);
select is(public.search_writers('nobody_here_717'), '{"total": 0, "writers": []}'::jsonb, 'a name nobody has finds nobody');
select is(public.search_writers('waiting') ->> 'total', '0', 'nor does the name of someone without a story to read');
select throws_ok($$select public.search_writers('teacher', 20, -1)$$, '22023', null, 'a page before the first is refused');

/* ---------- 5. Languages ---------- */

create function pg_temp.languages() returns text[] language sql as $$
  select array_agg(code) from public.story_languages_written_in() as code;
$$;
create function pg_temp.languages_agree() returns boolean language sql as $$
  select pg_temp.languages() = (select array_agg(distinct language_code order by language_code)
                                from public.readable_language_editions());
$$;
-- Before the job has kept a row for any of our stories.
select pg_temp.sign_in(null);
select ok(pg_temp.languages() @> array['cat', 'gle', 'isl', 'swa', 'xho', 'zul'],
  'a story published a moment ago brings its language, and so does its second language');
select ok(not pg_temp.languages() && array['mlt', 'eus', 'glg'], 'an 18+, a private or a removed one doesn''t, for a visitor');
select ok(pg_temp.languages_agree(), 'as the whole list says');
-- With the rows kept.
select public.refresh_story_row_entries();
select ok(pg_temp.languages_agree(), 'and with the rows kept for Home');
select pg_temp.sign_in('03');
select ok(pg_temp.languages_agree() and not pg_temp.languages() @> array['mlt'], 'the same for a member of 14');
select pg_temp.sign_in('01');
select ok(pg_temp.languages_agree() and pg_temp.languages() @> array['mlt'], 'an adult also gets the 18+ story''s language');
select pg_temp.sign_in('07');
select ok(pg_temp.languages_agree() and pg_temp.languages() @> array['eus'] and not pg_temp.languages() @> array['gle'],
  'a writer gets the language of their own private story, not that of a writer they blocked');
update public.profiles set country_code = 'SE' where handle = 'kid_14_ok';
select pg_temp.sign_in('03');
select ok(pg_temp.languages_agree() and not pg_temp.languages() @> array['xho'],
  'where the only story in a language is hidden, that language is left out');
-- A kept row is older than what moderators just did.
insert into public.moderated_items (user_id, moderated_by_user_id, item_type, item_id, state, note)
values ('00000000-0000-4000-8000-000000000007', '00000000-0000-4000-8000-000000000008', 'story',
  '00000000-0000-4000-9717-000000000001', 'removed', 'A test');
select pg_temp.sign_in(null);
select ok(pg_temp.languages_agree() and not pg_temp.languages() @> array['isl'],
  'a story removed since then takes its language along at once');

-- A long list of stories is tested another way than a short one, so both must give the same answer.
select set_eq(
  $$select story_id from public.listed_story_ids('popular', null, null, null, null, null,
      array(select stories.id from public.stories union all select gen_random_uuid() from generate_series(1, 250)))$$,
  $$select story_id from public.listed_story_ids('popular', null, null, null, null)$$,
  'a long list of named stories gives the same stories as the whole library');
select set_eq(
  $$select story_id from public.listed_story_ids('search', 'quillwharf', null, null, null,
      array(select gen_random_uuid() from generate_series(1, 250)))$$,
  $$select story_id from public.listed_story_ids('search', 'quillwharf', null, null, null)$$,
  'a search with a long list of matches gives the same stories as with a short one');

/* ---------- 6. For the server only ---------- */

select ok(not has_function_privilege('anon', 'public.search_query_parts(text)', 'execute')
  and not has_function_privilege('authenticated', 'public.search_query_parts(text)', 'execute')
  and not has_function_privilege('anon', 'public.search_match_query(text)', 'execute')
  and not has_function_privilege('authenticated', 'public.search_match_query(text)', 'execute'),
  'visitors and members can''t call the helpers');
select ok(has_function_privilege('anon', 'public.search_writers(text, integer, integer)', 'execute')
  and has_function_privilege('anon', 'public.understand_search(text)', 'execute')
  and has_function_privilege('anon', 'public.story_languages_written_in()', 'execute')
  and not has_function_privilege('anon', 'public.listed_story_ids(text, text, text, public.completion_status, text, uuid[], uuid[])', 'execute'),
  'and call the same questions as before');

select * from finish();
rollback;

-- Database tests for writing prompts by kind and topic (S1-E11-129).
-- What it proves:
-- - everybody may read the pages of the library; denied: no visitor or member writes a prompt, reads the
--   table, or calls the helpers that take any ID;
-- - the library has no page in a language without a prompt, and /prompts keeps its earlier page then;
-- - a page shows only prompts that are listed, started and translated into its language;
-- - a topic shows every prompt, and a kind the first 24;
-- - "Surprise me" keeps to the kind and the topic, and doesn't give the same prompt twice in a row;
-- - a prompt's page shows the stories a reader may see and counts them by what they are: no draft, no
--   private story; it asks search engines to list it only with such a story;
-- - a prompt that was taken out keeps its page while a story carries its tag, and starts no new story;
-- - the prompts of weeks and campaigns, their page and the writers' hub stay as they were;
-- - the sitemap names a page only in the languages that have a prompt there.
-- Test data: invented prompts and members. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(39);

create function pg_temp.become(persona_role text, member uuid default null) returns void language sql as $$
  select set_config('role', persona_role, true), set_config('request.jwt.claims',
    case when member is null then '' else json_build_object('sub', member, 'role', persona_role)::text end, true);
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
-- The numbers of the prompts in an answer, in its order.
create function pg_temp.numbers_in(answer jsonb) returns text language sql as $$
  select string_agg(listed.value ->> 'number', ' ' order by listed.place)
  from jsonb_array_elements(answer) with ordinality as listed (value, place);
$$;
-- One prompt of the library.
create function pg_temp.add_prompt(number integer, kind text, topic text, name text, first boolean default false)
returns void language sql as $$
  insert into public.writing_prompts (prompt_kind, starts_on, library_number, writing_kind, topic, is_first_view, tag_names, prompt_en)
  values ('library', public.romania_today(), number, kind, topic, first, jsonb_build_object('en', name), 'Words of ' || name);
$$;

-- Step 1: nothing is loaded yet.
delete from public.writing_prompts where prompt_kind = 'library';
select is(public.prompt_library_page('en'), null, 'without prompts the library has no page');
select is((select count(*)::integer from public.prompt_library_sitemap_paths()), 0, 'and no address for search engines');

-- Step 2: what the table takes.
select is(pg_temp.refusal($$insert into public.writing_prompts (prompt_kind, starts_on, prompt_en) values ('library', '2026-01-01', 'No number')$$),
  '23514', 'a prompt of the library has a number, a kind, a topic and a name');
select is(pg_temp.refusal($$insert into public.writing_prompts (prompt_kind, starts_on, prompt_en, topic) values ('weekly', '2020-01-06', 'A week', 'love')$$),
  '23514', 'the prompt of a week has none of them');

-- Step 3: 30 story prompts on fantasy, one on horror, two poems. Number 3 stands first, number 31 is in
-- Romanian too, and number 40 was taken out.
select pg_temp.add_prompt(number, 'story', 'fantasy', 'Dragon ' || number, number = 3) from generate_series(1, 30) as number;
select pg_temp.add_prompt(31, 'story', 'horror', 'Grandpa’s Café'), pg_temp.add_prompt(32, 'poem', 'short-poems', 'Fog'),
  pg_temp.add_prompt(33, 'poem', 'love', 'The letter'), pg_temp.add_prompt(40, 'story', 'fantasy', 'Taken out');
select is(pg_temp.refusal($$select pg_temp.add_prompt(33, 'poem', 'love', 'Twice')$$), '23505', 'a number belongs to one prompt');
update public.writing_prompts set tag_names = tag_names || '{"ro": "Cafeneaua bunicului"}', prompt_ro = 'Cuvinte' where library_number = 31;
-- A name without the words is no translation.
update public.writing_prompts set tag_names = tag_names || '{"ro": "Ceață"}' where library_number = 32;
update public.writing_prompts set is_listed = false where library_number = 40;
-- A prompt whose first day is tomorrow.
select pg_temp.add_prompt(41, 'play', 'work', 'Tomorrow');
update public.writing_prompts set starts_on = public.romania_today() + 1 where library_number = 41;

-- Step 4: what a visitor may do.
select pg_temp.become('anon');
select ok(public.prompt_library_page('en') is not null, 'allowed: a visitor reads the page with every kind');
select is(pg_temp.numbers_in(public.prompt_library_page('en') -> 'kinds' -> 'story'), '3 1 2 4 5',
  'a kind shows five prompts there, the one for the first view before the rest');
select is(public.prompt_library_page('en') -> 'kinds' -> 'play', null, 'a kind without a prompt that started is missing');
select is(public.prompt_library_topics('en') -> 'story', '{"fantasy": 30, "horror": 1}', 'the topics count what the pages show');
select is(pg_temp.numbers_in(public.prompt_library_page('ro') -> 'kinds' -> 'story'), '31', 'in Romanian only what is translated shows');
select is(public.prompt_library_page('ro') -> 'kinds' -> 'poem', null, 'a name without words is no translation');
select is(public.prompt_library_page('sv'), null, 'a language without prompts has no page');
select is(jsonb_array_length(public.prompt_library_list('en', 'story') -> 'prompts'), 24, 'a kind shows its first 24 prompts');
select is((public.prompt_library_list('en', 'story') ->> 'total')::integer, 31, 'and says how many there are');
select is(jsonb_array_length(public.prompt_library_list('en', 'story', 'fantasy') -> 'prompts'), 30, 'a topic shows every prompt');
select is(public.prompt_library_list('en', 'story', 'horror') -> 'languages', '["en", "ro"]', 'and the languages it is there in');
select is(public.prompt_library_list('en', 'poem', 'fantasy'), null, 'a topic of another kind has no page');
select is(public.prompt_library_list('ro', 'story', 'fantasy'), null, 'nor has a topic without a prompt in the language');
select is((select count(distinct public.random_library_prompt('en', 'poem', null, 32) ->> 'number')::integer
  from generate_series(1, 20)), 1, 'another prompt comes by chance, never the one that stands there');
select is(public.random_library_prompt('en', 'story', 'horror', 31) ->> 'number', '31', 'unless it is the only one');
select is(public.random_library_prompt('en', 'play'), null, 'nothing comes when nothing fits');
select is(public.library_prompt_page('ro', 31) -> 'prompt' ->> 'address', 'grandpas-cafe-31', 'the address is the English name and the number');
select is(public.library_prompt_page('ro', 31) -> 'prompt' ->> 'words', 'Cuvinte', 'a prompt shows in the language of the page');
select is(public.library_prompt_page('ro', 32) -> 'prompt' ->> 'words_language', 'en', 'or in English, and says so');
select is(public.library_prompt_page('en', 41), null, 'a prompt that didn’t start has no page');
select is(pg_temp.refusal($$select * from public.writing_prompts$$), '42501', 'denied: a visitor reads the table');
select is(pg_temp.refusal($$select public.library_prompt_cards('{}', 'en')$$), '42501', 'denied: a visitor calls the helper that takes any ID');
select is(pg_temp.refusal($$select public.started_prompts('en', false)$$), '42501', 'denied: a visitor calls the helper of the earlier prompts');

-- Step 5: a member writes from a prompt: a public story, a poem that stays private and a draft.
select pg_temp.become('postgres');
update public.profiles set birth_date = make_date(birth_year, 1, 1) where id = '00000000-0000-4000-8000-000000000001';
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, visibility,
  first_published_at, writing_prompt_id)
select made.id::uuid, '00000000-0000-4000-8000-000000000001', made.slug, made.slug, 'all_ages', 'en',
  (select id from public.categories where slug = made.category), made.visibility::public.story_visibility,
  made.published_at, (select id from public.writing_prompts where library_number = made.number)
from (values
  ('00000000-0000-4000-9754-00000000000a', 'one-qa754', 'fiction', 'public', now() - interval '3 days', 1),
  ('00000000-0000-4000-9754-00000000000b', 'two-qa754', 'poetry', 'public', now() - interval '2 days', 1),
  ('00000000-0000-4000-9754-00000000000c', 'hidden-qa754', 'poetry', 'private', now() - interval '1 day', 1),
  ('00000000-0000-4000-9754-00000000000d', 'draft-qa754', 'fiction', 'public', null, 1),
  ('00000000-0000-4000-9754-00000000000e', 'old-qa754', 'fiction', 'public', now() - interval '4 days', 40),
  ('00000000-0000-4000-9754-00000000000f', 'free-qa754', 'fiction', 'public', null, null)
) as made (id, slug, category, visibility, published_at, number);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q754' || right(stories.id::text, 1) || 'aa1', 1,
  'One', 'x', 1, 'published', 'One', 'Text.', 1, stories.first_published_at
from public.stories where stories.slug like '%-qa754' and stories.first_published_at is not null;

select pg_temp.become('anon');
select is(public.library_prompt_page('en', 1) ->> 'total', '2', 'a prompt counts the stories a visitor may see, no draft and no private one');
select is(public.library_prompt_page('en', 1) -> 'stories' -> 0 ->> 'title', 'two-qa754', 'the newest stands first');
select is(public.library_prompt_page('en', 1) -> 'prompt' -> 'written', '{"story": 1, "poem": 1, "play": 0, "other": 0}',
  'the card says what people wrote');
select is(array[public.library_prompt_page('en', 1) -> 'is_worth_listing', public.library_prompt_page('en', 2) -> 'is_worth_listing'],
  array['true', 'false']::jsonb[], 'search engines may list a prompt once a visitor can see a story from it');
select is(array[public.library_prompt_page('en', 40) -> 'is_listed', public.library_prompt_page('en', 40) -> 'total'],
  array['false', '1']::jsonb[], 'a prompt that was taken out keeps its page for its story');
select is(public.get_story_page('one-qa754') #>> '{writing_prompt,address}', 'dragon-1-1', 'the tag on a story leads to the prompt');

-- Step 6: a writer starts a story from a prompt of the library.
select pg_temp.become('authenticated', '00000000-0000-4000-8000-000000000001');
select is((select row(is_current, ends_on, prompt_kind, tag_name)::text from public.hub_writing_prompts('en',
    (select (public.random_library_prompt('en', 'story', 'horror') ->> 'prompt_id')::uuid))
  where prompt_kind = 'library'), '(t,,library,"Grandpa’s Café")', 'the hub shows the prompt a link asks for, without a last day');
select is(public.start_story_from_prompt('free-qa754', (public.library_prompt_page('en', 40) -> 'prompt' ->> 'prompt_id')::uuid),
  false, 'denied: a prompt that was taken out starts no story');
select is(public.start_story_from_prompt('free-qa754', (public.random_library_prompt('en', 'story', 'horror') ->> 'prompt_id')::uuid),
  true, 'allowed: a writer starts a story from a prompt of the library');

-- Step 7: the page of the earlier prompts, and the sitemap.
select is((select count(*)::integer from jsonb_array_elements(public.prompts_page('en')) as listed
  where listed ->> 'prompt_kind' = 'library'), 0, 'the page of earlier prompts has no prompt of the library');
select pg_temp.become('postgres');
select results_eq(
  $$select path from public.prompt_library_sitemap_paths() order by path collate "C"$$,
  array['/prompts/dragon-1-1', '/prompts/poems', '/prompts/poems/love', '/prompts/poems/short-poems', '/prompts/stories',
    '/prompts/stories/fantasy', '/prompts/stories/horror', '/ro/prompts/stories', '/ro/prompts/stories/horror'],
  'the sitemap has each page in the languages that have a prompt there, and a prompt with a story');

select * from finish();
rollback;

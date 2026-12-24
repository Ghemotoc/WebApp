-- Database tests for the page of every writing prompt, /prompts (S1-E11-107).
-- What it proves:
-- - visitors and members may read prompts_page(); nobody can call the helpers behind it directly;
-- - the order: this week's prompt, the campaign that runs today, then the earlier ones, newest first;
-- - denied: a prompt that hasn't started, or that staff deleted, is never in the answer;
-- - each prompt has its own stories, newest first, at most 20 cards, with the number of them all;
-- - denied, for a visitor or a member: a draft, a story above the reader's rating, removed by staff,
--   across a block, or hidden in the reader's country; a story in two languages is there once;
-- - the words are in the reader's language, or in English when it has none;
-- - the campaign's page is named only while it is open;
-- - the sitemap lists the page only once a prompt has started.
-- Personas: adult_writer (…01), teen_17 (…02), moderator (…10). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(29);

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
-- The prompts' words, in the page's order.
create function pg_temp.prompts_in(wanted_language text) returns text language sql as $$
  select coalesce(string_agg(prompt.value ->> 'words', ' | ' order by prompt.place), 'none')
  from jsonb_array_elements(public.prompts_page(wanted_language)) with ordinality as prompt (value, place);
$$;
-- One prompt of the page, by its words in English.
create function pg_temp.prompt_named(english_words text) returns jsonb language sql as $$
  select prompt.value from jsonb_array_elements(public.prompts_page('en')) as prompt (value)
  where prompt.value ->> 'words' = english_words;
$$;
-- The titles in a prompt's row, in order.
create function pg_temp.row_of(english_words text) returns text language sql as $$
  select coalesce(string_agg(card.value ->> 'title', ', ' order by card.place), 'none')
  from jsonb_array_elements(pg_temp.prompt_named(english_words) -> 'stories')
    with ordinality as card (value, place);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The teen persona is active only once the March flags are off.
update public.feature_flags set is_enabled = false where key in ('adults_only', 'parental_consent');
update public.profiles set birth_date = make_date(birth_year, 1, 1)
where id = '00000000-0000-4000-8000-000000000001';

-- The loaded prompts step aside, so that the start days below are free on every date.
update public.writing_prompts set deleted_at = now() where deleted_at is null;

/* ---------- 1. Before the first prompt ---------- */

select pg_temp.sign_out();
select is(public.prompts_page('en'), '[]'::jsonb, 'before the first prompt the page is empty');
select pg_temp.be_postgres();
select ok(not exists (select 1 from public.sitemap_entries() where path = '/prompts'),
  'denied: the sitemap doesn''t list an empty page');

insert into public.writing_prompts (id, prompt_ro, prompt_en, other_words, starts_on, tag_names) values
  ('00000000-0000-4000-9689-0000000000a1', 'Un tren.', 'A train.', '{"sv": "Ett tåg."}',
   public.romania_today() - 2, '{"en": "The train", "ro": "Trenul"}'),
  ('00000000-0000-4000-9689-0000000000a2', 'O scrisoare.', 'A letter.', '{}', public.romania_today() - 9, '{}'),
  ('00000000-0000-4000-9689-0000000000a3', 'O ușă.', 'A door.', '{}', public.romania_today() - 16, '{}'),
  ('00000000-0000-4000-9689-0000000000a4', 'Mâine.', 'Tomorrow.', '{}', public.romania_today() + 1, '{}');
insert into public.writing_prompts (id, prompt_ro, prompt_en, prompt_kind, starts_on, ends_on, campaign_slug) values
  ('00000000-0000-4000-9689-0000000000a5', 'Un vrăjitor.', 'A wizard.', 'campaign',
   public.romania_today() - 20, public.romania_today() + 20, 'about');

/* ---------- 2. Who may ask, and the order ---------- */

select pg_temp.sign_out();
select is(pg_temp.prompts_in('en'), 'A train. | A wizard. | A letter. | A door.',
  'allowed: a visitor sees this week''s prompt, the campaign, then the earlier ones; none that hasn''t started');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.prompts_in('en'), 'A train. | A wizard. | A letter. | A door.', 'allowed: so does a member');
select is(pg_temp.refusal($$ select * from public.stories_by_prompt('{}') $$), '42501',
  'denied: nobody calls the shared check directly');
select is(pg_temp.refusal($$ select public.open_campaign_slug('about') $$), '42501',
  'denied: nor the rule for the campaign''s page');
select is(pg_temp.prompts_in('sv'), 'Ett tåg. | A wizard. | A letter. | A door.',
  'the words are in the reader''s language, or in English when it has none');
select is(pg_temp.prompts_in('ro'), 'Un tren. | Un vrăjitor. | O scrisoare. | O ușă.', 'Romanian reads Romanian');
select is(pg_temp.prompts_in(null), 'A train. | A wizard. | A letter. | A door.', 'no language reads English');
select is(pg_temp.prompt_named('A train.') - 'stories',
  jsonb_build_object('prompt_id', '00000000-0000-4000-9689-0000000000a1', 'prompt_kind', 'weekly',
    'words', 'A train.', 'words_language', 'en', 'tag_name', 'The train',
    'starts_on', public.romania_today() - 2, 'ends_on', public.romania_today() + 4,
    'is_current', true, 'campaign_slug', null, 'total', 0),
  'a prompt has its short name and its seven days; without a story its number is 0');
select is(pg_temp.prompt_named('A letter.') ->> 'is_current', 'false', 'an earlier prompt no longer runs');
select is(pg_temp.prompt_named('A wizard.') ->> 'campaign_slug', 'about',
  'allowed: the campaign names its page while the page is open');
select pg_temp.be_postgres();
update public.landing_pages set archived_at = now() where slug = 'about';
select pg_temp.sign_out();
select is(pg_temp.prompt_named('A wizard.') ->> 'campaign_slug', null,
  'denied: an archived page is not named');
select pg_temp.be_postgres();
select is((select changed_on from public.sitemap_entries() where path = '/prompts'),
  public.romania_today() - 2, 'the sitemap lists the page, dated by its newest prompt');

/* ---------- 3. The stories ---------- */

-- Two stories and an adult one from the train, one from the letter, one draft from the train.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id,
  first_published_at, writing_prompt_id)
select ids.id, '00000000-0000-4000-8000-000000000001', ids.title, ids.slug, ids.rating::public.story_rating,
  'en', (select id from public.categories where slug = 'fiction'), ids.published_at, ids.prompt_id
from (values
  ('00000000-0000-4000-9689-00000000000a'::uuid, 'One', 'one-qa689', 'all_ages', now() - interval '5 hours', '00000000-0000-4000-9689-0000000000a1'::uuid),
  ('00000000-0000-4000-9689-00000000000b'::uuid, 'Two', 'two-qa689', 'all_ages', now() - interval '2 hours', '00000000-0000-4000-9689-0000000000a1'::uuid),
  ('00000000-0000-4000-9689-00000000000c'::uuid, 'Adult', 'adult-qa689', '18_plus', now() - interval '3 hours', '00000000-0000-4000-9689-0000000000a1'::uuid),
  ('00000000-0000-4000-9689-00000000000d'::uuid, 'Letter', 'letter-qa689', 'all_ages', now() - interval '3 days', '00000000-0000-4000-9689-0000000000a2'::uuid),
  ('00000000-0000-4000-9689-00000000000e'::uuid, 'Draft', 'draft-qa689', 'all_ages', null, '00000000-0000-4000-9689-0000000000a1'::uuid)
) as ids (id, title, slug, rating, published_at, prompt_id);
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q689' || right(stories.id::text, 1) || 'aa1', 1,
  'One', 'x', 1, 'published', 'One', 'Text.', 1, stories.first_published_at
from public.stories where stories.slug like '%-qa689' and stories.slug <> 'draft-qa689';

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.row_of('A train.'), 'Two, Adult, One',
  'allowed: an adult sees every published story of the prompt, newest first, and no draft');
select is(pg_temp.row_of('A letter.'), 'Letter', 'each prompt has its own stories');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('A train.'), 'Two, One', 'denied: a reader under 18 doesn''t see the 18+ story');
select is(pg_temp.prompt_named('A train.') ->> 'total', '2', 'and the number leaves it out');
select pg_temp.sign_out();
select is(pg_temp.row_of('A train.'),
  (select string_agg(card.value ->> 'title', ', ' order by card.place)
   from jsonb_array_elements(public.browse_stories('new', sort_order => 'newest', page_size => 60) -> 'stories')
     with ordinality as card (value, place)
   where card.value ->> 'slug' in ('one-qa689', 'two-qa689', 'adult-qa689', 'draft-qa689')),
  'a visitor sees exactly the ones the public lists show a visitor');

-- Hidden by staff, then put back.
select pg_temp.be_postgres();
insert into public.moderated_items (id, user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-9689-0000000000b1', '00000000-0000-4000-8000-000000000001', 'story',
  '00000000-0000-4000-9689-00000000000b', 'hidden', '00000000-0000-4000-8000-000000000010', 'S1-E11-107 test.');
select pg_temp.sign_out();
select doesnt_match(pg_temp.row_of('A train.'), 'Two', 'denied: a story staff hid is not on the page');
select pg_temp.be_postgres();
delete from public.moderated_items where id = '00000000-0000-4000-9689-0000000000b1';
select pg_temp.sign_out();
select matches(pg_temp.row_of('A train.'), 'Two', 'allowed: put back, it returns');

-- Hidden in the reader's country.
select pg_temp.be_postgres();
update public.profiles set country_code = 'SE' where id = '00000000-0000-4000-8000-000000000002';
update public.stories set hidden_in_countries = '{SE}' where slug = 'two-qa689';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('A train.'), 'One', 'denied: nor one hidden in the reader''s country');
select pg_temp.be_postgres();
update public.stories set hidden_in_countries = '{}' where slug = 'two-qa689';

-- A block.
insert into public.blocks (user_id, blocked_user_id)
values ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000001');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('A train.'), 'none', 'denied: across a block nobody sees the other''s stories');
select pg_temp.be_postgres();
delete from public.blocks where user_id = '00000000-0000-4000-8000-000000000002';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.row_of('A train.'), 'Two, One', 'allowed: without the block they do');

-- "One" also in Romanian: a story in two languages is one story, under the first one's prompt.
select pg_temp.be_postgres();
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id,
  first_published_at, edition_of_story_id)
values ('00000000-0000-4000-9689-000000000010', '00000000-0000-4000-8000-000000000001', 'Unu', 'unu-qa689',
  'all_ages', 'ro', (select id from public.categories where slug = 'fiction'), now() - interval '1 hour',
  '00000000-0000-4000-9689-00000000000a');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at, translation_of_chapter_id)
values ('00000000-0000-4000-9689-000000000010', '00000000-0000-4000-8000-000000000001', 'q689gaa1', 1,
  'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now() - interval '1 hour',
  (select id from public.chapters where code = 'q689aaa1'));
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.prompt_named('A train.') ->> 'total', '2', 'a story in two languages counts once');

-- Twenty-one more stories from the oldest prompt: 20 cards, and the number says 21.
select pg_temp.be_postgres();
insert into public.stories (user_id, title, slug, rating, language_code, category_id, first_published_at,
  writing_prompt_id)
select '00000000-0000-4000-8000-000000000001', 'Door ' || place, 'door-' || place || '-qa689', 'all_ages', 'en',
  (select id from public.categories where slug = 'fiction'), now() - make_interval(hours => place),
  '00000000-0000-4000-9689-0000000000a3'
from generate_series(1, 21) as place;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q68d' || lpad(row_number() over (order by stories.slug)::text, 4, '0'), 1,
  'One', 'x', 1, 'published', 'One', 'Text.', 1, stories.first_published_at
from public.stories where stories.slug like 'door-%-qa689';
select pg_temp.sign_out();
select is(jsonb_array_length(pg_temp.prompt_named('A door.') -> 'stories'), 20, 'a row has at most 20 cards');
select is(pg_temp.prompt_named('A door.') ->> 'total', '21', 'and the number counts them all');
select is(pg_temp.prompt_named('A door.') #>> '{stories,0,title}', 'Door 1', 'the newest comes first');

-- A prompt staff deleted leaves the page.
select pg_temp.be_postgres();
update public.writing_prompts set deleted_at = now() where id = '00000000-0000-4000-9689-0000000000a2';
select pg_temp.sign_out();
select is(pg_temp.prompts_in('en'), 'A train. | A wizard. | A door.', 'denied: a deleted prompt leaves the page');

select * from finish();
rollback;

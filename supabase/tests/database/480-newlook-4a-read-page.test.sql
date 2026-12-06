-- Database tests for the Read page's database part (NEWLOOK-4a; board A04 of the website new look).
-- What it proves:
-- - rising_writers() cards carry the writer's headline, how many stories this reader may read and
--   the public follower total; a visitor counts no 18+ story, an adult does; an empty headline
--   reads as none; still no user ID;
-- - writers_to_follow_now() cards (through suggested_writer_card()) carry the same three fields;
-- - writer_card_extras() is internal: neither visitors nor members may call it;
-- - every story list's cards carry the reads total, not only a search's;
-- - discover_shelves runs in board A04's order.
-- No new table or policy.
-- Personas: adult_writer (…01), teen_17 (…02), teacher (…07), admin (…09). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(13);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
-- teacher's card in New and rising writers, for whoever is signed in.
create function pg_temp.rising_card() returns jsonb language sql as $$
  select writer from jsonb_array_elements(public.rising_writers()) as writers (writer)
  where writer ->> 'handle' = 'teacher';
$$;
-- teacher's card in Writers to follow this week, for whoever is signed in.
create function pg_temp.follow_card() returns jsonb language sql as $$
  select card from jsonb_array_elements(public.writers_to_follow_now() -> 'writers') as cards (card)
  where card ->> 'handle' = 'teacher';
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

-- teacher gets two new public stories with a chapter out: one for everyone and one 18+. The seed
-- has no chapters, so these are teacher's only stories anyone may find.
insert into public.stories (id, user_id, title, slug, rating, language_code, category_id, first_published_at)
values
  ('00000000-0000-4000-9480-00000000000a', '00000000-0000-4000-8000-000000000007', 'Read A',
   'read-a-qa480', 'all_ages', 'ro', (select id from public.categories where slug = 'fiction'), now() - interval '5 days'),
  ('00000000-0000-4000-9480-00000000000b', '00000000-0000-4000-8000-000000000007', 'Read B',
   'read-b-qa480', '18_plus', 'ro', (select id from public.categories where slug = 'fiction'), now() - interval '5 days');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'q480' || right(stories.id::text, 1) || 'aa1', 1,
  'Unu', 'x', 1, 'published', 'Unu', 'Text.', 1, now() - interval '1 day'
from public.stories where stories.slug like 'read-%-qa480';
update public.stories set last_chapter_published_at = now() - interval '1 day'
where slug like 'read-%-qa480';

-- teacher's own line under the name (C04), and exactly two followers.
update public.profiles set headline = 'Scriu despre mare' where id = '00000000-0000-4000-8000-000000000007';
alter table public.follows_users disable trigger user;
delete from public.follows_users where followed_user_id = '00000000-0000-4000-8000-000000000007';
insert into public.follows_users (user_id, followed_user_id)
values ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007'),
       ('00000000-0000-4000-8000-000000000002', '00000000-0000-4000-8000-000000000007');
alter table public.follows_users enable trigger user;

/* ---------- 1. New and rising writers ---------- */

select pg_temp.sign_out();
select is(pg_temp.rising_card() ->> 'headline', 'Scriu despre mare',
  'a visitor sees the writer''s headline on the rising card');
select is((pg_temp.rising_card() ->> 'follower_count')::integer, 2,
  'and the public follower total');
select is((pg_temp.rising_card() ->> 'story_count')::integer, 1,
  'a visitor counts only the story they may read, never the 18+ one');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((pg_temp.rising_card() ->> 'story_count')::integer, 2,
  'an adult counts both stories');
select ok(public.rising_writers()::text not like '%00000000-0000-4000-8000-%',
  'the rising cards still carry no user ID');

reset role;
update public.profiles set headline = '' where id = '00000000-0000-4000-8000-000000000007';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select ok(pg_temp.rising_card() -> 'headline' = 'null'::jsonb,
  'an empty headline reads as none, so the card falls back to the category line');

/* ---------- 2. Writers to follow this week ---------- */

reset role;
update public.profiles set headline = 'Scriu despre mare' where id = '00000000-0000-4000-8000-000000000007';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_set_writer_follow_picks(array['teacher'], 'Week 49');
select pg_temp.sign_out();
select is(pg_temp.follow_card() ->> 'headline', 'Scriu despre mare',
  'a visitor sees the headline in Writers to follow this week');
select is((pg_temp.follow_card() ->> 'follower_count')::integer, 2,
  'with the follower total');
select is((pg_temp.follow_card() ->> 'story_count')::integer, 1,
  'and the stories the visitor may read');

/* ---------- 3. writer_card_extras() is internal ---------- */

select ok(not has_function_privilege('anon', 'public.writer_card_extras(uuid)', 'execute')
          and not has_function_privilege('authenticated', 'public.writer_card_extras(uuid)', 'execute'),
  'visitors and members can''t call writer_card_extras() themselves');

/* ---------- 4. Reads on every list ---------- */

select pg_temp.sign_out();
select is((select card ->> 'reads' from jsonb_array_elements(public.browse_stories('new') -> 'stories') as cards (card)
           where card ->> 'slug' = 'read-a-qa480'), '0',
  'a card in the New list carries its reads total');
select ok(not exists (select 1 from jsonb_array_elements(public.browse_stories('new') -> 'stories') as cards (card)
                      where not card ? 'reads'),
  'every card of a list that isn''t a search carries it');

/* ---------- 5. Board A04's row order ---------- */

-- Back to the test's own role: the settings table is read by staff only.
reset role;

select is((select value from public.settings where key = 'discover_shelves'),
  '["following", "popular", "classics", "writers", "categories"]'::jsonb,
  'Read''s rows run Following, Popular, Classics, New and rising writers, then the categories');

select * from finish();
rollback;

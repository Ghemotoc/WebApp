-- Database tests for the link preview cards (NEWLOOK-13b; boards P02, P03, P07; Robert, 11 Dec
-- 2026, 07:01 UTC: "Supabase, on each change"; CLAUDE.md rule 1).
-- What it proves:
-- - policy link_cards_select_staff: website staff read the cards (allowed); a member reads none
--   and a visitor is refused (denied);
-- - publishing a story gives it and its writer a card, due for drawing;
-- - link_card_worker_claim() hands the worker what the card may show, and link_card_worker_save()
--   points the card at its file; get_link_preview() then carries it;
-- - a file drawn from details that changed meanwhile comes back unused; a bad file name is refused;
-- - a chapter published makes the card due again; a claim with nothing changed draws nothing;
-- - a story moderators hid loses its card at once (its file is withdrawn for deletion);
-- - a card whose letters the fonts lack is kept without a file;
-- - the job sends nothing while a batch is running;
-- - a writer's card only for an adult whose profile is open to everyone, with no fast numbers;
-- - the sweep deletes a card file nothing shows, and keeps a replaced one for 30 days;
-- - an automatic cover's card takes the automatic design's colour, worked out from the ID exactly
--   as the site does (the same fixed IDs as src/components/covers/automaticCoverColour.test.ts);
-- - an Adult story's cover is plain only with sexual content or nudity (Robert, 11 Dec 2026);
-- - only the service role calls the worker's functions; the job does nothing without its secrets.
begin;

create extension if not exists pgtap with schema extensions;

select plan(36);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

-- adult_writer's All ages "Stația meteo" (slug statia-meteo-seed01) and its card's ID.
create temporary table answers (step text primary key, value jsonb);
grant all on answers to service_role;
-- Security definer: the test reads the card's ID while acting as service_role too, and that role
-- may only call the link card functions, not read the table (as in production).
create function pg_temp.story_card() returns uuid language sql security definer as $$
  select id from public.link_cards
  where subject_kind = 'story' and subject_id = '00000000-0000-4000-9000-000000000001';
$$;
create function pg_temp.answer(step_name text) returns jsonb language sql as $$
  select value from answers where step = step_name;
$$;
-- The story card's entry in a claim's due list (the writer's card may be due beside it).
create function pg_temp.story_due(step_name text) returns jsonb language sql as $$
  select entry from jsonb_array_elements((select value from answers where step = step_name) -> 'due') as entry
  where entry ->> 'card_id' = pg_temp.story_card()::text;
$$;

/* ---------- 1. Publishing makes cards ---------- */

delete from public.link_cards
where subject_id in ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001');
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'cardsa01', 1,
  'Unu', 'x', 3, 'published', 'Unu', 'Un capitol scurt.', 3, now());
update public.stories set first_published_at = now(), blurb = 'O stație meteo pe munte.',
  visibility = 'public', rating = 'all_ages', class_only = false
where id = '00000000-0000-4000-9000-000000000001';
update public.profiles set profile_visible_to = 'everyone' where id = '00000000-0000-4000-8000-000000000001';

select ok((select stale from public.link_cards where id = pg_temp.story_card()),
  'publishing a story gives it a card, due for drawing');
select ok(exists (select 1 from public.link_cards
                  where subject_kind = 'writer' and subject_id = '00000000-0000-4000-8000-000000000001'),
  'and gives its writer a card');

-- Only this story's card is due for the rest of the test.
update public.link_cards set stale = false where id <> pg_temp.story_card();

/* ---------- 2. Who reads the table ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select ok((select count(*) from public.link_cards) > 0,
  'allowed: link_cards_select_staff: an admin with the website area reads the cards');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.link_cards), 0,
  'denied: link_cards_select_staff: a member reads none, not even their own card');
select pg_temp.sign_out();
select throws_ok($$ select count(*) from public.link_cards $$, '42501', null,
  'denied: link_cards_select_staff: a visitor is refused the table');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.link_card_worker_claim(5) $$, '42501', null,
  'a member can''t claim cards');
select throws_ok($$ select public.link_card_worker_save('[]'::jsonb) $$, '42501', null,
  'or save them');
reset role;

/* ---------- 3. Claim and save ---------- */

set local role service_role;
insert into answers values ('claim1', public.link_card_worker_claim(50));
reset role;

select is(jsonb_array_length(pg_temp.answer('claim1') -> 'due'), 1, 'the worker gets the one due card');
select is(pg_temp.story_due('claim1') #>> '{details,kind}', 'story', 'as a story card');
select is(pg_temp.story_due('claim1') #>> '{details,language}', 'ro', 'in the story''s language');
select is(pg_temp.story_due('claim1') #>> '{details,chapter_count}', '1', 'with its published chapters');
select ok(pg_temp.story_due('claim1') -> 'details' ? 'blurb'
          and not (pg_temp.story_due('claim1') -> 'details' ? 'user_id'),
  'with the blurb and never the user ID');
select ok((select claimed_at is not null from public.link_cards where id = pg_temp.story_card()),
  'the card is claimed so a second run doesn''t draw it twice');

set local role service_role;
insert into answers values ('save1', public.link_card_worker_save(jsonb_build_array(jsonb_build_object(
  'card_id', pg_temp.story_card(), 'version', pg_temp.story_due('claim1') ->> 'version',
  'file_path', 'aaaaaaaa-1111-4000-8000-000000000001.png', 'alt_text', 'Stația meteo de Lia Scrie.'))));
reset role;

select is((pg_temp.answer('save1') ->> 'saved')::integer, 1, 'the drawn file is saved');
select is(public.get_link_preview('statia-meteo-seed01') -> 'card',
  '{"path": "aaaaaaaa-1111-4000-8000-000000000001.png", "alt": "Stația meteo de Lia Scrie."}'::jsonb,
  'and the story''s link preview carries the card and its alt text');

set local role service_role;
select throws_ok($$ select public.link_card_worker_save(jsonb_build_array(jsonb_build_object(
  'card_id', pg_temp.story_card(), 'version', 'x', 'file_path', '../covers/x.png', 'alt_text', 'A'))) $$,
  '22023', null, 'a file name that isn''t a new random name is refused');
select is(public.link_card_worker_save(jsonb_build_array(jsonb_build_object(
  'card_id', pg_temp.story_card(), 'version', 'an older version',
  'file_path', 'aaaaaaaa-1111-4000-8000-000000000002.png', 'alt_text', 'Old.'))) -> 'unused',
  '["aaaaaaaa-1111-4000-8000-000000000002.png"]'::jsonb,
  'a file drawn from details that changed meanwhile comes back unused');
reset role;

/* ---------- 4. Changes make the card due again ---------- */

update public.stories set updated_at = now() where id = '00000000-0000-4000-9000-000000000001';
set local role service_role;
insert into answers values ('claim2', public.link_card_worker_claim(50));
reset role;
select is(pg_temp.story_due('claim2'), null,
  'a change that leaves the card''s details as they were draws nothing');
select ok(not (select stale from public.link_cards where id = pg_temp.story_card()), 'and the card is done');

insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'cardsb02', 2,
  'Doi', 'x', 3, 'published', 'Doi', 'Alt capitol.', 3, now());
select ok((select stale from public.link_cards where id = pg_temp.story_card()),
  'a new published chapter makes the card due again');

set local role service_role;
insert into answers values ('claim3', public.link_card_worker_claim(50));
insert into answers values ('save3', public.link_card_worker_save(jsonb_build_array(jsonb_build_object(
  'card_id', pg_temp.story_card(), 'version', pg_temp.story_due('claim3') ->> 'version',
  'file_path', 'aaaaaaaa-1111-4000-8000-000000000003.png', 'alt_text', 'Stația meteo de Lia Scrie.'))));
reset role;
select is((select array[file_path, previous_file_path] from public.link_cards where id = pg_temp.story_card()),
  array['aaaaaaaa-1111-4000-8000-000000000003.png', 'aaaaaaaa-1111-4000-8000-000000000001.png'],
  'the new file replaces the old, which is kept for apps that cached it');

/* ---------- 5. The sweep ---------- */

insert into storage.objects (bucket_id, name, created_at) values
  ('link-cards', 'aaaaaaaa-1111-4000-8000-000000000001.png', now() - interval '2 days'),
  ('link-cards', 'aaaaaaaa-1111-4000-8000-000000000002.png', now() - interval '2 days'),
  ('link-cards', 'aaaaaaaa-1111-4000-8000-000000000003.png', now() - interval '2 days');
select results_eq(
  $$ select name from public.storage_files_to_sweep(1000) where bucket_id = 'link-cards'
     and name like 'aaaaaaaa-1111-%' order by name $$,
  $$ values ('aaaaaaaa-1111-4000-8000-000000000002.png'::text) $$,
  'the sweep deletes the unused drawing, keeps the current card and the one replaced today');
update public.link_cards set replaced_at = now() - interval '31 days' where id = pg_temp.story_card();
select results_eq(
  $$ select name from public.storage_files_to_sweep(1000) where bucket_id = 'link-cards'
     and name like 'aaaaaaaa-1111-%' order by name $$,
  $$ values ('aaaaaaaa-1111-4000-8000-000000000001.png'::text), ('aaaaaaaa-1111-4000-8000-000000000002.png') $$,
  'and the replaced one after 30 days');

/* ---------- 6. Withdrawn and undrawable cards ---------- */

insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
values ('00000000-0000-4000-8000-000000000001', 'story', '00000000-0000-4000-9000-000000000001', 'hidden',
  '00000000-0000-4000-8000-000000000010', 'Card test.');
set local role service_role;
-- S1-E18-61: the worker said that the drawing it deleted before is gone; until then each claim names it.
select public.link_card_worker_files_deleted(array['aaaaaaaa-1111-4000-8000-000000000002.png']);
insert into answers values ('claim4', public.link_card_worker_claim(50));
reset role;
select is(pg_temp.answer('claim4') -> 'withdrawn', '["aaaaaaaa-1111-4000-8000-000000000003.png"]'::jsonb,
  'a story moderators hid loses its card: its file is withdrawn for deletion at once');
select is((select file_path from public.link_cards where id = pg_temp.story_card()), null,
  'and the card points at no file');

delete from public.moderated_items where item_id = '00000000-0000-4000-9000-000000000001' and note = 'Card test.';
set local role service_role;
insert into answers values ('claim5', public.link_card_worker_claim(50));
insert into answers values ('save5', public.link_card_worker_save(jsonb_build_array(jsonb_build_object(
  'card_id', pg_temp.story_card(), 'version', pg_temp.story_due('claim5') ->> 'version', 'undrawable', true))));
reset role;
select ok((select file_path is null and drawn_version is not null and not stale
           from public.link_cards where id = pg_temp.story_card()),
  'a card whose letters the fonts lack is kept without a file, and isn''t tried again');
select is(public.get_link_preview('statia-meteo-seed01') -> 'card', 'null'::jsonb,
  'so the link preview keeps the colour square');

/* ---------- 7. Writer cards ---------- */

select ok((select details ->> 'kind' = 'writer'
                  and not (details ?| array['likes', 'reads', 'followers', 'user_id'])
           from (select public.link_card_writer_details('00000000-0000-4000-8000-000000000001') as details) as card),
  'an adult''s open profile gets a writer card, with no fast-moving numbers and no user ID');
select is(public.link_card_writer_details('00000000-0000-4000-8000-000000000002'), null,
  'a member under 18 never gets a writer card');

/* ---------- 8. Automatic cover colours ---------- */

-- The same IDs and colours as src/components/covers/automaticCoverColour.test.ts: if the app's
-- automatic covers change, both tests point at automatic_cover_background().
select is((select array_agg(public.automatic_cover_background(fixed.id::uuid) order by fixed.position)
           from (values (1, '00000000-0000-4000-8000-000000000001'), (2, 'a4980000-0000-4000-8000-000000000001'),
                        (3, 'ffffffff-ffff-4fff-bfff-ffffffffffff'), (4, '12345678-90ab-4cde-8f01-234567890abc'),
                        (5, '9b2e7c1d-4a5f-4e6b-8c7d-0e1f2a3b4c5d')) as fixed (position, id)),
  array['ink', 'pink', 'sky', 'pink', 'sky'],
  'an automatic cover''s colour comes from the story ID exactly as the site works it out');
update public.stories set cover_kind = 'automatic', cover_design = null, cover_background = null,
  cover_accent = null, cover_tall_path = null, cover_square_path = null
where id = '00000000-0000-4000-9000-000000000001';
select is(public.link_card_story_details('00000000-0000-4000-9000-000000000001') -> 'cover' ->> 'background',
  public.automatic_cover_background('00000000-0000-4000-9000-000000000001'),
  'so a story with an automatic cover sends its automatic colour, not plain ink');

update public.stories set rating = '18_plus', rating_reasons = '{graphic_violence}'
where id = '00000000-0000-4000-9000-000000000001';
select is((public.link_card_story_details('00000000-0000-4000-9000-000000000001') -> 'cover' ->> 'plain')::boolean,
  false, 'an Adult story without sexual content keeps its cover''s colour on its card');
update public.stories set rating_reasons = '{sexual_content}'
where id = '00000000-0000-4000-9000-000000000001';
select is((public.link_card_story_details('00000000-0000-4000-9000-000000000001') -> 'cover' ->> 'plain')::boolean,
  true, 'an Adult story with sexual content draws the plain cover');
select is(public.link_card_story_details('00000000-0000-4000-9000-000000000001') ->> 'opening', null,
  'a writer''s story sends none of its chapter text to the card (only a classic quotes its opening line)');

/* ---------- 9. The job ---------- */

select is(public.run_link_card_worker(), false,
  'the job does nothing while its Vault secrets are unset (locally and in CI)');

-- With the secrets set and a card due, a card claimed moments ago means a batch is running, so
-- the job sends nothing (batches run one after another; Mac job BS).
select vault.create_secret('http://localhost:54321/functions/v1/link-cards', 'link_card_worker_url')
  where not exists (select 1 from vault.secrets where name = 'link_card_worker_url');
select vault.create_secret('test-worker-key', 'link_card_worker_key')
  where not exists (select 1 from vault.secrets where name = 'link_card_worker_key');
update public.link_cards set stale = true;
update public.link_cards set claimed_at = now()
where id = (select id from public.link_cards order by id limit 1);
select is(public.run_link_card_worker(), false,
  'the job sends nothing while a batch is running (a card claimed in the last 90 seconds)');

select * from finish();
rollback;

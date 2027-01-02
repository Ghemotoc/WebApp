-- Database tests for the writer's own cover on a link picture (S1-E18-61).
-- What it proves:
-- - allowed: the address of an uploaded cover goes along when a visitor may see the picture;
-- - refused: no address for a plain cover, a hidden cover, a picture that waits for its check, one that was
--   taken down, a story for adults and a story that is closed in one country;
-- - a card's files go at once, without 30 days, when the cover on them is changed or taken down, also when
--   the card waits after two failures, fails for the third time or can't be drawn any more;
-- - a file is named again until Storage has deleted it, and the worker is called for it;
-- - a card says how often drawing it failed; older covers are drawn again once, after half an hour;
-- - policy link_card_files_to_delete_select_staff: staff with the Website area read the list (allowed), a
--   member reads none and a visitor is refused (denied);
-- - members and visitors can't call the new functions.
-- Test data: one story of an invented writer with an uploaded cover; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(44);

/* ---------- 1. A story with an uploaded cover ---------- */

create temporary table ids as select '00000000-0000-4000-9400-000000000765'::uuid as story_id,
  '00000000-0000-4000-9400-000000000766'::uuid as picture_id;
insert into public.stories (id, user_id, title, slug, category_id, language_code, rating, visibility, first_published_at)
select story_id, '00000000-0000-4000-8000-000000000001', 'The Lantern Boat', 't765-boat',
  (select categories.id from public.categories order by categories.slug limit 1), 'en', 'all_ages', 'public', now() from ids;
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  status, published_title, published_body, published_word_count, first_published_at)
select story_id, '00000000-0000-4000-8000-000000000001', 'c7650001', 1, 'One', 'It was cold.', 3, 'published', 'One', 'It was cold.', 3, now() from ids;
insert into public.picture_checks (id, user_id, bucket, path, kind, story_id, status)
select picture_id, '00000000-0000-4000-8000-000000000001', 'covers', 't765/tall.webp', 'cover', story_id, 'passed' from ids;
update public.picture_checks set status = 'passed' where id = (select picture_id from ids);
update public.stories set cover_kind = 'upload', cover_style = 'custom', cover_tall_path = 't765/tall.webp'
where id = (select story_id from ids);

-- The address that the story's card gets, or "none".
create function pg_temp.sent_cover() returns text language sql as $$
  select coalesce(public.link_card_story_details((select story_id from ids)) #>> '{cover,picture}', 'none');
$$;

select is(pg_temp.sent_cover(), 't765/tall.webp', 'allowed: a cover that a visitor may see goes along');
select is(public.link_card_chapter_details((select id from public.chapters where code = 'c7650001')) #>> '{cover,picture}',
  't765/tall.webp', 'and its chapters show the same cover');

/* ---------- 2. Covers that never go along ---------- */

savepoint before_change;
update public.stories set cover_hidden_at = now() where id = (select story_id from ids);
select is(pg_temp.sent_cover(), 'none', 'refused: a cover that staff hid');
rollback to before_change;
update public.picture_checks set status = 'pending' where id = (select picture_id from ids);
select is(pg_temp.sent_cover(), 'none', 'refused: a picture that waits for its check');
rollback to before_change;
update public.picture_checks set deleted_at = now() where id = (select picture_id from ids);
select is(pg_temp.sent_cover(), 'none', 'refused: a picture that was deleted');
rollback to before_change;
update public.stories set hidden_in_countries = array['FR'] where id = (select story_id from ids);
select is(pg_temp.sent_cover(), 'none', 'refused: a story that is closed in one country');
rollback to before_change;
update public.stories set rating = '18_plus', rating_reasons = array['sexual_content']::public.story_rating_reason[]
where id = (select story_id from ids);
select is(pg_temp.sent_cover(), 'none', 'refused: a story whose cover has to be plain');
select is(public.link_card_story_details((select story_id from ids)) #>> '{cover,plain}', 'true', 'and its card still says plain');
rollback to before_change;
select is(public.link_card_story_details((select story_id from ids)) #>> '{cover,plain}', 'false', 'an ordinary story is not plain');
update public.stories set cover_kind = 'automatic', cover_style = 'label', cover_tall_path = null where id = (select story_id from ids);
select ok(not (public.link_card_story_details((select story_id from ids)) -> 'cover') ? 'picture',
  'a story without an uploaded cover gets no new word, so its card isn''t drawn again for nothing');
rollback to before_change;

/* ---------- 3. The files of a card ---------- */

delete from public.link_cards;
insert into public.link_cards (subject_kind, subject_id) select 'story', story_id from ids;
-- Claims the story's card and keeps a file for it.
create function pg_temp.draw(file_name text) returns jsonb language plpgsql as $$
declare
  claim jsonb;
begin
  delete from public.link_cards where subject_kind <> 'story';
  claim := public.link_card_worker_claim(50);
  perform public.link_card_worker_save(jsonb_build_array(jsonb_build_object('card_id', claim #> '{due,0,card_id}',
    'version', claim #> '{due,0,version}', 'file_path', file_name, 'alt_text', 'A card')));
  return claim;
end;
$$;
select is(pg_temp.draw('00000000-0000-4000-9400-00000000000a.png') #>> '{due,0,failures}', '0',
  'the first try says that nothing failed before');
select is((select cover_path from public.link_cards where subject_kind = 'story'), 't765/tall.webp', 'the card remembers the cover that its file shows');
update public.stories set title = 'The Lantern Ship' where id = (select story_id from ids);
select is(pg_temp.draw('00000000-0000-4000-9400-00000000000b.png') -> 'withdrawn', '[]'::jsonb,
  'a new title keeps the old file for 30 days, because the cover may still show');
savepoint drawn;
update public.picture_checks set deleted_at = now() where id = (select picture_id from ids);
select is((select stale from public.link_cards where subject_kind = 'story'), true, 'a cover that was taken down makes the card due');
select is(public.link_card_worker_claim(50) -> 'withdrawn',
  '["00000000-0000-4000-9400-00000000000a.png", "00000000-0000-4000-9400-00000000000b.png"]'::jsonb,
  'and both files that show it go at once');
select is((select coalesce(file_path, previous_file_path, cover_path) from public.link_cards where subject_kind = 'story'), null, 'the card points at neither');
rollback to drawn;
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
select '00000000-0000-4000-8000-000000000001', 'picture', picture_id, 'removed', '00000000-0000-4000-8000-000000000008', 'A test' from ids;
select is((select stale from public.link_cards where subject_kind = 'story'), true, 'a picture that a moderator removed makes the card due too');
select is(jsonb_array_length(public.link_card_worker_claim(50) -> 'withdrawn'), 2, 'with the same result');
rollback to drawn;
update public.stories set visibility = 'private' where id = (select story_id from ids);
select is(jsonb_array_length(public.link_card_worker_claim(50) -> 'withdrawn'), 2, 'a story that becomes private loses both files as well');
rollback to drawn;

/* ---------- 3b. A file goes in every case ---------- */

-- A deletion that fails once and works at the next run.
update public.picture_checks set deleted_at = now() where id = (select picture_id from ids);
select is(jsonb_array_length(public.link_card_worker_claim(50) -> 'withdrawn'), 2, 'the first run names both files');
update public.link_cards set stale = false, claimed_at = null;
select is(jsonb_array_length(public.link_card_worker_claim(50) -> 'withdrawn'), 2, 'the next run names them again, because nobody said that they are gone');
select vault.create_secret('http://localhost:54321/functions/v1/link-cards', 'link_card_worker_url')
  where not exists (select 1 from vault.secrets where name = 'link_card_worker_url');
select vault.create_secret('test-worker-key', 'link_card_worker_key')
  where not exists (select 1 from vault.secrets where name = 'link_card_worker_key');
select is(public.run_link_card_worker(), true, 'the job calls the worker for them, although no card is due');
select is(public.link_card_worker_files_deleted(array['00000000-0000-4000-9400-00000000000a.png', '00000000-0000-4000-9400-00000000000b.png']),
  2, 'once they are deleted, they leave the list');
select is(public.link_card_worker_claim(50) -> 'withdrawn', '[]'::jsonb, 'and no run names them again');
select is(public.run_link_card_worker(), false, 'nor calls the worker');
rollback to drawn;

-- Three drawings within 30 days, and after that the cover is taken down.
update public.stories set title = 'The Lantern Tram' where id = (select story_id from ids);
select pg_temp.draw('00000000-0000-4000-9400-00000000000c.png');
update public.picture_checks set deleted_at = now() where id = (select picture_id from ids);
select is(jsonb_array_length(public.link_card_worker_claim(50) -> 'withdrawn'), 3, 'a card that was drawn three times loses all three files');
rollback to drawn;

-- A cover that is taken down while its card waits with two failures.
update public.link_cards set stale = true, draw_failures = 2, claimed_at = now() - interval '10 minutes';
update public.picture_checks set deleted_at = now() where id = (select picture_id from ids);
-- Only the story's card stays, so that the first card of the claim is always this one.
delete from public.link_cards where subject_kind <> 'story';
create temporary table third_try on commit drop as select public.link_card_worker_claim(50) as claim;
select is(jsonb_array_length((select claim from third_try) -> 'withdrawn'), 2, 'a card with two failures loses both files as well');
select is((select claim from third_try) #>> '{due,0,failures}', '0', 'and starts afresh, without its cover');
rollback to drawn;

-- A cover that is taken down while the third try is running, which then fails.
update public.link_cards set stale = true, draw_failures = 2, claimed_at = now();
update public.picture_checks set deleted_at = now() where id = (select picture_id from ids);
select public.link_card_worker_release((select id from public.link_cards where subject_kind = 'story'), true);
select is((select stale from public.link_cards where subject_kind = 'story'), true, 'a card that is given up stays due while its cover has to go');
select is(jsonb_array_length(public.link_card_worker_claim(50) -> 'withdrawn'), 2, 'so the next run takes both files');
rollback to drawn;
update public.link_cards set stale = true, draw_failures = 2, claimed_at = now();
select public.link_card_worker_release((select id from public.link_cards where subject_kind = 'story'), true);
select is((select stale from public.link_cards where subject_kind = 'story'), false, 'a card whose cover may still show is given up as before');
rollback to drawn;

-- A title that can't be drawn, and after that the cover is taken down.
update public.stories set title = 'قارب الفانوس' where id = (select story_id from ids);
-- Only the story's card stays, so that the first card of the claim is always this one.
delete from public.link_cards where subject_kind <> 'story';
create temporary table no_letters on commit drop as select public.link_card_worker_claim(50) as claim;
select public.link_card_worker_save(jsonb_build_array(jsonb_build_object('card_id', claim #> '{due,0,card_id}',
  'version', claim #> '{due,0,version}', 'undrawable', true))) from no_letters;
select is((select cover_path from public.link_cards where subject_kind = 'story'), 't765/tall.webp', 'a card that can''t be drawn remembers the cover on its file before');
select is((select jsonb_agg(file_name) from public.link_card_files_to_delete), '["00000000-0000-4000-9400-00000000000a.png"]'::jsonb,
  'the file before that one goes at once, because no card points at it any more');
update public.picture_checks set deleted_at = now() where id = (select picture_id from ids);
select is(jsonb_array_length(public.link_card_worker_claim(50) -> 'withdrawn'), 2, 'and both go when the cover is taken down');

-- Who may read the list of files.
select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000008", "role": "authenticated"}', true);
select is((select count(*)::integer from public.link_card_files_to_delete), 2, 'allowed: link_card_files_to_delete_select_staff: an admin with the website area reads the list');
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select is((select count(*)::integer from public.link_card_files_to_delete), 0, 'denied: link_card_files_to_delete_select_staff: a member reads none');
select throws_ok($$ select public.link_card_worker_files_deleted(array['a']) $$, '42501', null, 'nor can a member take a file off the list');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok($$ select count(*) from public.link_card_files_to_delete $$, '42501', null, 'denied: link_card_files_to_delete_select_staff: a visitor is refused the list');
reset role;
rollback to drawn;

/* ---------- 4. Covers that were uploaded before ---------- */

update public.link_cards set stale = false;
-- The migration sets the start to half an hour after itself. A database that is older than that has passed it,
-- so the test puts the start back in the future.
update public.settings set value = jsonb_build_object('starts_at', now() + interval '30 minutes') where key = 'link_card_own_covers_start';
select is(public.redraw_link_cards_with_own_covers(), 0, 'the job waits for its start, until the new drawing is out');
update public.settings set value = jsonb_build_object('starts_at', now() - interval '1 minute') where key = 'link_card_own_covers_start';
select is(public.redraw_link_cards_with_own_covers(), 1, 'then it asks once for the card of each story with an uploaded cover');
select is((select count(*)::integer from cron.job where jobname = 'redraw-link-cards-with-own-covers'), 0, 'and removes itself');

/* ---------- 5. Who may call it ---------- */

select set_config('role', 'authenticated', true),
  set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000001", "role": "authenticated"}', true);
select throws_ok('select public.redraw_link_cards_with_own_covers()', '42501', null, 'a member can''t start the job');
select throws_ok('select public.link_card_mark_cover_story(gen_random_uuid())', '42501', null, 'nor make a card due');
select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
select throws_ok('select public.link_card_own_cover(null::public.stories)', '42501', null, 'nor can a visitor ask for a cover''s address');

select * from finish();
rollback;

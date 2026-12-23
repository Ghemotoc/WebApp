-- Database tests for who may publish 18+ (Adult) work and have public bookshelves (ADULT-18a and
-- SHELF-18; Robert, 22 Dec 2026, 23:36 UTC: "Only over-18s can access it. Anybody under 18
-- cannot."; bookshelves: Robert, 4 Dec 2026, 11:17 UTC).
-- What it proves, for writers of 14 and 17, on an 18th birthday, of 18 and over, and of no known age:
-- - the one rule, writer_may_give_rating(): 16+ from 16, 18+ from 18, an unknown age never 18+,
--   and the classics account outside it;
-- - a new story, a story's settings and one chapter's rating are refused above it;
-- - an 18+ story from before the rule stays as it is and can still be edited, but not opened to
--   more readers, and none of its chapters go out unless the story is private;
-- - the genres for 18+ stories stay closed to under-18s;
-- - under 18 nobody signed in opens an 18+ story by its address, in a list or in search;
-- - a bookshelf is public only when its owner is 18 or over; the others open for nobody else;
-- - visitors and members can't call the internal functions.
begin;

create extension if not exists pgtap with schema extensions;

select plan(48);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- The hint of the error a statement raises, or 'saved' when it doesn't raise.
create function pg_temp.result_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return 'saved';
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. The rule ---------- */

-- Five writers: kid_14_ok (…03) is 14, teen_17 (…02) 17, failed_check (…06) is 18 today,
-- adult_writer (…01) an adult and pending_check (…05) of no known age. A live account always has a
-- year of birth, so the last one stands for a closed account, the only way to have none.
-- The year given at sign-up can't change, so the triggers that keep it are off for these rows.
update public.feature_flags set is_enabled = false where key = 'adults_only';
alter table public.profiles disable trigger user;
update public.profiles set birth_date = given.birth_date,
  birth_year = extract(year from given.birth_date)::integer,
  birth_month = extract(month from given.birth_date)::integer,
  -- The 18-year-old passed the age check, so the account may write.
  age_check_result = case when profiles.id = '00000000-0000-4000-8000-000000000006'
    then '18_or_over'::public.age_check_result else profiles.age_check_result end,
  deleted_at = case when given.birth_date is null then now() end
from (values
  ('00000000-0000-4000-8000-000000000003'::uuid, (public.romania_today() - interval '14 years 1 month')::date),
  ('00000000-0000-4000-8000-000000000002'::uuid, (public.romania_today() - interval '18 years' + interval '1 day')::date),
  ('00000000-0000-4000-8000-000000000006'::uuid, (public.romania_today() - interval '18 years')::date),
  ('00000000-0000-4000-8000-000000000005'::uuid, null::date)) as given (writer_id, birth_date)
where profiles.id = given.writer_id;
alter table public.profiles enable trigger user;

select is(
  (select array_agg(public.writer_may_give_rating(writer_id::uuid, '16_plus') order by place)
   from unnest(array['00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002',
     '00000000-0000-4000-8000-000000000006', '00000000-0000-4000-8000-000000000001'])
     with ordinality as writers (writer_id, place)),
  array[false, true, true, true], '16+ from 16: no at 14, yes at 17, 18 and over');
select is(
  (select array_agg(public.writer_may_give_rating(writer_id::uuid, '18_plus') order by place)
   from unnest(array['00000000-0000-4000-8000-000000000003', '00000000-0000-4000-8000-000000000002',
     '00000000-0000-4000-8000-000000000006', '00000000-0000-4000-8000-000000000001',
     '00000000-0000-4000-8000-000000000005'])
     with ordinality as writers (writer_id, place)),
  array[false, false, true, true, false],
  '18+ from 18: no at 14 and the day before the 18th birthday, yes on the birthday and after, no at an unknown age');
select ok(public.writer_may_give_rating('00000000-0000-4000-8000-000000000003', '13_plus'),
  'All ages and 13+ are open to everyone');
update public.settings set value = '"pending_check"'::jsonb where key = 'classics_account_handle';
select ok(public.writer_may_give_rating('00000000-0000-4000-8000-000000000005', '18_plus'),
  'the classics account has no age and is outside the rule');
update public.settings set value = '"classics"'::jsonb where key = 'classics_account_handle';

/* ---------- 2. A new story and a story's settings ---------- */

-- create_story() with one rating, as the signed-in writer.
create function pg_temp.new_story(rating text) returns text language sql as $$
  select pg_temp.result_of(format($call$
    select public.create_story('Povestea 590 %s', '', 'ro', 'fiction', '{}'::text[],
      '{"kind": "automatic"}'::jsonb, gen_random_uuid(),
      '{"rating": "%s", "ai_disclosure": "no_ai", "content_note": "Violență."}'::jsonb) $call$, rating, rating));
$$;
grant execute on function pg_temp.new_story(text) to authenticated;

select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(pg_temp.new_story('18_plus'), 'rating_too_high_for_age', 'at 14 a new 18+ story is refused');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.new_story('18_plus'), 'rating_too_high_for_age', 'at 17 a new 18+ story is refused');
select is(pg_temp.new_story('16_plus'), 'saved', 'at 17 a new 16+ story is fine');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.new_story('18_plus'), 'saved', 'an adult makes an 18+ story');
reset role;

-- One 13+ story each, so the same calls can be made for every writer; and, from before the rule,
-- three 18+ stories by the 17-year-old: public, private and never published.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, content_note)
select ('00000000-0000-4000-9590-00000000000' || writer_number)::uuid,
  ('00000000-0000-4000-8000-00000000000' || writer_number)::uuid, 'story-590-' || writer_number,
  'Povestea ' || writer_number, 'ro', (select id from public.categories where slug = 'fiction'),
  '13_plus'::public.story_rating, 'Ceartă.'
from unnest(array['1', '2', '3', '5', '6']) as writer_number;
alter table public.stories disable trigger stories_rating_fits_writer;
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, content_note,
  visibility, first_published_at, last_chapter_published_at)
select ('00000000-0000-4000-9590-0000000000' || kept.place)::uuid, '00000000-0000-4000-8000-000000000002',
  kept.slug, kept.slug, 'ro', (select id from public.categories where slug = 'fiction'),
  '18_plus'::public.story_rating, 'Violență.', kept.visibility::public.story_visibility,
  kept.published_at, kept.published_at
from (values ('21', 'old-public-590', 'public', now()), ('22', 'old-private-590', 'private', now()),
  ('23', 'old-draft-590', 'public', null)) as kept (place, slug, visibility, published_at);
alter table public.stories enable trigger stories_rating_fits_writer;

select is(pg_temp.result_of($$ update public.stories set rating = '18_plus' where slug = 'story-590-3' $$),
  'rating_too_high_for_age', 'at 14 a story can''t be raised to 18+');
select is(pg_temp.result_of($$ update public.stories set rating = '18_plus' where slug = 'story-590-2' $$),
  'rating_too_high_for_age', 'nor the day before the 18th birthday');
select is(pg_temp.result_of($$ update public.stories set rating = '18_plus' where slug = 'story-590-5' $$),
  'rating_too_high_for_age', 'nor at an unknown age');
select is(pg_temp.result_of($$ update public.stories set rating = '18_plus' where slug = 'story-590-6' $$),
  'saved', 'on the 18th birthday it can');
select is(pg_temp.result_of($$ update public.stories set rating = '18_plus' where slug = 'story-590-1' $$),
  'saved', 'and at any age after');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.result_of($$ select public.update_my_story('story-590-2',
    '{"labels": {"rating": "18_plus"}}'::jsonb) $$), 'rating_too_high_for_age',
  'the settings page''s save is refused at 17');
select is(pg_temp.result_of($$ select public.update_my_story('old-public-590', '{"title": "Alt titlu"}'::jsonb) $$),
  'saved', 'an 18+ story from before the rule can still be edited');
select is(pg_temp.result_of($$ select public.set_my_story_visibility('old-private-590', 'unlisted') $$),
  'rating_too_high_for_age', 'a private 18+ story can''t be shared by its link');
select is(pg_temp.result_of($$ select public.set_my_story_visibility('old-private-590', 'public') $$),
  'rating_too_high_for_age', 'nor made public');
select is(pg_temp.result_of($$ select public.set_my_story_visibility('old-public-590', 'private') $$),
  'saved', 'a public one can be made private');
select is(pg_temp.result_of($$ select public.set_my_story_visibility('old-public-590', 'public') $$),
  'rating_too_high_for_age', 'and then stays private while it is 18+');
select is(pg_temp.result_of($$ select public.update_my_story('old-public-590',
    '{"labels": {"rating": "16_plus"}}'::jsonb) $$), 'saved', 'a lower rating is saved');
select is(pg_temp.result_of($$ select public.set_my_story_visibility('old-public-590', 'public') $$),
  'saved', 'and the story can be public again');
select is(pg_temp.result_of($$ select public.set_my_story_genres('story-590-2', array['erotica']) $$),
  'unknown_genre', 'an 18+ genre stays closed at 17');
reset role;

/* ---------- 3. One chapter ---------- */

insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status, own_rating)
select stories.id, stories.user_id, chapters.code, 1, 'Unu', 'A fost odată.', 3, 'draft',
  chapters.own_rating::public.story_rating
from (values ('story-590-1', 'c590000a', null), ('story-590-2', 'c590000b', null), ('story-590-3', 'c590000c', null),
  ('story-590-5', 'c590000e', null), ('story-590-6', 'c590000f', null),
  ('old-private-590', 'c5900022', null), ('old-draft-590', 'c5900023', null)) as chapters (slug, code, own_rating)
join public.stories on stories.slug = chapters.slug;
-- The birthday writer's story goes back to 13+, so its chapter can be rated above it.
update public.stories set rating = '13_plus' where slug = 'story-590-6';

select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(public.set_chapter_rating('c590000c', '16_plus'), 'too_high_for_age', 'at 14 a chapter can''t be 16+');
select is(public.set_chapter_rating('c590000c', '18_plus'), 'too_high_for_age', 'nor 18+');
select is(public.set_chapter_rating('c590000c', '13_plus'), 'ok', 'the book''s own rating is always fine');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.set_chapter_rating('c590000b', '16_plus'), 'ok', 'at 17 a chapter can be 16+');
select is(public.set_chapter_rating('c590000b', '18_plus'), 'too_high_for_age', 'but not 18+');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000005');
select is(public.set_chapter_rating('c590000e', '18_plus'), 'too_high_for_age', 'nor at an unknown age');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000006');
select is(public.set_chapter_rating('c590000f', '18_plus'), 'ok', 'on the 18th birthday a chapter can be 18+');

-- Publishing and scheduling.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.publish_chapter('c5900023') ->> 'outcome', 'adult_needs_18',
  'at 17 the first chapter of an 18+ story drafted before the rule doesn''t go out');
select is(public.schedule_chapter('c5900023', now() + interval '1 day') ->> 'outcome', 'adult_needs_18',
  'nor can it be scheduled');
select is(public.publish_chapter('c5900022') ->> 'outcome', 'ok',
  'a chapter of a private 18+ story does: only its writer opens it');
reset role;
update public.chapters set own_rating = '18_plus' where code = 'c590000b';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.publish_chapter('c590000b') ->> 'outcome', 'adult_needs_18',
  'an 18+ chapter of a 13+ story doesn''t go out either');
reset role;
-- A private 13+ story whose 18+ chapter came out before the rule can't be opened to others; the
-- same when only the chapter it translates is 18+. An adult's can.
update public.stories set visibility = 'private' where slug in ('story-590-2', 'story-590-6');
update public.chapters set status = 'published', published_title = draft_title, published_body = draft_body,
  published_word_count = word_count, first_published_at = now()
where code in ('c590000b', 'c590000f');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.result_of($$ select public.set_my_story_visibility('story-590-2', 'public') $$),
  'rating_too_high_for_age', 'at 17 a 13+ story with an 18+ chapter out can''t be made public');
select is(pg_temp.result_of($$ select public.set_my_story_visibility('story-590-2', 'unlisted') $$),
  'rating_too_high_for_age', 'nor shared by its link');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000006');
select is(pg_temp.result_of($$ select public.set_my_story_visibility('story-590-6', 'public') $$),
  'saved', 'at 18 it can');
reset role;
select is(public.chapter_own_rating_shown(jsonb_populate_record(null::public.chapters, jsonb_build_object(
    'translation_of_chapter_id', (select id from public.chapters where code = 'c590000b')))), '18_plus',
  'a translated chapter counts with the rating of the chapter it translates');

-- One scheduled before the rule stays scheduled; an adult's goes out in the same run.
update public.chapters set status = 'scheduled', scheduled_for = now() - interval '1 minute'
where code in ('c5900023', 'c590000a');
select public.publish_due_chapters();
select is((select string_agg(code || ' ' || status, ', ' order by code) from public.chapters
    where code in ('c5900023', 'c590000a')), 'c590000a published, c5900023 scheduled',
  'the scheduled job leaves a minor''s 18+ chapter waiting and publishes an adult''s');

/* ---------- 4. Reading under 18 ---------- */

-- adult_writer's 18+ story is out now; the 17-year-old and the 14-year-old can't reach it.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(public.get_story_page('story-590-1'), null, 'at 17 an 18+ story''s address opens nothing');
select is((select count(*)::integer from public.stories where slug = 'story-590-1'), 0,
  'nor does the table show it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000003');
select is(public.get_story_page('story-590-1'), null, 'nor at 14');
reset role;

/* ---------- 5. Bookshelves (SHELF-18) ---------- */

insert into public.reading_lists (id, user_id, name, is_public)
select ('00000000-0000-4000-a590-00000000000' || owner_number)::uuid,
  ('00000000-0000-4000-8000-00000000000' || owner_number)::uuid, 'Raft ' || owner_number, false
from unnest(array['1', '2', '3', '5', '6']) as owner_number;

-- What making the caller's own shelf public answers.
create function pg_temp.share_shelf(owner_number text) returns text language plpgsql as $$
begin
  perform pg_temp.sign_in('00000000-0000-4000-8000-00000000000' || owner_number);
  return pg_temp.result_of(format('select public.update_reading_list(%L, make_public => true)',
    '00000000-0000-4000-a590-00000000000' || owner_number));
end;
$$;
select is(pg_temp.share_shelf('3'), 'public_needs_18', 'at 14 a bookshelf can''t be public');
reset role;
select is(pg_temp.share_shelf('2'), 'public_needs_18', 'nor the day before the 18th birthday');
reset role;
select is(pg_temp.share_shelf('6'), 'saved', 'on the 18th birthday it can');
reset role;
select is(pg_temp.share_shelf('1'), 'saved', 'and at any age after');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(pg_temp.result_of($$ select public.update_reading_list('00000000-0000-4000-a590-000000000002',
    new_name => 'Alt raft') $$), 'saved', 'renaming a private shelf works at any age');
reset role;

-- A shelf left public by someone under 18 or of no known age opens for nobody else.
update public.reading_lists set is_public = true
where id in ('00000000-0000-4000-a590-000000000002', '00000000-0000-4000-a590-000000000005');
select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
select is(
  (select array_agg(public.reading_list(('00000000-0000-4000-a590-00000000000' || owner_number)::uuid) is not null
     order by owner_number) from unnest(array['1', '2', '5', '6']) as owner_number),
  array[true, false, false, true], 'other people open only the shelves of owners of 18 and over');
reset role;

/* ---------- 6. Internal functions ---------- */

select is(
  (select count(*)::integer
   from unnest(array['public.writer_may_give_rating(uuid, public.story_rating)',
     'public.is_adult_chapter_refused(public.chapters)', 'public.reading_list_is_public(public.reading_lists)',
     'public.chapter_own_rating_shown(public.chapters)', 'public.story_has_adult_chapter_out(uuid)']) as named
   cross join unnest(array['anon', 'authenticated']) as caller
   where has_function_privilege(caller, named, 'execute')),
  0, 'nobody outside the database calls the five rules');

select * from finish();
rollback;

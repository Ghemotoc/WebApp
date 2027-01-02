-- Database tests for Adult work that writers under 18 published before the rule (ADULT-18b, story
-- S1-E10-17; Robert, 22 Dec 2026, 23:36 UTC: "Only over-18s can access it. Anybody under 18 cannot.").
-- What it proves:
-- - closing makes an 18+ story by a writer known to be under 18 private, and leaves alone an
--   adult's story, one by a writer of no known age, a private one and one with a lower rating;
-- - its writer still opens it; its page, preview, comments, lists and sitemap line are gone for others;
-- - an 18+ chapter in a story with a lower rating opens only for its writer, the rest stays open;
-- - the writer gets one statement of reasons for each, automatic, with an appeal, and one audit row
--   that holds the earlier visibility; running it again changes nothing;
-- - a date of birth given or corrected later, or an age check, does the same; coming of age lets
--   the writer open the story again;
-- - no line of a classic goes on its card, whether its first chapter is 18+ or not (S1-E18-67);
-- - visitors and members can't call the internal functions.
begin;

create extension if not exists pgtap with schema extensions;

select plan(42);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- The work that was out before the rule ---------- */

-- teen_17 (…02) is 17, adult_writer (…01) an adult, blocker (…15) stands for a writer whose age the
-- site doesn't know. The triggers are off, as this work is older than the rule.
update public.feature_flags set is_enabled = false where key = 'adults_only';
alter table public.profiles disable trigger user;
update public.profiles set birth_date = (public.romania_today() - interval '17 years 1 month')::date,
  locale = 'en' where id = '00000000-0000-4000-8000-000000000002';
update public.profiles set birth_date = null, birth_year = null, birth_month = null, deleted_at = now()
where id = '00000000-0000-4000-8000-000000000015';
alter table public.profiles enable trigger user;

alter table public.stories disable trigger stories_rating_fits_writer;
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, content_note,
  visibility, first_published_at, last_chapter_published_at)
select ('00000000-0000-4000-9592-0000000000' || kept.place)::uuid,
  ('00000000-0000-4000-8000-0000000000' || kept.writer)::uuid, kept.slug, kept.slug, 'ro',
  (select id from public.categories where slug = 'fiction'), kept.rating::public.story_rating, 'Violență.',
  kept.visibility::public.story_visibility, now(), now()
from (values
  ('21', '02', 'teen-adult-592', '18_plus', 'public'),
  ('22', '02', 'teen-unlisted-592', '18_plus', 'unlisted'),
  ('23', '02', 'teen-private-592', '18_plus', 'private'),
  ('24', '02', 'teen-mixed-592', '13_plus', 'public'),
  ('11', '01', 'grown-adult-592', '18_plus', 'public'),
  ('12', '01', 'grown-later-592', '18_plus', 'unlisted'),
  ('15', '15', 'unknown-adult-592', '18_plus', 'public')) as kept (place, writer, slug, rating, visibility);
alter table public.stories enable trigger stories_rating_fits_writer;

insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status,
  published_title, published_body, published_word_count, first_published_at, own_rating)
select stories.id, stories.user_id, kept.code, kept.position, 'Unu', 'A fost odată.', 3, 'published',
  'Unu', 'A fost odată.', 3, now(), kept.own_rating::public.story_rating
from (values
  ('teen-adult-592', 'c5920021', 1, null), ('teen-unlisted-592', 'c5920022', 1, null),
  ('teen-private-592', 'c5920023', 1, null),
  ('teen-mixed-592', 'c5920024', 1, null), ('teen-mixed-592', 'c5920025', 2, '18_plus'),
  ('grown-adult-592', 'c5920011', 1, null), ('grown-later-592', 'c5920012', 1, null),
  ('unknown-adult-592', 'c5920015', 1, null)) as kept (slug, code, position, own_rating)
join public.stories on stories.slug = kept.slug;

-- Whether a chapter is among those the signed-in caller may open.
create function pg_temp.opens(wanted_code text) returns boolean language sql security definer as $$
  select public.chapter_is_readable(chapters.id) from public.chapters where chapters.code = wanted_code;
$$;
create function pg_temp.counted(wanted_slug text) returns integer language sql security definer as $$
  select count(*)::integer from public.readable_chapter_ids(
    (select stories.id from public.stories where stories.slug = wanted_slug));
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Closing ---------- */

select is(public.close_adult_work_of('00000000-0000-4000-8000-000000000002'), 3,
  'two stories and one chapter of the 17-year-old are closed');
select is(public.close_adult_work_of('00000000-0000-4000-8000-000000000001'), 0, 'nothing of an adult');
select is(public.close_adult_work_of('00000000-0000-4000-8000-000000000015'), 0, 'nothing at an unknown age');
select is(
  (select jsonb_object_agg(slug, visibility) from public.stories where slug like '%-592'),
  '{"teen-adult-592": "private", "teen-unlisted-592": "private", "teen-private-592": "private",
    "teen-mixed-592": "public", "grown-adult-592": "public", "grown-later-592": "unlisted",
    "unknown-adult-592": "public"}'::jsonb,
  'only the 18+ stories of the writer under 18 became private');
select is((select count(*)::integer from public.stories where slug like 'teen-%-592' and rating = '18_plus'), 3,
  'no rating changed');
select is((select string_agg(distinct published_body, ' ') from public.chapters where code like 'c592%'),
  'A fost odată.', 'and no word');
select is(public.close_adult_work_of('00000000-0000-4000-8000-000000000002'), 0, 'a second run finds nothing to close');

/* ---------- 2. Who opens what ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select isnt(public.get_story_page('teen-adult-592'), null, 'the writer still opens the story');
select ok(pg_temp.opens('c5920021'), 'and its chapter');
select ok(pg_temp.opens('c5920025'), 'and the 18+ chapter of the other story');
select is(pg_temp.counted('teen-mixed-592'), 2, 'which still counts both chapters for the writer');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.get_story_page('teen-adult-592'), null, 'an adult reader doesn''t open the story');
select is(public.chapter_comments('teen-adult-592', 'c5920021'), null, 'nor its comments');
select ok(not pg_temp.opens('c5920025'), 'nor the 18+ chapter in a 13+ story');
select is(public.get_chapter('teen-mixed-592', 'c5920025'), null, 'by its address either');
select ok(pg_temp.opens('c5920024'), 'the story''s other chapter stays open');
select is(pg_temp.counted('teen-mixed-592'), 1, 'and is the only one counted');
select ok(pg_temp.opens('c5920011'), 'an adult''s 18+ story stays open');
select is((select count(*)::integer from public.browse_stories('new', page_size => 100) as listed
           where to_jsonb(listed)::text like '%teen-adult-592%'), 0, 'no list shows the closed story');

select pg_temp.sign_out();
select is(public.get_link_preview('teen-adult-592'), null, 'a visitor gets no preview of it');
select is(public.get_link_preview('teen-mixed-592', 'c5920025'), null, 'nor of the closed chapter');
select isnt(public.get_link_preview('teen-mixed-592', 'c5920024'), null, 'the other chapter keeps its preview');
reset role;
select is((select count(*)::integer from public.sitemap_entries() where path like '%teen-adult-592%'), 0,
  'the sitemap leaves it out');

/* ---------- 3. What the writer is told ---------- */

select is((select count(*)::integer from public.statements_of_reasons
           where user_id = '00000000-0000-4000-8000-000000000002' and automated_decision), 3,
  'one statement of reasons for each');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is((select count(*)::integer from jsonb_array_elements(public.my_statements()) as mine
           where mine ->> 'automated_decision' = 'true' and mine ->> 'can_appeal' = 'true'
             and mine ->> 'action' = 'hide'), 3, 'each says the site decided it and can be appealed');
select is((select count(*)::integer from jsonb_array_elements(public.my_statements()) as mine
           where mine ->> 'facts' like 'Readers can''t see this story now. It is rated 18+ (Adult)%'), 2,
  'the stories'' words are LEGAL''s, in the writer''s language');
select is((select count(*)::integer from jsonb_array_elements(public.my_statements()) as mine
           where mine ->> 'facts' like 'Readers can''t see this chapter now.%'), 1, 'and the chapter has its own');
select ok(public.my_notifications()::text like '%"is_automatic": true%',
  'the notification says no moderator did it');
reset role;
select is(
  (select jsonb_object_agg(stories.slug, audit_log.before_values ->> 'visibility')
   from public.audit_log join public.stories on stories.id::text = audit_log.target_id
   where audit_log.action = 'story.adult_closed_under_18' and stories.slug like '%-592'),
  '{"teen-adult-592": "public", "teen-unlisted-592": "unlisted"}'::jsonb,
  'the audit log keeps who could read each story before');
select ok(public.adult_work_closed_words('ro', false) like 'Cititorii nu mai pot vedea povestea aceasta.%',
  'the words exist in Romanian');

/* ---------- 4. An age that is known later ---------- */

-- The adult's date turns out to be wrong: the same step runs by itself. Moving the date by so many
-- years needs the two triggers that hold the year given at sign-up off, for this test only.
alter table public.profiles disable trigger profiles_birth_year_never_changes;
alter table public.profiles disable trigger profiles_birth_date_sets_year;
update public.profiles set birth_date = (public.romania_today() - interval '15 years')::date
where id = '00000000-0000-4000-8000-000000000001';
select is(
  (select jsonb_object_agg(slug, visibility) from public.stories where slug like 'grown-%-592'),
  '{"grown-adult-592": "private", "grown-later-592": "private"}'::jsonb,
  'a corrected date under 18 closes the stories');
select is((select count(*)::integer from public.statements_of_reasons
           where user_id = '00000000-0000-4000-8000-000000000001' and automated_decision), 2,
  'and tells the writer');
-- Put right again: the writer may open them, nothing opens by itself.
update public.profiles set birth_date = (public.romania_today() - interval '30 years')::date
where id = '00000000-0000-4000-8000-000000000001';
select is((select visibility::text from public.stories where slug = 'grown-adult-592'), 'private',
  'a date put right opens nothing by itself');
select lives_ok($$ update public.stories set visibility = 'public' where slug = 'grown-adult-592' $$,
  'and the writer may share it again');
-- An age check that says "13 or over" keeps the protections for under-18s on (S1-E2-02).
update public.profiles set age_check_result = '13_or_over'
where id = '00000000-0000-4000-8000-000000000001';
select is((select visibility::text from public.stories where slug = 'grown-adult-592'), 'private',
  'an age check under 18 closes it too');
-- A change that has nothing to do with age does nothing.
update public.profiles set bio = 'Scriu.' where id = '00000000-0000-4000-8000-000000000002';
select is((select count(*)::integer from public.statements_of_reasons
           where user_id = '00000000-0000-4000-8000-000000000002' and automated_decision), 3,
  'another change to the profile sends nothing');

/* ---------- 5. A classic whose first chapter is 18+ by itself ---------- */

-- blocked (…16) stands in for the classics account, which the local seed doesn't have.
update public.settings set value = (select to_jsonb(handle) from public.profiles
  where id = '00000000-0000-4000-8000-000000000016') where key = 'classics_account_handle';
insert into public.classic_authors (id, name, slug) values
  ('00000000-0000-4000-b592-000000000001', 'Autor 592', 'autor-592');
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating,
  classic_author_id, first_published_year, first_published_at, last_chapter_published_at)
values ('00000000-0000-4000-9592-000000000041',
  '00000000-0000-4000-8000-000000000016',
  'classic-592', 'Clasic 592', 'en', (select id from public.categories where slug = 'fiction'), 'all_ages',
  '00000000-0000-4000-b592-000000000001', 1880, now(), now());
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status,
  published_title, published_body, published_word_count, first_published_at)
select stories.id, stories.user_id, 'c5920041', 1, 'One', 'Once upon a time.', 4, 'published', 'One',
  'Once upon a time.', 4, now()
from public.stories where slug = 'classic-592';
select ok(public.link_card_story_details('00000000-0000-4000-9592-000000000041')::text not like '%Once upon a time%',
  'a classic''s card quotes no line of the book');
update public.chapters set own_rating = '18_plus' where code = 'c5920041';
select ok(public.link_card_story_details('00000000-0000-4000-9592-000000000041')::text not like '%Once upon a time%',
  'not when its first chapter is 18+ by itself');
select ok(pg_temp.opens('c5920041') is not null, 'the classic''s chapter still follows the reader''s age, not a writer''s');
select ok(not public.writer_is_known_under_18(user_id), 'the classics account isn''t under 18')
from public.stories where slug = 'classic-592';

/* ---------- 6. Nobody calls it from outside ---------- */

select is(
  (select count(*)::integer
   from unnest(array['anon', 'authenticated']) as caller,
     unnest(array['public.close_adult_work_of(uuid)', 'public.writer_is_known_under_18(uuid)',
       'public.own_rated_chapter_opens(public.story_rating, uuid)',
       'public.record_adult_work_closed(uuid, uuid, uuid, jsonb)',
       'public.adult_work_closed_words(text, boolean)', 'public.profiles_close_adult_work()']) as named
   where has_function_privilege(caller, named, 'execute')),
  0, 'nobody outside the database calls the internal functions');
select ok(exists (select 1 from pg_trigger where tgname = 'profiles_close_adult_work' and tgenabled = 'O'),
  'the step on a changed age is on');

select * from finish();
rollback;

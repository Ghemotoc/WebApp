-- Database tests for the first version of the apps, which shows no Adult (18+) works (S1-E5-53).
-- What it proves:
-- - with the header "x-client-app: yes" an Adult story gives a visitor, a grown-up member and staff
--   nothing: no page, chapter, preview, list, search result, count, shelf, reading list, profile card,
--   notification, shared plan, series, download or author page;
-- - an Adult chapter in a story for 16 and over is left out too, and the rest of that story opens;
-- - the writer of an Adult story still finds it, reads it and saves its genres in an app;
-- - the same calls without the header, which is the website, answer as they did before;
-- - a saved story leaves the app's library and stays on the website;
-- - a story whose rating goes up to 18+ leaves the apps at once;
-- - an app can ask whether an address is a work it leaves out, and learns nothing else;
-- - visitors and members can't call the inner rules.
-- Personas: adult_writer (…01, whose account holds the works), teacher (…07, a grown-up reader),
-- kid_14_ok (…03), admin (…09, staff).
-- Test data: made here; rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(84);

-- The next calls come from an app (true) or from the website (false).
create function pg_temp.from_app(is_app boolean) returns void language sql as $$
  select set_config('request.headers', case when is_app then '{"x-client-app": "yes"}' else '{}' end, true);
$$;
create function pg_temp.sign_in(persona_number text) returns void language sql as $$
  select set_config('role', 'authenticated', true), set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-0000000000' || persona_number || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
-- The works of this test in one list, in a line ("adult, teen"); the lists are internal.
create function pg_temp.listed(list_kind text, list_key text default null) returns text
language sql security definer as $$
  select coalesce(string_agg(split_part(listed.slug, '-', 1), ', ' order by listed.slug), 'none')
  from public.listed_stories(list_kind, list_key, null, null, null) as listed where listed.slug like '%-e553';
$$;
-- The works of this test named anywhere in an answer, in a line.
create function pg_temp.named(answer jsonb) returns text language sql as $$
  select coalesce(string_agg(split_part(slug, '-', 1), ', ' order by slug), 'none')
  from unnest(array['adult-e553', 'classic-e553', 'teen-e553']) as slug
  where answer::text like '%' || slug || '%';
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Setup ---------- */

update public.feature_flags set is_enabled = true where key = 'classic_downloads';
update public.profiles set birth_date = make_date(birth_year, 1, 1)
where id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000007');
insert into public.classic_authors (id, name, died_year, slug)
values ('55300000-0000-4000-8000-000000000001', 'Invented Author', 1889, 'invented-author-e553');
-- Three works: an Adult story, a story for 16 and over with one Adult chapter, and an Adult classic.
insert into public.stories (id, user_id, slug, title, blurb, language_code, category_id, rating, content_note,
  classic_author_id, first_published_at, last_chapter_published_at)
select ('55300000-0000-4000-9000-00000000000' || made.place)::uuid, '00000000-0000-4000-8000-000000000001',
  made.slug, made.title, 'A quiet book.', 'en', (select id from public.categories where slug = 'fiction'),
  made.rating::public.story_rating, 'Note.', made.author_id::uuid, now() - interval '1 day', now() - interval '1 day'
from (values (1, 'adult-e553', 'Lanternwick One', '18_plus', null),
             (2, 'teen-e553', 'Lanternwick Two', '16_plus', null),
             (3, 'classic-e553', 'Lanternwick Three', '18_plus', '55300000-0000-4000-8000-000000000001'))
  as made (place, slug, title, rating, author_id);
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status,
  published_title, published_body, published_word_count, first_published_at, own_rating)
select ('55300000-0000-4000-a000-0000000000' || made.place)::uuid,
  ('55300000-0000-4000-9000-00000000000' || made.story)::uuid, '00000000-0000-4000-8000-000000000001',
  'e55300' || made.place, made.position, 'Chapter', 'x', 120, 'published', 'Chapter ' || made.place,
  repeat('word ', 120), 120, now() - interval '1 day', made.own_rating::public.story_rating
from (values ('11', 1, 1, null), ('21', 2, 1, null), ('22', 2, 2, '18_plus'), ('31', 3, 1, null))
  as made (place, story, position, own_rating);
insert into public.story_plans (story_id, user_id, public_areas)
values ('55300000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', '{characters}')
on conflict (story_id) do update set public_areas = excluded.public_areas;
-- The reader saved both stories, read a little of each and put both in a reading list.
insert into public.library_entries (user_id, story_id, shelf)
select '00000000-0000-4000-8000-000000000007', stories.id, 'reading' from public.stories
where stories.slug in ('adult-e553', 'teen-e553');
insert into public.reading_positions (user_id, story_id, chapter_id, device_kind, percent, furthest_percent)
select '00000000-0000-4000-8000-000000000007', chapters.story_id, chapters.id, 'phone', 10, 10 from public.chapters
where chapters.code in ('e5530011', 'e5530021');
insert into public.reading_lists (id, user_id, name)
values ('55300000-0000-4000-b000-000000000001', '00000000-0000-4000-8000-000000000007', 'List E553');
insert into public.reading_list_stories (user_id, list_id, story_id)
select '00000000-0000-4000-8000-000000000007', '55300000-0000-4000-b000-000000000001', stories.id
from public.stories where stories.slug in ('adult-e553', 'teen-e553');
-- One notification about each chapter: of the Adult story, of the open chapter and of the Adult chapter.
insert into public.notifications (user_id, kind, story_id, chapter_id)
select '00000000-0000-4000-8000-000000000007', 'new_chapter', chapters.story_id, chapters.id
from public.chapters where chapters.code in ('e5530011', 'e5530021', 'e5530022');
select public.refresh_story_row_entries();
select public.refresh_classic_author_totals();

/* ---------- 1. The rule ---------- */

select pg_temp.sign_in('07');
select pg_temp.from_app(false);
select is(public.rating_allows('18_plus'), true, 'on the website a grown-up member may see 18+');
select pg_temp.from_app(true);
select is(public.rating_allows('18_plus'), false, 'in an app the same member may not');
select is(public.rating_allows('16_plus'), true, 'and 16+ stays open in an app');
select is(public.rating_allows_by_age('18_plus'), true, 'the rule by age doesn''t change in an app');
select set_config('request.headers', '{"x-client-app": "no"}', true);
select is(public.rating_allows('18_plus'), true, 'only "yes" means an app');
select set_config('request.headers', '', true);
select is(public.rating_allows('18_plus'), true, 'no headers at all, as in a job, mean no app');
select pg_temp.sign_in('03');
select pg_temp.from_app(false);
select is(public.rating_allows('18_plus'), false, 'a 14-year-old may not see 18+ without the header');
select is(public.rating_allows('16_plus'), false, 'nor 16+');
select pg_temp.sign_in('09');
select pg_temp.from_app(true);
select is(public.rating_allows('18_plus'), false, 'staff get no 18+ in an app either');
select is(has_function_privilege('anon', 'public.is_app_request()', 'execute')
    or has_function_privilege('authenticated', 'public.is_app_request()', 'execute')
    or has_function_privilege('authenticated', 'public.app_leaves_out(public.story_rating, uuid)', 'execute')
    or has_function_privilege('authenticated', 'public.story_rating_opens(public.story_rating, uuid)', 'execute'),
  false, 'visitors and members can''t call the inner rules');

/* ---------- 2. A visitor in an app, and on the website ---------- */

select pg_temp.sign_out();
select pg_temp.from_app(false);
select isnt(public.get_story_page('adult-e553'), null, 'website: a visitor opens an Adult story''s page');
select isnt(public.get_story_page('classic-e553'), null, 'website: and an Adult classic''s');
select isnt(public.get_chapter('teen-e553', 'e5530022'), null, 'website: an Adult chapter answers, with its question');
select isnt(public.get_link_preview('adult-e553'), null, 'website: a shared link has its preview');
select isnt(public.get_link_preview('teen-e553', 'e5530022'), null, 'website: an Adult chapter''s link too');
select is(public.story_is_closed_in_app('adult-e553'), false, 'website: no work is closed for being Adult');
select pg_temp.from_app(true);
select is(public.get_story_page('adult-e553'), null, 'app: a visitor gets no page of an Adult story');
select is(public.get_story_page('classic-e553'), null, 'app: nor of an Adult classic');
select is(public.get_chapter('adult-e553', 'e5530011'), null, 'app: no chapter by its direct address');
select is(public.get_chapter('classic-e553', 'e5530031'), null, 'app: none of the classic');
select is(public.get_chapter('teen-e553', 'e5530022'), null, 'app: none of an Adult chapter in a 16+ story');
select isnt(public.get_chapter('teen-e553', 'e5530021'), null, 'app: the other chapter of that story answers');
select is(public.get_link_preview('adult-e553'), null, 'app: no preview of an Adult story');
select is(public.get_link_preview('teen-e553', 'e5530022'), null, 'app: nor of an Adult chapter');
select isnt(public.get_link_preview('teen-e553'), null, 'app: the 16+ story keeps its preview');
select set_config('request.headers', '{"x-client-app": "yes", "x-visitor-adult": "yes", "x-visitor-mature": "yes"}', true);
select is(public.get_chapter('classic-e553', 'e5530031'), null, 'app: a yes to "18 or over" opens nothing');
select pg_temp.from_app(true);
select is(public.story_is_closed_in_app('adult-e553'), true, 'app: it learns that the work isn''t in the app');
select is(public.story_is_closed_in_app('teen-e553', 'e5530022'), true, 'app: the same for the Adult chapter');
select is(public.story_is_closed_in_app('teen-e553'), false, 'app: not for the 16+ story');
select is(public.story_is_closed_in_app('teen-e553', 'e5530021'), false, 'app: not for its other chapter');
select is(public.story_is_closed_in_app('no-such-story'), false, 'app: nor for an address that doesn''t exist');

/* ---------- 3. A grown-up member on the website: as before ---------- */

select pg_temp.sign_in('07');
select pg_temp.from_app(false);
select is(pg_temp.listed('new'), 'adult, classic, teen', 'website: the new works list all three');
select is(pg_temp.listed('search', 'Lanternwick'), 'adult, classic, teen', 'website: search finds all three');
select is(pg_temp.listed('library', 'reading'), 'adult, teen', 'website: both saved stories are on the shelf');
select is(public.my_library() #>> '{counts,reading}', '2', 'website: the shelf counts two');
select is(pg_temp.named(public.my_library()), 'adult, teen', 'website: the library names both');
select is(public.reading_list('55300000-0000-4000-b000-000000000001') ->> 'story_count', '2',
  'website: the reading list counts two');
select is((select count(*)::integer from public.notifications
    where notifications.user_id = '00000000-0000-4000-8000-000000000007' and notifications.story_id::text like '55300000%'),
  3, 'the reader has three notifications');
select is(pg_temp.named(public.my_notifications()), 'adult, teen', 'website: the notifications name both stories');
select is(pg_temp.named(public.get_writer_profile('adult_writer')), 'adult, classic, teen',
  'website: the writer''s profile shows all three');
select is(public.get_public_story_plan('adult-e553') ->> 'outcome', 'ok', 'website: the shared plan opens');
select isnt(public.get_chapter('adult-e553', 'e5530011') ->> 'body', '', 'website: the chapter''s text comes');
select is(pg_temp.named(public.browse_stories('new', null, page_size => 60)), 'adult, classic, teen',
  'website: the kept row of new works has all three');

/* ---------- 4. The same member in an app ---------- */

select pg_temp.from_app(true);
select is(pg_temp.listed('new'), 'teen', 'app: the new works leave the Adult ones out');
select is(pg_temp.named(public.browse_stories('new', null, page_size => 60)), 'teen', 'app: so does the kept row');
select is(pg_temp.listed('category', 'fiction'), 'teen', 'app: and the category');
select is(pg_temp.listed('classics'), 'none', 'app: and the classics');
select is(pg_temp.listed('search', 'Lanternwick'), 'teen', 'app: and search');
select is(pg_temp.named(public.browse_stories('search', 'Lanternwick')), 'teen', 'app: also through the search page');
select is(pg_temp.listed('library', 'reading'), 'teen', 'app: a saved Adult story leaves the shelf quietly');
select is(public.my_library() #>> '{counts,reading}', '1', 'app: the shelf counts one');
select is(pg_temp.named(public.my_library()), 'teen', 'app: the library doesn''t name it anywhere');
select is(pg_temp.named(public.my_discover_cards()), 'teen', 'app: nor does "Continue reading"');
select is(public.reading_list('55300000-0000-4000-b000-000000000001') ->> 'story_count', '1',
  'app: the reading list counts one');
select is(pg_temp.named(public.reading_list('55300000-0000-4000-b000-000000000001')), 'teen', 'app: and names one');
select is(pg_temp.named(public.my_notifications()), 'teen', 'app: no notification names an Adult story');
select is(public.my_notifications()::text like '%e5530022%', false, 'app: or an Adult chapter');
select is(pg_temp.named(public.get_writer_profile('adult_writer')), 'teen', 'app: the writer''s profile leaves them out');
select is(public.get_writer_profile('adult_writer') #>> '{counts,stories}',
  jsonb_array_length(public.get_writer_profile('adult_writer') -> 'stories')::text, 'app: and counts what it shows');
select is(public.classic_author_page('invented-author-e553'), null, 'app: an author with only Adult works has no page');
select is(public.get_story_page('adult-e553'), null, 'app: no page');
select is(public.get_chapter('adult-e553', 'e5530011'), null, 'app: no chapter by its direct address');
select is(public.get_chapter('teen-e553', 'e5530022'), null, 'app: no Adult chapter in the 16+ story');
select is((select string_agg(chapter ->> 'code', ', ') from jsonb_array_elements(
    public.get_story_page('teen-e553') -> 'chapters') as chapter), 'e5530021',
  'app: and the 16+ story''s page lists only its other chapter');
select is(public.chapter_comments('adult-e553', 'e5530011'), null, 'app: no comments of it');
select is(public.get_public_story_plan('adult-e553') ->> 'outcome', 'not_found', 'app: no shared plan');
select is(public.story_library_state('adult-e553'), null, 'app: no reading place');
select is(public.classic_download('classic-e553'), null, 'app: no download');
select is(public.story_rank_place('adult-e553'), null, 'app: no place in the ranking');
select is((select count(*)::integer from public.genres where genres.slug = 'erotica'), 1,
  'app: a grown-up still sees the 18+ genre in the list a writer picks from');

/* ---------- 5. The writer of an Adult story in an app ---------- */

select pg_temp.sign_in('01');
select isnt(public.get_story_page('adult-e553'), null, 'app: the writer opens their own Adult story');
select is(public.get_chapter('adult-e553', 'e5530011') ->> 'body' like 'word word%', true, 'app: and reads it');
select isnt(public.get_chapter('teen-e553', 'e5530022'), null, 'app: and their own Adult chapter');
select is((select count(*)::integer from public.stories where stories.slug = 'adult-e553'), 1,
  'app: and finds it among their stories');
select is(pg_temp.named(public.get_writer_profile('adult_writer')), 'adult, classic, teen', 'app: and on their own profile');
select is(public.get_public_story_plan('adult-e553') ->> 'outcome', 'ok', 'app: and its plan');
select isnt(public.get_link_preview('adult-e553'), null, 'app: and its preview');
select lives_ok($$ select public.set_my_story_genres('adult-e553', array['erotica']) $$,
  'app: and saves an 18+ genre on it');
select is((select stories.genre_slugs from public.stories where stories.slug = 'adult-e553'), array['erotica'],
  'the genre is saved');
select is(public.story_is_closed_in_app('adult-e553'), false, 'app: it isn''t closed for its writer');

/* ---------- 6. A rating that goes up ---------- */

reset role;
update public.stories set rating = '18_plus' where slug = 'teen-e553';
select pg_temp.sign_in('07');
select pg_temp.from_app(true);
select is(pg_temp.listed('new') || ' ' || pg_temp.listed('library', 'reading'), 'none none',
  'app: a story that becomes Adult leaves the lists and the shelf at once');
select is(public.get_chapter('teen-e553', 'e5530021'), null, 'app: and its chapters');
select pg_temp.from_app(false);
select is(pg_temp.listed('library', 'reading'), 'adult, teen', 'website: both saved stories are still there');

/* ---------- 7. An Adult chapter by a writer known to be under 18 ---------- */

-- The app says as little about it as the website does (Sam, 1 January 2027).
reset role;
update public.stories set rating = '16_plus' where slug = 'teen-e553';
-- The year given at sign-up never changes, so the test switches that rule off for itself.
alter table public.profiles disable trigger profiles_birth_year_never_changes;
update public.profiles set birth_date = null, birth_month = null,
  birth_year = extract(year from public.romania_today())::integer - 15
where id = '00000000-0000-4000-8000-000000000001';
select pg_temp.sign_out();
select pg_temp.from_app(true);
select is(public.story_is_closed_in_app('teen-e553', 'e5530022'), false,
  'app: an Adult chapter by a writer known to be under 18 isn''t named');

select * from finish();
rollback;

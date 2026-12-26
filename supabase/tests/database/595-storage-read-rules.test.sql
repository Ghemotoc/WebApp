-- Database tests for the Storage read rules (STORAGE-1; CLAUDE.md rules 1, 6 and 18).
-- What it proves:
-- - storage_reads_one_file(): yes for reading or signing one named file, no for any other call;
-- - a cover opens for its writer, for readers of the published story and for staff, and not while
--   the story is a draft, private, shared with a class or without a published chapter;
-- - a chapter picture opens only where a published chapter shows it, also a second chapter;
-- - a space's banner opens for whoever sees the space; a class's crest also for a pupil whose
--   certificate carries it;
-- - profile pictures and atlas pictures keep their own rules;
-- - each public read rule has an allowed and a denied case, for a visitor and another member.
-- The parent's copy is in test 244, ratings and blocks in test 293. Test data is rolled back.
begin;

create extension if not exists pgtap with schema extensions;
select plan(36);

create function pg_temp.sign_in(persona_number text) returns void language sql as $$
  select set_config('role', 'authenticated', true), set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-0000000000' || persona_number || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- What Storage says it is doing.
create function pg_temp.storage_call(operation text) returns void language sql as $$
  select set_config('storage.operation', operation, true);
$$;
-- How many of the test's files with this name the caller can read.
create function pg_temp.opens(file_name text) returns integer language sql as $$
  select count(*)::integer from storage.objects where name = 't595/' || file_name || '.webp';
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- Test data, written as postgres ---------- */

-- The writer is adult_writer (…01), the other member blocker (…15), the teacher …07, a pupil
-- teen_17 (…02), who may take part (the March flag is off here).
update public.feature_flags set is_enabled = false where key = 'adults_only';
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, visibility, first_published_at)
select ('59500000-0000-4000-9000-00000000000' || made.place)::uuid, '00000000-0000-4000-8000-000000000001',
  'poveste-595-' || made.place, 'Poveste ' || made.place, 'ro', (select id from public.categories where slug = 'fiction'),
  'all_ages'::public.story_rating, made.visibility::public.story_visibility, made.published_at
from (values ('1', 'public', now()), ('2', 'public', null), ('3', 'private', now()), ('4', 'unlisted', now()))
  as made (place, visibility, published_at);
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status,
  published_title, published_body, published_word_count, first_published_at)
select ('59500000-0000-4000-a000-0000000000' || made.place)::uuid, ('59500000-0000-4000-9000-00000000000' || made.story)::uuid,
  '00000000-0000-4000-8000-000000000001', 't5950' || made.place || 'x', made.position, 'Capitol', 'x', 2,
  made.status::public.chapter_status, made.title, made.body, case when made.body is null then null else 2 end,
  case when made.body is null then null else now() end
from (values
  ('11', '1', 1, 'published', 'Unu', '![Un far](picture:59500000-0000-4000-b000-000000000011)'),
  ('12', '1', 2, 'draft', null, null),
  ('21', '2', 1, 'draft', null, null),
  ('31', '3', 1, 'published', 'Unu', '![O casă](picture:59500000-0000-4000-b000-000000000031)'),
  ('41', '4', 1, 'published', 'Unu', '![Ploaie](picture:59500000-0000-4000-b000-000000000012)'))
  as made (place, story, position, status, title, body);

-- An open class with a banner and a crest, and a public space with a banner.
insert into public.spaces (id, user_id, slug, name, name_key, description, rules, kind, age_group, readers, joining, posting)
values ('59500000-0000-4000-c000-000000000001', '00000000-0000-4000-8000-000000000007', 'clasa-595', 'Clasa 595', 'clasa 595', 'd', 'r',
    'class', '16_plus', 'members', 'approve', 'members'),
  ('59500000-0000-4000-c000-000000000002', '00000000-0000-4000-8000-000000000001', 'cerc-595', 'Cerc 595', 'cerc 595', 'd', 'r',
    'open', '16_plus', 'everybody', 'open', 'members');

insert into public.picture_checks (id, user_id, bucket, path, kind, story_id, chapter_id, status)
select ('59500000-0000-4000-b000-0000000000' || made.place)::uuid, ('00000000-0000-4000-8000-0000000000' || made.owner)::uuid,
  made.bucket, 't595/' || made.name || '.webp', made.kind::public.picture_kind, made.story_id::uuid, made.chapter_id::uuid, 'passed'
from (values
  ('01', '01', 'covers', 'cover-public', 'cover', '59500000-0000-4000-9000-000000000001', null),
  ('02', '01', 'covers', 'cover-draft', 'cover', '59500000-0000-4000-9000-000000000002', null),
  ('03', '01', 'covers', 'cover-private', 'cover', '59500000-0000-4000-9000-000000000003', null),
  ('04', '01', 'covers', 'cover-link', 'cover', '59500000-0000-4000-9000-000000000004', null),
  ('11', '01', 'chapter-images', 'picture-published', 'chapter_picture', '59500000-0000-4000-9000-000000000001', '59500000-0000-4000-a000-000000000011'),
  -- Uploaded in a chapter that is still a draft, and shown in a published chapter of another story.
  ('12', '01', 'chapter-images', 'picture-reused', 'chapter_picture', '59500000-0000-4000-9000-000000000001', '59500000-0000-4000-a000-000000000012'),
  ('13', '01', 'chapter-images', 'picture-draft', 'chapter_picture', '59500000-0000-4000-9000-000000000001', '59500000-0000-4000-a000-000000000012'),
  ('31', '01', 'chapter-images', 'picture-private', 'chapter_picture', '59500000-0000-4000-9000-000000000003', '59500000-0000-4000-a000-000000000031'),
  ('51', '07', 'space-banners', 'banner-class', 'space_banner', null, null),
  ('52', '07', 'space-banners', 'crest-class', 'certificate_crest', null, null),
  ('53', '01', 'space-banners', 'banner-open', 'space_banner', null, null),
  ('54', '01', 'space-banners', 'banner-unused', 'space_banner', null, null),
  ('61', '01', 'avatars', 'avatar', 'avatar', null, null))
  as made (place, owner, bucket, name, kind, story_id, chapter_id);
insert into storage.objects (bucket_id, name, owner_id)
select picture_checks.bucket, picture_checks.path, picture_checks.user_id::text
from public.picture_checks where picture_checks.path like 't595/%';
update public.spaces set banner_picture_id = '59500000-0000-4000-b000-000000000051',
  crest_picture_id = '59500000-0000-4000-b000-000000000052' where slug = 'clasa-595';
update public.spaces set banner_picture_id = '59500000-0000-4000-b000-000000000053' where slug = 'cerc-595';

/* ---------- 1. One named file ---------- */

select pg_temp.sign_out();
select ok(not public.storage_reads_one_file(), 'no without a Storage call');
select is((select array_agg(public.storage_reads_one_file() order by place) from unnest(array[
    'storage.object.get_authenticated', 'storage.object.get_authenticated_info', 'storage.object.sign', 'object.sign'])
    with ordinality as calls (operation, place), lateral pg_temp.storage_call(operation)),
  array[true, true, true, true], 'yes for reading or signing one file, with or without "storage."');
select is((select array_agg(public.storage_reads_one_file() order by place) from unnest(array[
    'storage.object.list', 'storage.object.list_v2', 'storage.object.sign_many', 'storage.s3.object.list', ''])
    with ordinality as calls (operation, place), lateral pg_temp.storage_call(operation)),
  array[false, false, false, false, false], 'no for any other call');
select pg_temp.storage_call('storage.object.list');
select is(pg_temp.opens('cover-public') + pg_temp.opens('picture-published') + pg_temp.opens('banner-open')
  + pg_temp.opens('avatar'), 0, 'denied: the public rules answer only for one named file');
select pg_temp.sign_in('01');
select is(pg_temp.opens('cover-draft'), 1, 'allowed: the uploader''s own rule is unchanged');

/* ---------- 2. Covers ---------- */

select pg_temp.storage_call('storage.object.sign');
select pg_temp.sign_out();
select is(pg_temp.opens('cover-public'), 1, 'allowed: a visitor opens a published story''s cover');
select is(pg_temp.opens('cover-link'), 1, 'allowed: and that of a story shared by its link');
select is(pg_temp.opens('cover-draft'), 0, 'denied: a visitor, a draft''s cover');
select is(pg_temp.opens('cover-private'), 0, 'denied: a visitor, a private story''s cover');
select pg_temp.sign_in('15');
select is(pg_temp.opens('cover-public'), 1, 'allowed: another member, a published story''s cover');
select is(pg_temp.opens('cover-draft'), 0, 'denied: another member, a draft''s cover');
select is(pg_temp.opens('cover-private'), 0, 'denied: another member, a private story''s cover');
select pg_temp.sign_in('01');
select is(pg_temp.opens('cover-draft') + pg_temp.opens('cover-private'), 2, 'allowed: the writer, both');
select pg_temp.sign_in('10');
select is(pg_temp.opens('cover-draft'), 1, 'allowed: staff who may open stories');

/* ---------- 3. Chapter pictures ---------- */

select pg_temp.sign_out();
select is(pg_temp.opens('picture-published'), 1, 'allowed: a visitor, a picture in a published chapter');
select is(pg_temp.opens('picture-reused'), 1, 'allowed: also when it was uploaded in another chapter');
select is(pg_temp.opens('picture-draft'), 0, 'denied: a visitor, a picture only a draft has');
select is(pg_temp.opens('picture-private'), 0, 'denied: a visitor, a private story''s picture');
select pg_temp.sign_in('15');
select is(pg_temp.opens('picture-published'), 1, 'allowed: another member, a published chapter''s picture');
select is(pg_temp.opens('picture-draft') + pg_temp.opens('picture-private'), 0, 'denied: another member, the other two');
select pg_temp.sign_in('01');
select is(pg_temp.opens('picture-draft') + pg_temp.opens('picture-private'), 2, 'allowed: the writer');
select pg_temp.sign_in('10');
select is(pg_temp.opens('picture-draft'), 1, 'allowed: moderation staff');
select pg_temp.as_postgres();
update public.chapters set status = 'draft' where code = 't595011x';
select pg_temp.sign_in('15');
select is(pg_temp.opens('picture-published'), 0, 'denied: once the chapter is taken back to a draft');

/* ---------- 4. Spaces ---------- */

select pg_temp.sign_out();
select is(pg_temp.opens('banner-open'), 1, 'allowed: a visitor, an open space''s banner');
select is(pg_temp.opens('banner-class') + pg_temp.opens('crest-class'), 0, 'denied: a visitor, a class''s banner and crest');
select is(pg_temp.opens('banner-unused'), 0, 'denied: a banner no space uses');
select pg_temp.sign_in('15');
select is(pg_temp.opens('banner-class') + pg_temp.opens('crest-class'), 0, 'denied: a member outside the class');
select pg_temp.sign_in('07');
select is(pg_temp.opens('banner-class') + pg_temp.opens('crest-class'), 2, 'allowed: the teacher');
select pg_temp.as_postgres();
insert into public.space_members (space_id, user_id, status, joined_at)
values ('59500000-0000-4000-c000-000000000001', '00000000-0000-4000-8000-000000000002', 'active', now());
update public.profiles set age_check_result = '13_or_over' where handle = 'teen_17';
select pg_temp.sign_in('02');
select is(pg_temp.opens('banner-class'), 1, 'allowed: a pupil of the class');
select pg_temp.as_postgres();
insert into public.certificates (user_id, space_id, teacher_user_id, programme_name, result, code, class_name, teacher_name,
  look_seal, crest_picture_id)
values ('00000000-0000-4000-8000-000000000002', '59500000-0000-4000-c000-000000000001',
  '00000000-0000-4000-8000-000000000007', 'Atelier', 'participant', 'T595-0001', 'Clasa 595', 'profesor',
  'crest', '59500000-0000-4000-b000-000000000052');
delete from public.space_members where user_id = '00000000-0000-4000-8000-000000000002'
  and space_id = '59500000-0000-4000-c000-000000000001';
select pg_temp.sign_in('02');
select is(pg_temp.opens('banner-class'), 0, 'denied: a pupil who left the class');
select is(pg_temp.opens('crest-class'), 1, 'allowed: the crest on that pupil''s certificate');

/* ---------- 5. Pictures with no page of their own, and the internal functions ---------- */

select pg_temp.sign_out();
select is(pg_temp.opens('avatar'), 1, 'allowed: a visitor, a profile picture');
select pg_temp.storage_call('storage.object.get_authenticated');
select is(pg_temp.opens('avatar'), 1, 'allowed: also reading the file itself');
select is((select count(*)::integer from pg_policies where schemaname = 'storage' and tablename = 'objects'
    and cmd = 'SELECT' and 'anon' = any (roles) and qual not like '%storage_reads_one_file()%'), 0,
  'every read rule open to visitors answers for one named file');
select is((select count(*)::integer from pg_policies where schemaname = 'storage' and tablename = 'objects'
    and cmd = 'SELECT' and 'anon' = any (roles)), 11, 'and there are eleven of them, the tenth for a banned person''s own copy (S1-E13-10), the last for portraits (S1-E5-33)');
select pg_temp.as_postgres();
select is((select count(*)::integer
    from unnest(array['public.story_cover_may_show(uuid)', 'public.chapter_picture_may_show(public.picture_checks)',
      'public.chapter_shows_picture(uuid,uuid)', 'public.space_picture_may_show(uuid)',
      'public.picture_page_may_show(public.picture_checks)']) as named
    cross join unnest(array['anon', 'authenticated']) as caller
    where has_function_privilege(caller, named, 'execute')), 0, 'the five inner rules are internal');

select * from finish();
rollback;

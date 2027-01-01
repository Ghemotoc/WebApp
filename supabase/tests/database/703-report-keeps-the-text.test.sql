-- Database tests for the text a case keeps (story S1-E10-40; Nora, SAFETY, Vera, PRIVACY, and Laura,
-- LEGAL, 26 Dec 2026).
-- What it proves:
-- - with the switch off nothing is kept, and nothing is added later for a report made before;
-- - every kind of item that can be reported gives words, and they stay when the item is deleted;
-- - a change between two reports keeps both texts, also when the same person sends the same report
--   again; the same words are kept once;
-- - a public notice and a case after many downvotes keep the text too;
-- - a copy that fails never stops a report;
-- - no email address, date of birth, IP address, draft or older version is ever kept;
-- - policy case_kept_texts_no_client: nobody reads the table; only staff who may see the case at that
--   moment read the words, so a case moved to safeguarding closes; a private message is logged;
-- - the evidence pack has the kept text and the text of now, and Translate gets the kept text first;
-- - every limit: 6 months after no action, a reversed decision or an order; with the case otherwise;
--   longer for an open appeal or an authority's request; at once with the evidence.
-- - a decision can name the earlier words it is about; the person reads them with their day, and words
--   that aren't in the kept text, a private message or an order's words are refused.
-- Personas: adult_writer (…01), teen_17 (…02), blocker (…15), blocked (…16), moderator (…10),
-- support (…11) and owner (…08). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(64);

create function pg_temp.member(suffix text) returns uuid language sql immutable as $$
  select ('00000000-0000-4000-8000-0000000000' || suffix)::uuid;
$$;
create function pg_temp.sign_in(suffix text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object('sub', pg_temp.member(suffix), 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
             'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The items of this test: one for each kind.
create temp table items (kind public.reportable_type primary key, id uuid not null default gen_random_uuid());
grant select on items to authenticated;
create function pg_temp.item(wanted public.reportable_type) returns uuid language sql as $$ select id from items where kind = wanted $$;
-- The open or decided case about an item of this test.
create function pg_temp.case_of(wanted public.reportable_type) returns uuid language sql security definer as $$
  select cases.id from public.cases where cases.item_type = wanted and cases.item_id = pg_temp.item(wanted)
  order by cases.created_at desc limit 1;
$$;
-- How many versions a case holds, and the words of one field in the newest version.
create function pg_temp.versions(wanted public.reportable_type) returns integer language sql security definer as $$
  select count(*)::integer from public.case_kept_texts where case_id = pg_temp.case_of(wanted);
$$;
create function pg_temp.kept_word(wanted public.reportable_type, wanted_field text) returns text language sql security definer as $$
  select line ->> 'words' from (
    select words from public.case_kept_texts where case_id = pg_temp.case_of(wanted) order by kept_at desc limit 1) as newest,
    jsonb_array_elements(newest.words) as line
  where line ->> 'field' = wanted_field order by (line ->> 'is_reported') desc nulls last limit 1;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

update public.feature_flags set is_enabled = false where key in ('adults_only', 'keep_reported_text');
-- The seed holds cases already; this test counts its own.
select public.delete_moderation_case(cases.id) from public.cases where item_id in (pg_temp.member('01'), pg_temp.member('16'));

/* ---------- Setup: one item of every kind, by adult_writer unless a table needs someone else ---------- */

insert into items (kind) select unnest(enum_range(null::public.reportable_type));
update items set id = pg_temp.member('01') where kind = 'profile';
update public.profiles set bio = 'The first bio.', signature = 'A signature.' where id = pg_temp.member('01');
insert into public.stories (id, user_id, slug, title, blurb, content_note, play_cast, language_code, category_id, rating,
    completion_status, first_published_at, last_chapter_published_at)
  select pg_temp.item('story'), pg_temp.member('01'), 'kept703-1', 'Kept story', 'The first blurb.', 'Mentions war.',
    '[{"name": "Ana", "note": "a sailor"}]', 'en', (select id from public.categories where slug = 'fiction'), 'all_ages',
    'ongoing', now(), now();
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status,
    published_title, published_body, published_word_count, first_published_at)
  values (pg_temp.item('chapter'), pg_temp.item('story'), pg_temp.member('01'), 'kept7031', 1, 'Draft title', 'Draft words 703.',
    3, 'published', 'Chapter one', 'The first chapter text.', 4, now());
insert into public.comments (id, user_id, chapter_id, body)
  values (pg_temp.item('comment'), pg_temp.member('01'), pg_temp.item('chapter'), 'The first comment.');
insert into public.picture_checks (id, user_id, bucket, path, kind, status, file_sha256)
  values (pg_temp.item('picture'), pg_temp.member('01'), 'covers', '70300000/1.jpg', 'cover', 'approved', repeat('a', 64));
insert into public.chapter_embeds (id, user_id, chapter_id, service, media_path, source_url, title, author_name)
  values (pg_temp.item('embed'), pg_temp.member('01'), pg_temp.item('chapter'), 'youtube', 'aaaaaaaaaaa',
    'https://www.youtube.com/watch?v=aaaaaaaaaaa', 'A song', 'A singer');
insert into public.story_characters (id, story_id, user_id, name, sheet)
  values (pg_temp.item('atlas_item'), pg_temp.item('story'), pg_temp.member('01'), 'Ana', '{}');
insert into public.messages (id, conversation_id, user_id, body, created_at)
  values (pg_temp.item('message'), '00000000-0000-4000-a000-000000000901', pg_temp.member('01'), 'The reported message.',
    now() + interval '1 hour');
insert into public.spaces (id, user_id, slug, name, name_key, description, rules, welcome_note, age_group)
  values (pg_temp.item('space'), pg_temp.member('01'), 'kept-space-703', 'Kept space', 'kept space', 'About boats.', 'Be kind.', 'Welcome aboard.', '16_plus');
insert into public.forum_threads (id, user_id, forum_id, title)
  select pg_temp.item('forum_thread'), pg_temp.member('01'), forums.id, 'Kept thread' from public.forums order by forums.created_at, forums.id limit 1;
insert into public.forum_posts (id, user_id, thread_id, post_number, body)
  values (gen_random_uuid(), pg_temp.member('01'), pg_temp.item('forum_thread'), 1, 'The first post.'),
         (pg_temp.item('forum_post'), pg_temp.member('01'), pg_temp.item('forum_thread'), 2, 'The second post.');
insert into public.space_join_notes (id, user_id, space_id, note)
  values (pg_temp.item('space_join_note'), pg_temp.member('01'), pg_temp.item('space'), 'Let me in.');
insert into public.reading_lists (id, user_id, name) values (pg_temp.item('reading_list'), pg_temp.member('01'), 'Kept list');
insert into public.class_point_gifts (id, user_id, space_id, chapter_id, receiver_user_id, week_start, points, note)
  values (pg_temp.item('class_point_note'), pg_temp.member('16'), pg_temp.item('space'), pg_temp.item('chapter'),
    pg_temp.member('01'), current_date, 2, 'Points for this.');
insert into public.class_teacher_points (id, user_id, space_id, pupil_user_id, points, chapter_id, note)
  values (pg_temp.item('class_teacher_note'), pg_temp.member('07'), pg_temp.item('space'), pg_temp.member('01'), 5,
    pg_temp.item('chapter'), 'A note from the teacher.');
insert into public.class_competitions (id, user_id, space_id, name, starts_on, ends_on, starts_at, ends_at)
  values (pg_temp.item('class_competition'), pg_temp.member('01'), pg_temp.item('space'), 'Kept contest', current_date,
    current_date + 7, now(), now() + interval '7 days');
insert into public.story_series (id, user_id, name, slug)
  values (pg_temp.item('story_series'), pg_temp.member('01'), 'Kept series', 'kept-series-703');
-- A chapter shared before it is published and an answer to it (S1-E3-24).
insert into public.first_reader_copies (id, user_id, story_id, chapter_id, story_title, chapter_title, chapter_place,
    language_code, body, layout, poem_alignment, show_line_numbers, rating, questions)
  values (pg_temp.item('shared_draft'), pg_temp.member('01'), pg_temp.item('story'), pg_temp.item('chapter'), 'Kept story',
    'Shared chapter', '{"position": 1}', 'en', 'The shared words.', 'prose', 'left', false, 'all_ages', array['One?', 'Two?', 'Three?']);
insert into public.first_reader_answers (id, sent_id, user_id, writer_user_id, copy_id, first_reader_id, story_id, chapter_id, story_title,
    chapter_place, question_number, question, body)
  values (pg_temp.item('first_reader_answer'), gen_random_uuid(), pg_temp.member('16'), pg_temp.member('01'),
    pg_temp.item('shared_draft'), gen_random_uuid(), pg_temp.item('story'), pg_temp.item('chapter'), 'Kept story', '{"position": 1}', 1, 'One?', 'The answer.');

/* ---------- 1. The switch ---------- */

select is((select is_enabled from public.feature_flags where key = 'keep_reported_text'), false, 'the switch is off');
select pg_temp.sign_in('15');
select lives_ok($$ select public.report_item('comment', pg_temp.item('comment')::text, 'spam') $$, 'a report arrives with the switch off');
select pg_temp.as_owner();
select is(pg_temp.versions('comment'), 0, 'with the switch off nothing is kept');
select pg_temp.sign_in('10');
select is(public.admin_case_kept_text(pg_temp.case_of('comment')), null, 'and the case page gets nothing, so it stays as it was');
select pg_temp.as_owner();
update public.feature_flags set is_enabled = true where key = 'keep_reported_text';
select is(pg_temp.versions('comment'), 0, 'turning it on adds nothing to a report made before (Laura)');
select pg_temp.sign_in('10');
select is(public.admin_case_kept_text(pg_temp.case_of('comment')) -> 'kept', '[]'::jsonb,
  'the case page then hears that no copy was kept');
select is(public.admin_case_kept_text(pg_temp.case_of('comment')) ->> 'has_changed', 'false', 'and nothing says that it changed');
select pg_temp.as_owner();
select public.delete_moderation_case(pg_temp.case_of('comment'));

/* ---------- 1b. A new report after a decision opens a case, whatever the switch says ---------- */

update public.feature_flags set is_enabled = false where key = 'keep_reported_text';
create function pg_temp.report_comment() returns text language sql as $$
  select report_reference from public.report_item('comment', pg_temp.item('comment')::text, 'spam');
$$;
create temp table comment_reports (sent text primary key, reference text);
grant select, insert on comment_reports to authenticated;
select pg_temp.sign_in('15');
insert into comment_reports values ('first', pg_temp.report_comment());
insert into comment_reports values ('double click', pg_temp.report_comment());
select pg_temp.as_owner();
select is((select count(distinct reference)::integer from comment_reports), 1,
  'a double click on an open case gives the same number');
select is((select count(*)::integer || ' ' || max(report_count) from public.cases where item_id = pg_temp.item('comment')), '1 1',
  'and one case with one report');
select pg_temp.sign_in('10');
select public.admin_decide_case(pg_temp.case_of('comment'), 'no_action', 'Nothing wrong.');
select pg_temp.sign_in('15');
insert into comment_reports values ('after the decision', pg_temp.report_comment());
insert into comment_reports values ('its double click', pg_temp.report_comment());
select pg_temp.as_owner();
select is((select string_agg(cases.status::text, ',' order by cases.status) from public.cases where item_id = pg_temp.item('comment')),
  'open,decided', 'after a decision the same report opens a new case, also within the day (Nora)');
select is((select count(distinct reference)::integer from comment_reports), 2, 'with a number of its own, and only one');
select public.delete_moderation_case(cases.id) from public.cases where item_id = pg_temp.item('comment');
update public.feature_flags set is_enabled = true where key = 'keep_reported_text';

/* ---------- 2. Every kind keeps its words, also after the item is deleted ---------- */

select is_empty(
  $$ select kind from items where jsonb_array_length(public.case_item_words(kind, id)) = 0 $$,
  'every kind that can be reported gives words');
select is_empty(
  $$ select kind from items where public.case_item_content(jsonb_populate_record(null::public.cases,
       jsonb_build_object('item_type', kind, 'item_id', id))) is null $$,
  'and the evidence pack has something for every kind, a series too');
-- A case for each kind but the ones the next parts report themselves.
insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at)
  select 'K-' || kind, pg_temp.member('01'), kind, id, 'report', 'two_days', now() from items
  where kind not in ('profile', 'comment', 'forum_post');
select is((select count(*)::integer from public.case_kept_texts where report_reference like 'K-%'), 16,
  'a case that opens keeps the words, whatever opened it');
select is((select string_agg(line ->> 'field', ',' order by place) from public.case_kept_texts,
    jsonb_array_elements(words) with ordinality as lines (line, place) where case_id = pg_temp.case_of('story')),
  'title,blurb,content_note,rating,play_cast', 'a story keeps its own words and settings, no chapter');
select is(pg_temp.kept_word('chapter', 'text'), 'The first chapter text.', 'a chapter keeps the published text, never the draft');
select is(pg_temp.kept_word('forum_thread', 'text'), 'The first post.', 'a thread keeps its first post');
select is(pg_temp.kept_word('picture', 'file_address'), 'covers/70300000/1.jpg', 'a picture keeps only its address');
select is(pg_temp.kept_word('space', 'welcome_note'), 'Welcome aboard.', 'a space keeps its welcome note');

-- Everything a member or a job can delete goes; the kept words stay.
delete from public.story_characters where id = pg_temp.item('atlas_item');
delete from public.class_teacher_points where id = pg_temp.item('class_teacher_note');
delete from public.class_point_gifts where id = pg_temp.item('class_point_note');
delete from public.class_competitions where id = pg_temp.item('class_competition');
delete from public.story_series where id = pg_temp.item('story_series');
delete from public.chapter_embeds where id = pg_temp.item('embed');
delete from public.reading_lists where id = pg_temp.item('reading_list');
delete from public.space_join_notes where id = pg_temp.item('space_join_note');
delete from public.messages where id = pg_temp.item('message');
update public.stories set deleted_at = now() where id = pg_temp.item('story');
select is((select count(*)::integer from public.case_kept_texts where report_reference like 'K-%'), 16,
  'the words stay when the item is deleted');
select is_empty(
  $$ select kind from items where kind in ('atlas_item', 'class_teacher_note', 'class_point_note', 'class_competition',
       'story_series', 'embed', 'reading_list', 'space_join_note', 'message', 'story', 'chapter', 'picture')
     and not public.case_item_is_deleted(kind, id) $$,
  'and each of them counts as deleted, a chapter with its story and a picture without its file too');
select ok(not public.case_item_is_deleted('comment', pg_temp.item('comment')), 'an item that is there doesn''t');
update public.stories set deleted_at = null where id = pg_temp.item('story');

/* ---------- 3. A change between two reports ---------- */

select pg_temp.sign_in('15');
select lives_ok($$ select public.report_item('profile', 'adult_writer', 'harassment') $$, 'blocker reports the profile');
select pg_temp.as_owner();
select is(pg_temp.versions('profile'), 1, 'the profile is kept once, although a case and its report both ask');
update public.profiles set bio = 'A harmless bio.' where id = pg_temp.member('01');
select pg_temp.sign_in('15');
select lives_ok($$ select public.report_item('profile', 'adult_writer', 'harassment') $$,
  'the same person reports it again within the day, with the same reason');
select pg_temp.as_owner();
select is((select array_agg(line ->> 'words' order by kept_at) from public.case_kept_texts, jsonb_array_elements(words) as line
    where case_id = pg_temp.case_of('profile') and line ->> 'field' = 'bio'),
  array['The first bio.', 'A harmless bio.'], 'both texts are there (Nora)');
select pg_temp.sign_in('02');
select public.report_item('profile', 'adult_writer', 'spam');
select pg_temp.as_owner();
select is(pg_temp.versions('profile'), 2, 'a third report of the same words adds nothing');
select ok((select bool_and(words::text !~* '(@|birth|1990|sha256|ip_)' and words::text !~ 'Draft words 703')
           from public.case_kept_texts),
  'no email address, date of birth, IP address, fingerprint or draft is ever kept (Vera)');

/* ---------- 4. Cases that no report opens, and a copy that fails ---------- */

insert into public.public_notices (id, kind, reason, content_url, item_type, item_id, owner_user_id, explanation,
    good_faith_confirmed, notifier_name, notifier_email, language, reference)
  values ('70300000-0000-4000-9000-000000000001', 'notice', 'harassment', 'https://example.com/c', 'comment',
    pg_temp.item('comment'), pg_temp.member('01'), 'It is cruel.', true, 'Someone', 'someone@example.com', 'en', 'N-703001');
update public.public_notices set case_id = public.attach_notice_to_case(public_notices)
  where id = '70300000-0000-4000-9000-000000000001';
select is(pg_temp.kept_word('comment', 'text'), 'The first comment.', 'a public notice keeps the text');
update public.comments set body = 'A kind comment.' where id = pg_temp.item('comment');
insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at)
  values ('V-703', pg_temp.member('01'), 'forum_post', pg_temp.item('forum_post'), 'downvotes', 'two_days', now());
select is(pg_temp.kept_word('forum_post', 'text'), 'The second post.', 'a case after many downvotes keeps it too');

-- A copy that can't be saved: the table refuses every row for a moment.
select public.delete_moderation_case(pg_temp.case_of('comment'));
alter table public.case_kept_texts add constraint refuse_all_703 check (false) not valid;
select pg_temp.sign_in('16');
select matches((select report_reference from public.report_item('comment', pg_temp.item('comment')::text, 'spam')), '^R-',
  'when the copy fails the report still arrives');
select pg_temp.as_owner();
select isnt(pg_temp.case_of('comment'), null, 'and its case opens');
select is(pg_temp.versions('comment'), 0, 'without a copy');
alter table public.case_kept_texts drop constraint refuse_all_703;

/* ---------- 5. Who may read it ---------- */

select pg_temp.sign_in('10');
select is((select count(*)::integer from public.case_kept_texts), 0,
  'denied: case_kept_texts_no_client: a moderator reads nothing straight from the table');
select is((select jsonb_array_length(seen -> 'kept') || ' ' || (seen ->> 'has_changed') || ' ' || (seen ->> 'is_deleted')
    from (select public.admin_case_kept_text(pg_temp.case_of('profile')) as seen) as answer),
  '2 true false', 'allowed: case_kept_texts_no_client: a moderator reads both versions through the case, marked as changed');
select is(public.admin_case_kept_text(pg_temp.case_of('forum_thread')) ->> 'has_changed', 'false',
  'a text nobody changed isn''t marked');
select is((select (seen ->> 'is_deleted') || ' ' || jsonb_array_length(seen -> 'now') from
    (select public.admin_case_kept_text(pg_temp.case_of('message')) as seen) as answer), 'true 0', 'a deleted message says so');
select pg_temp.as_owner();
select is((select count(*)::integer from public.audit_log where action = 'sensitive_read.case_message'
    and target_id = pg_temp.item('message')::text and to_jsonb(audit_log)::text not like '%reported message%'), 1,
  'opening a kept private message is logged, without its words');
select pg_temp.sign_in('11');
select throws_ok($$ select public.admin_case_kept_text(pg_temp.case_of('profile')) $$, '42501', null, 'denied: support staff');
select pg_temp.sign_in('01');
select throws_ok($$ select public.admin_case_kept_text(pg_temp.case_of('profile')) $$, '42501', null, 'denied: the member it is about');
select pg_temp.sign_in('15');
select throws_ok($$ select public.admin_case_kept_text(pg_temp.case_of('profile')) $$, '42501', null, 'denied: the person who reported');
select pg_temp.as_owner();
update public.cases set is_safeguarding = true where id = pg_temp.case_of('forum_thread');
delete from public.staff_permissions where user_id = pg_temp.member('10');
select pg_temp.sign_in('10');
select throws_ok($$ select public.admin_case_kept_text(pg_temp.case_of('forum_thread')) $$, '42501', null,
  'denied: a moderator without the safeguarding permission, once the case is moved (Nora)');

/* ---------- 6. The evidence pack and the Translate button ---------- */

select pg_temp.as_owner();
insert into public.staff_permissions (user_id, permission, granted_by_user_id)
  values (pg_temp.member('10'), 'safeguarding', pg_temp.member('08'));
select pg_temp.sign_in('10');
select is((select jsonb_array_length(pack #> '{item,kept_texts}') || ' ' || (pack #>> '{item,text_now,is_deleted}') || ' '
      || (pack #> '{item,text_now}' ? 'read_at')::text
    from (select public.admin_build_evidence_pack(pg_temp.case_of('profile'), 'For the police.') as pack) as built),
  '2 false true', 'the evidence pack holds the kept texts and the text of now, with its date');
select pg_temp.as_owner();
select is((select string_agg(part ->> 'text' || '/' || (part ->> 'is_reported'), ' | ' order by place)
    from public.cases, jsonb_array_elements(public.case_translation_parts(cases)) with ordinality as parts (part, place)
    where cases.id = pg_temp.case_of('forum_post')), 'The second post./true', 'Translate gets the kept text');
update public.forum_posts set body = 'A new second post.' where id = pg_temp.item('forum_post');
select is((select string_agg(part ->> 'text' || '/' || (part ->> 'is_reported'), ' | ' order by place)
    from public.cases, jsonb_array_elements(public.case_translation_parts(cases)) with ordinality as parts (part, place)
    where cases.id = pg_temp.case_of('forum_post')),
  'The second post./true | A new second post./false', 'and after a change the kept text first, then the text of now');

/* ---------- 6b. The words a decision is about ---------- */

-- The profile's first version, with "The first bio.".
create function pg_temp.first_kept(wanted public.reportable_type) returns uuid language sql security definer as $$
  select id from public.case_kept_texts where case_id = pg_temp.case_of(wanted) order by kept_at limit 1;
$$;
grant execute on function pg_temp.first_kept(public.reportable_type) to authenticated;
select pg_temp.sign_in('10');
select throws_ok($$ select public.admin_decide_case(pg_temp.case_of('profile'), 'warn', 'Note.', null, 'Words.',
    pg_temp.first_kept('profile'), 'Something else.') $$, '23514', 'These words are not in the text that was reported.',
  'words that were never there can''t be quoted');
select throws_ok($$ select public.admin_decide_case(pg_temp.case_of('profile'), 'warn', 'Note.', null, 'Words.',
    pg_temp.first_kept('forum_post'), 'The second post.') $$, '23514', 'These words are not in the text that was reported.',
  'nor the words of another case');
select throws_ok($$ select public.admin_decide_case(pg_temp.case_of('profile'), 'warn', 'Note.', null, 'Words.',
    pg_temp.first_kept('profile'), '  ') $$, '23514', 'These words are not in the text that was reported.',
  'nor a version without words');
select throws_ok($$ select public.admin_decide_case(pg_temp.case_of('profile'), 'no_action', 'Note.', null, null,
    pg_temp.first_kept('profile'), 'The first bio.') $$, '23514', 'Describe these words in the message instead of quoting them.',
  'no action quotes nothing, because nobody gets a statement');
select throws_ok($$ select public.admin_decide_case(pg_temp.case_of('message'), 'warn', 'Note.', null, 'Words.',
    pg_temp.first_kept('message'), 'The reported message.') $$, '23514',
  'Describe these words in the message instead of quoting them.', 'a private message is never quoted (Vera)');
select is((select status::text from public.cases where id = pg_temp.case_of('profile')), 'open', 'a refused quote decides nothing');
select lives_ok($$ select public.admin_decide_case(pg_temp.case_of('profile'), 'warn', 'Note.', null, 'Words.',
    pg_temp.first_kept('profile'), E' The first\n bio. ') $$, 'the words that were reported can be, whatever their spaces');
select pg_temp.sign_in('01');
select is((select (said ->> 'kept_text_words') || ' ' || (said ->> 'kept_text_at' is not null)::text
    from jsonb_array_elements(public.my_statements()) as said where said ->> 'kept_text_words' is not null),
  E'The first\n bio. true', 'the person reads those words and their day');
select ok((select bool_and(said::text !~ '(blocker|teen_17)') from jsonb_array_elements(public.my_statements()) as said),
  'and nothing says who reported (Laura)');
select pg_temp.sign_in('10');
select public.admin_decide_case(pg_temp.case_of('forum_post'), 'warn', 'Note.', null, 'Words.');
select pg_temp.as_owner();
select is((select kept_text_words from public.statements_of_reasons where case_id = pg_temp.case_of('forum_post')), null,
  'a decision without a quote stays as it was');
update public.cases set source = 'authority_order' where id = pg_temp.case_of('space');
select pg_temp.sign_in('10');
select throws_ok($$ select public.admin_decide_case(pg_temp.case_of('space'), 'warn', 'Note.', null, 'Words.',
    pg_temp.first_kept('space'), 'About boats.') $$, '23514', 'Describe these words in the message instead of quoting them.',
  'the words of an authority''s order are described, not repeated');
-- Safeguarding cases (Nora): the check itself, on one case that changes.
create function pg_temp.may_quote_space() returns boolean language plpgsql as $$
begin
  perform public.require_quote_of_kept_text(cases, 'warn', pg_temp.first_kept('space'), 'About boats.')
  from public.cases where cases.id = pg_temp.case_of('space');
  return true;
exception when check_violation then
  return false;
end;
$$;
select pg_temp.as_owner();
update public.cases set source = 'report', top_reason = 'harassment' where id = pg_temp.case_of('space');
select ok(pg_temp.may_quote_space(), 'an ordinary harassment case can be quoted');
select pg_temp.sign_in('10');
select public.admin_mark_safeguarding(pg_temp.case_of('space'), 'A child may be at risk.');
select pg_temp.as_owner();
select ok(not pg_temp.may_quote_space(), 'the same case can''t once a moderator moved it to safeguarding');
update public.cases set is_safeguarding = false, top_reason = 'threat_to_minor' where id = pg_temp.case_of('space');
select ok(not pg_temp.may_quote_space(), 'nor a case about a threat to a minor');

/* ---------- 7. How long it stays ---------- */

-- A decided case about a story, with a kept text; "wait" is what keeps it longer, if anything.
create function pg_temp.decided(label text, decision public.moderation_action, age interval,
  case_source public.case_source default 'report', keep_for interval default null) returns void language sql as $$
  with opened as (
    insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at, status, decision, decided_at,
      decided_by_user_id, preserve_until)
    values ('L-' || label, pg_temp.member('01'), 'story', pg_temp.item('story'), case_source, 'two_days', now(), 'decided',
      decision, now() - age, pg_temp.member('10'), now() + keep_for) returning id)
  insert into public.case_kept_texts (user_id, case_id, report_reference, words, words_hash)
  select pg_temp.member('01'), opened.id, 'L-' || label, '[{"field": "title", "words": "x"}]', 'x' from opened;
$$;
create function pg_temp.appealed(label text, state public.appeal_status) returns void language sql as $$
  with stated as (
    insert into public.statements_of_reasons (reference, user_id, case_id, action, ground, ground_key, language, appeal_until)
    select 'S-' || label, cases.user_id, cases.id, 'remove', (enum_range(null::public.statement_ground))[1], 'harassment', 'en', now()
    from public.cases where cases.reference = 'L-' || label returning id, user_id)
  insert into public.appeals (reference, user_id, statement_id, explanation, status, decided_at, decided_by_user_id, decision_note)
  select 'A-' || label, user_id, id, 'It is not so.', state, case when state <> 'open' then now() end,
    case when state <> 'open' then pg_temp.member('08') end, case when state <> 'open' then 'Looked at.' end from stated;
$$;
select pg_temp.decided('young', 'no_action', interval '6 months' - interval '1 day');
select pg_temp.decided('old', 'no_action', interval '6 months 1 day');
select pg_temp.decided('acted', 'remove', interval '2 years');
select pg_temp.decided('reversed', 'remove', interval '7 months');
select pg_temp.appealed('reversed', 'overturned');
select pg_temp.decided('appeal', 'no_action', interval '7 months');
select pg_temp.appealed('appeal', 'open');
select pg_temp.decided('order', 'remove', interval '7 months', 'authority_order');
select pg_temp.decided('asked', 'remove', interval '7 months', 'authority_order', interval '1 month');
select pg_temp.decided('gone', 'remove', interval '3 years 1 day');
select pg_temp.decided('evidence', 'no_action', interval '7 months');
insert into public.abuse_image_evidence (user_id, case_id, case_reference, picture_kind, uploaded_at, source, description, keep_until)
  select user_id, id, reference, 'cover', now(), 'moderator', 'For the test.', now() + interval '1 day' from public.cases
  where reference = 'L-evidence';
select cmp_ok(public.run_retention_jobs(), '>=', 4, 'the nightly job runs');
select is((select string_agg(report_reference, ',' order by report_reference) from public.case_kept_texts where report_reference like 'L-%'),
  'L-acted,L-appeal,L-asked,L-evidence,L-young',
  'gone: 6 months after no action, a reversed decision or an order, and with its case after 3 years; the rest stays');
select ok(exists (select 1 from public.retention_runs where job_name = 'purge_kept_case_texts' and rows_removed = 3),
  'the job''s own count is in the log');
delete from public.abuse_image_evidence where case_reference = 'L-evidence';
select is((select count(*)::integer from public.case_kept_texts where report_reference = 'L-evidence'), 0,
  'the kept text goes at once with the evidence about an image of a child');

/* ---------- 8. An account that is deleted ---------- */

insert into public.account_deletions (user_id, requested_at, delete_after)
  values (pg_temp.member('01'), now() - interval '15 days', now() - interval '1 day');
select public.purge_closed_accounts();
select is((select count(*)::integer || ' ' || bool_and(profiles.deleted_at is not null)::text
    from public.case_kept_texts join public.profiles on profiles.id = case_kept_texts.user_id
    where report_reference = 'K-chapter'), '1 true',
  'the kept text stays when its writer deletes the account (GDPR art. 17(3)(e); Vera)');

select * from finish();
rollback;

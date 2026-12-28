-- Database tests for first readers: who may share with whom, reports and what is deleted when (story
-- S1-E3-24; the "Done when" lines of Vera, PRIVACY, and Nora, SAFETY, 28 Dec 2026).
-- What it proves:
-- - a chapter goes only between people who may send each other messages, checked when someone is added,
--   at Read, each time the chapter opens and when answers are sent; classmates and teachers are no exception;
-- - the higher of the story's and the chapter's rating counts for each reader, also after it was raised;
-- - the writer gets the same answer about a person for every rating, so an age group can't be guessed;
-- - a report closes the chapter between two people only, and nobody is told about it;
-- - My reports never holds the number of readers or a word of an answer (Vera, 28 Dec 2026);
-- - staff see the copy that was read, or one answer with this reader's other answers, never names of others;
-- - what ended can be reported for 14 days, then it is deleted, unless a report holds it;
-- - a closed account's shares end the same day and nothing of them is left once it is deleted;
-- - a chapter whose copy staff hid can't be shared again until they restore it.
-- Personas: adult_writer (…01), teen_17 (…02), kid_14_ok (…03), kid_14_waiting (…04, whose parent agrees
-- here), pending_check (…05), teacher (…07), blocker (…15), moderator (…10). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(92);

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
-- The hint a statement raises, "SQLSTATE" when it has none, or null when it runs.
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return coalesce(nullif(raised_hint, ''), sqlstate);
end;
$$;
create function pg_temp.questions() returns text[] language sql immutable as $$
  select array['What stayed with you?', 'Where did you want more?', 'Which line would you keep?'];
$$;
-- Shares a chapter as the person who is signed in.
create function pg_temp.share(chapter_code text, variadic people text[]) returns jsonb language sql as $$
  select public.share_with_first_readers(chapter_code, people, pg_temp.questions());
$$;
-- The newest row of a reader on a chapter, and the newest copy of a chapter.
create function pg_temp.row_of(wanted_code text, suffix text) returns uuid language sql security definer as $$
  select readers.id from public.first_readers as readers join public.chapters on chapters.id = readers.chapter_id
  where chapters.code = wanted_code and readers.reader_user_id = pg_temp.member(suffix)
  order by readers.created_at desc, readers.removed_at desc nulls first limit 1;
$$;
create function pg_temp.copy_of(wanted_code text) returns uuid language sql security definer as $$
  select copies.id from public.first_reader_copies as copies join public.chapters on chapters.id = copies.chapter_id
  where chapters.code = wanted_code order by copies.ended_at desc nulls first limit 1;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Under-18s take part, so this test runs with the age gate on (as in tests 232 to 234).
update public.feature_flags set is_enabled = false where key = 'adults_only';
update public.feature_flags set is_enabled = true where key in ('first_readers', 'keep_reported_text');
-- The seed hides kid_14_ok's profile, which is a refusal of its own; pending_check passed the age check here.
update public.moderated_items set restored_at = now(), restored_by_user_id = pg_temp.member('10'), restore_reason = 'Test.'
where item_type = 'profile' and item_id = pg_temp.member('03') and restored_at is null;
update public.profiles set age_check_result = '18_or_over', age_checked_at = now(), age_check_method = 'facial_estimation'
where id = pg_temp.member('05');
update public.parental_consents set status = 'agreed', is_guardian_confirmed = true, decided_at = now()
where user_id = pg_temp.member('04');
create function pg_temp.add_story(suffix text, number integer, wanted_rating public.story_rating) returns void
language sql security definer as $$
  with new_story as (
    insert into public.stories (user_id, slug, title, language_code, category_id, rating, completion_status)
    select pg_temp.member(suffix), 'draft-story-716-' || number, 'Story ' || number, 'en',
      (select id from public.categories where slug = 'fiction'), wanted_rating, 'ongoing' returning id, user_id)
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status)
  select id, user_id, 'fr71600' || number, 1, 'Chapter one', 'Text of draft ' || number || '. ![x](picture:1)', 4, 'draft' from new_story;
$$;
select pg_temp.add_story('07', 1, 'all_ages'), pg_temp.add_story('03', 2, 'all_ages'), pg_temp.add_story('02', 3, 'all_ages'),
  pg_temp.add_story('01', 4, 'all_ages'), pg_temp.add_story('01', 5, 'all_ages'), pg_temp.add_story('02', 6, '16_plus'),
  pg_temp.add_story('01', 7, 'all_ages'), pg_temp.add_story('01', 8, 'all_ages');
create function pg_temp.answer(wanted_code text, suffix text, variadic words text[]) returns text language sql as $$
  select pg_temp.hint_of(format('select public.send_first_reader_answers(%L, %L, %L)', pg_temp.row_of(wanted_code, suffix),
    pg_temp.copy_of(wanted_code), words));
$$;
create function pg_temp.state(wanted_code text, suffix text) returns text language sql as $$
  select public.first_reader_item(pg_temp.row_of(wanted_code, suffix)) ->> 'state';
$$;
create function pg_temp.first_answer(wanted_code text, suffix text) returns uuid language sql security definer as $$
  select answers.id from public.first_reader_answers as answers
  where answers.first_reader_id = pg_temp.row_of(wanted_code, suffix) order by question_number limit 1;
$$;
create function pg_temp.case_content(wanted_kind public.reportable_type, wanted_id uuid) returns jsonb language sql security definer as $$
  select public.case_item_content(cases) from public.cases where item_type = wanted_kind and item_id = wanted_id;
$$;
create function pg_temp.report(wanted_kind text, wanted_id uuid) returns text language plpgsql as $$
begin
  perform public.report_item(wanted_kind::public.reportable_type, wanted_id::text, 'harassment');
  return null;
exception when others then
  return replace(sqlerrm, coalesce(wanted_id::text, ''), '');
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. Between adults and members under 18, classmates included ---------- */

-- One class: the teacher, two pupils of 14 and one of 17.
select pg_temp.sign_in('07');
select public.create_class_space('Clasa a IX-a A', 'Atelier.');
create temp table invite as select public.make_class_invite('clasa-a-ix-a-a', 30, 10) ->> 'code' as code;
grant select on invite to authenticated;
select pg_temp.sign_in('02');
select public.join_class_space((select code from invite));
select pg_temp.sign_in('03');
select public.join_class_space((select code from invite));
select pg_temp.sign_in('04');
select public.join_class_space((select code from invite));
select pg_temp.as_owner();
select is((select count(*)::integer from public.space_members join public.spaces on spaces.id = space_members.space_id
  where spaces.slug = 'clasa-a-ix-a-a'), 4, 'the teacher and three pupils are in one class');

select pg_temp.sign_in('07');
select is(pg_temp.hint_of($$select pg_temp.share('fr716001', 'kid_14_ok')$$), 'first_readers:cannot_add:kid_14_ok',
  'a teacher can''t share a draft with a pupil under 16');
select pg_temp.sign_in('03');
select is(pg_temp.hint_of($$select pg_temp.share('fr716002', 'teacher')$$), 'first_readers:cannot_add:teacher',
  'nor the pupil with the teacher');
select is(pg_temp.hint_of($$select pg_temp.share('fr716002', 'kid_14_waiting')$$), 'first_readers:cannot_add:kid_14_waiting',
  'two classmates of 14 who don''t follow each other can''t share');
select is(public.first_readers_page('fr716002') -> 'suggestions', '[]'::jsonb, 'and a class isn''t a list to pick from');
select pg_temp.as_owner();
insert into public.follows_users (user_id, followed_user_id) values (pg_temp.member('04'), pg_temp.member('03')),
  (pg_temp.member('03'), pg_temp.member('02')), (pg_temp.member('04'), pg_temp.member('02'));
select pg_temp.sign_in('03');
select is(pg_temp.hint_of($$select pg_temp.share('fr716002', 'kid_14_waiting')$$), null, 'once one follows the other, that one can read');

-- A 17-year-old who lets adults write, and then doesn't.
select pg_temp.sign_in('01');
select is(pg_temp.hint_of($$select pg_temp.share('fr716004', 'teen_17')$$), 'first_readers:cannot_add:teen_17',
  'an adult can''t share with a member under 18');
select pg_temp.sign_in('02');
select public.set_adults_may_message(true);
select pg_temp.sign_in('01');
select is(pg_temp.hint_of($$select pg_temp.share('fr716004', 'teen_17', 'teacher', 'blocker')$$), null, 'unless a 17-year-old allows messages from adults');
select pg_temp.sign_in('02');
select is(pg_temp.state('fr716004', '02'), 'open', 'who then opens the chapter');
select public.set_adults_may_message(false);
select is(pg_temp.state('fr716004', '02'), 'closed', 'and closes it at once by turning that off');
select is(public.first_reader_item(pg_temp.row_of('fr716004', '02')) -> 'copy', 'null'::jsonb, 'without the text');
select is(pg_temp.answer('fr716004', '02', 'a', '', ''), 'first_readers:closed', 'they can''t send anything more');
select pg_temp.sign_in('01');
select is((select person ->> 'is_reading' from jsonb_array_elements(public.first_readers_page('fr716004') -> 'people') as person
  where person ->> 'handle' = 'teen_17'), 'false', 'the writer reads the same words as when a reader leaves');
select is(pg_temp.hint_of($$select public.add_first_reader('fr716004', 'teen_17')$$), 'first_readers:cannot_add:teen_17', 'and can''t add them again');

/* ---------- 2. The rating counts for each reader ---------- */

select pg_temp.as_owner();
-- The writer never learns somebody's age group: every answer is the same for each rating (Nora and Vera).
create temp table answers_by_rating (rating text, answer jsonb);
grant insert, select on answers_by_rating to authenticated;
create function pg_temp.note_answers(rating text) returns void language sql as $$
  insert into answers_by_rating select rating, jsonb_build_object(
    'person', public.first_reader_person('fr716006', 'kid_14_ok'),
    'suggestions', public.first_readers_page('fr716006') -> 'suggestions');
$$;
create function pg_temp.rate_six(new_rating public.story_rating) returns void language sql security definer as $$
  update public.stories set rating = new_rating where slug = 'draft-story-716-6';
$$;
grant execute on function pg_temp.note_answers(text), pg_temp.rate_six(public.story_rating) to authenticated;
select pg_temp.sign_in('02');
select pg_temp.note_answers('16_plus');
select pg_temp.rate_six('all_ages');
select pg_temp.note_answers('all_ages');
select pg_temp.rate_six('16_plus');
select is((select answer #>> '{person,handle}' from answers_by_rating where rating = '16_plus'), 'kid_14_ok',
  'the writer of a 16+ draft may add a 14-year-old they can write to');
select is((select count(distinct answer)::integer from answers_by_rating), 1,
  'the person and the suggestions are the same when the rating goes up or down');
select is(public.first_readers_page('fr716006') ->> 'rating', '16_plus', 'the page says the rating, so the writer can confirm it');
select is(pg_temp.hint_of($$select pg_temp.share('fr716006', 'kid_14_ok', 'kid_14_waiting')$$), null, 'sharing says nothing either');
select is((select jsonb_agg(person - 'id' - 'handle' - 'display_name' - 'shared_at' order by person ->> 'handle')
    from jsonb_array_elements(public.first_readers_page('fr716006') -> 'people') as person),
  '[{"follows": true, "is_reading": true, "answered_at": null, "answers_id": null},
    {"follows": true, "is_reading": true, "answered_at": null, "answers_id": null}]'::jsonb,
  'and the list shows them like anybody who hasn''t answered');
select pg_temp.sign_in('03');
select is(public.first_reader_item(pg_temp.row_of('fr716006', '03')) - 'id' - 'writer',
  '{"state": "closed", "rating": null, "story_title": null}'::jsonb, 'the 14-year-old gets no text, title or rating');
select public.answer_first_reader_request(pg_temp.row_of('fr716006', '03'), true);
select is(public.first_reader_item(pg_temp.row_of('fr716006', '03')) ->> 'state', 'closed', 'Read doesn''t open it');
select is(pg_temp.report('shared_draft', pg_temp.copy_of('fr716006')) is null, false, 'they can''t report a copy they never had');
select pg_temp.as_owner();
select is((select count(*)::integer from public.first_readers where id = pg_temp.row_of('fr716006', '03') and agreed_at is not null), 0,
  'a follower who is too young hasn''t agreed to anything');
select is((select count(*)::integer from public.notifications where user_id = pg_temp.member('03')
    and first_reader_item_id = pg_temp.row_of('fr716006', '03') and public.notification_is_shown(notifications)), 0,
  'and no notification shows');
select is(public.export_first_readers_of(pg_temp.member('03'))::text like '%Story 6%', false, 'their data copy doesn''t name the story');
select pg_temp.rate_six('all_ages');
select pg_temp.sign_in('03');
select is(pg_temp.state('fr716006', '03'), 'closed', 'a lower story rating alone doesn''t open the copy that was shared as 16+');
select pg_temp.sign_in('02');
select is(pg_temp.hint_of($$select pg_temp.share('fr716003', 'kid_14_ok', 'kid_14_waiting')$$), null, 'one for everyone can');
select pg_temp.sign_in('03');
select is(pg_temp.state('fr716003', '03'), 'open', 'and opens');
select pg_temp.as_owner();
update public.chapters set own_rating = '16_plus' where code = 'fr716003';
select pg_temp.sign_in('03');
select is(pg_temp.state('fr716003', '03'), 'closed', 'until the chapter''s own rating is raised');
select pg_temp.as_owner();
update public.chapters set own_rating = null where code = 'fr716003';
select pg_temp.sign_in('04');
select is(pg_temp.state('fr716003', '04'), 'open', 'a reader who opens it later, with the first rating back, can read');
select pg_temp.as_owner();
update public.stories set rating = '16_plus' where slug = 'draft-story-716-3';
select pg_temp.sign_in('04');
select is(pg_temp.answer('fr716003', '04', 'a', '', ''), 'first_readers:closed', 'a raised story rating stops the answers too');

/* ---------- 3. Accounts that aren't active, staff and blocks ---------- */

select pg_temp.sign_in('01');
select is(pg_temp.hint_of($$select pg_temp.share('fr716005', 'pending_check', 'teacher', 'blocker')$$), null, 'three adults get another chapter');
select pg_temp.as_owner();
insert into public.sanctions (user_id, kind, applied_by_user_id, note, starts_at, ends_at)
  values (pg_temp.member('05'), 'suspension', pg_temp.member('10'), 'Test.', now(), now() + interval '7 days');
select pg_temp.sign_in('05');
select is(public.answer_first_reader_request(pg_temp.row_of('fr716005', '05'), true) ->> 'state', 'closed',
  'the chapter doesn''t open for a paused reader');
select is(public.first_reader_item(pg_temp.row_of('fr716005', '05')) ? 'copy', false, 'and their Read doesn''t count');
select pg_temp.sign_in('10');
select is(public.first_reader_item(pg_temp.row_of('fr716005', '07')), null, 'a moderator can''t open someone''s request');
select pg_temp.sign_in('07');
select public.answer_first_reader_request(pg_temp.row_of('fr716005', '07'), true);
select public.answer_first_reader_request(pg_temp.row_of('fr716004', '07'), true);
select is(pg_temp.answer('fr716004', '07', 'Good.', 'Nothing.', 'The last.'), null, 'the teacher answers the first chapter');
select is(pg_temp.answer('fr716005', '07', 'One.', '', 'Three.'), null, 'and the second');
select pg_temp.sign_in('15');
select public.answer_first_reader_request(pg_temp.row_of('fr716005', '15'), true);
select public.answer_first_reader_request(pg_temp.row_of('fr716004', '15'), true);
select is(pg_temp.answer('fr716004', '15', 'Mine.', '', ''), null, 'and so does another reader');
select pg_temp.as_owner();
insert into public.blocks (user_id, blocked_user_id) values (pg_temp.member('15'), pg_temp.member('01'));
select pg_temp.sign_in('15');
select is(pg_temp.state('fr716005', '15'), 'closed', 'a block closes the chapter at once');
select pg_temp.as_owner();
delete from public.blocks where user_id = pg_temp.member('15') and blocked_user_id = pg_temp.member('01');
select pg_temp.sign_in('15');
select is(pg_temp.state('fr716005', '15'), 'closed', 'and it stays closed when the block ends');

/* ---------- 4. Reporting a draft ---------- */

-- The request shows the story's title, so it can be reported before Read (Nora).
select pg_temp.add_story('01', 9, 'all_ages');
select pg_temp.sign_in('01');
select is(pg_temp.hint_of($$select pg_temp.share('fr716009', 'teacher')$$), null, 'a chapter waits for the teacher''s answer');
select pg_temp.sign_in('07');
select is(public.first_reader_item(pg_temp.row_of('fr716009', '07')) - 'id' - 'writer', jsonb_build_object('state', 'asked',
  'rating', 'all_ages', 'story_title', 'Story 9', 'report_copy_id', pg_temp.copy_of('fr716009')),
  'the request holds the title, the rating and what a report needs, never the text');
select is(pg_temp.report('shared_draft', pg_temp.copy_of('fr716009')), null, 'it can be reported without pressing Read');
select is(pg_temp.state('fr716009', '07'), 'closed', 'then the request is closed');
select is(public.answer_first_reader_request(pg_temp.row_of('fr716009', '07'), true) ->> 'state', 'closed', 'Read doesn''t open it any more');
select isnt(pg_temp.report('shared_draft', pg_temp.copy_of('fr716009')), null, 'and it can''t be reported twice');
select pg_temp.as_owner();
select is((select count(*)::integer from public.notifications where first_reader_item_id = pg_temp.row_of('fr716009', '07')
  and public.notification_is_shown(notifications)), 0, 'the request leaves the Inbox');
select pg_temp.sign_in('01');
select is(pg_temp.hint_of($$select public.add_first_reader('fr716009', 'teacher')$$), 'first_readers:cannot_add:teacher',
  'and the writer can''t ask that person again for this chapter');

select pg_temp.sign_in('16');
select is(pg_temp.report('shared_draft', pg_temp.copy_of('fr716005')), pg_temp.report('shared_draft', gen_random_uuid()),
  'someone who was never added gets the same answer as for a chapter that doesn''t exist');
select pg_temp.sign_in('05');
select isnt(pg_temp.report('shared_draft', pg_temp.copy_of('fr716005')), null, 'a person whose request is shut can''t report the text');
select pg_temp.as_owner();
update public.chapters set draft_body = 'Harmless now.' where code = 'fr716005';
select pg_temp.sign_in('01');
create temp table before_report as select public.my_notifications(null, 50) as notes;
grant select on before_report to authenticated;
select pg_temp.sign_in('07');
select is(pg_temp.report('shared_draft', pg_temp.copy_of('fr716005')), null, 'a reader reports the copy');
select is(pg_temp.state('fr716005', '07'), 'closed', 'and it is closed for them at once');
select pg_temp.as_owner();
delete from public.sanctions where user_id = pg_temp.member('05') and note = 'Test.';
select pg_temp.sign_in('05');
select is(public.answer_first_reader_request(pg_temp.row_of('fr716005', '05'), true) ->> 'state', 'open', 'for the other reader it stays open');
select pg_temp.sign_in('01');
select is(public.my_notifications(null, 50), (select notes from before_report), 'nothing the writer receives mentions a report');
select is((select string_agg((person ->> 'handle') || ' ' || (person ->> 'is_reading'), ', ' order by person ->> 'handle')
  from jsonb_array_elements(public.first_readers_page('fr716005') -> 'people') as person),
  'blocker false, pending_check true, teacher false', 'their page says the same after a report as after a block');
select pg_temp.as_owner();
select is(pg_temp.case_content('shared_draft', pg_temp.copy_of('fr716005')) - 'shared_at',
  jsonb_build_object('title', 'Chapter one', 'story', 'Story 5', 'chapter_position', 1, 'text', 'Text of draft 5.',
    'questions', to_jsonb(pg_temp.questions()), 'rating', 'all_ages', 'ended_at', null, 'people_count', 3),
  'staff see the copy that was read, not the draft as it is now, and how many people have it');
create temp table draft_case as select cases.id from public.cases
  where cases.item_type = 'shared_draft' and cases.item_id = pg_temp.copy_of('fr716005');
grant select on draft_case to authenticated;
select pg_temp.sign_in('10');
select is(public.admin_case_shared_draft((select id from draft_case)) - 'shared_at',
  '{"rating": "all_ages", "people_count": 3}'::jsonb,
  'the case page has the rating and the number of people, never who they are');
select ok((public.admin_case_shared_draft((select id from draft_case)) ->> 'shared_at')::timestamptz <= now(),
  'and the day it was shared');
select pg_temp.sign_in('07');
select throws_ok('select public.admin_case_shared_draft((select id from draft_case))', '42501',
  'You can''t see this case.', 'a member can''t read them');
select ok((select bool_and(report ->> 'item_summary' ~ '^Shared draft: chapter 1 of Story \d$')
  from jsonb_array_elements(public.my_reports()) as report where report ->> 'item_summary' like 'Shared%'),
  'My reports never says how many people have the chapter');
select pg_temp.as_owner();
select is((select string_agg(word ->> 'field', ',') from public.case_kept_texts, jsonb_array_elements(words) as word
  where report_reference in (select reference from public.reports where item_type = 'shared_draft'
    and item_id = pg_temp.copy_of('fr716005'))), 'title,text,questions',
  'the case keeps the title, the text and the questions');

/* ---------- 5. Reporting an answer ---------- */

select pg_temp.sign_in('07');
select isnt(pg_temp.report('first_reader_answer', pg_temp.first_answer('fr716004', '15')), null, 'a reader can''t report another reader''s answer');
select pg_temp.sign_in('01');
select is(pg_temp.report('first_reader_answer', pg_temp.first_answer('fr716004', '07')), null, 'the writer reports an answer');
select pg_temp.as_owner();
select is(pg_temp.case_content('first_reader_answer', pg_temp.first_answer('fr716004', '07')) - 'created_at', jsonb_build_object(
    'question', 'What stayed with you?', 'text', 'Good.', 'story', 'Story 4', 'chapter_position', 1, 'other_answers',
    '[{"question": "Where did you want more?", "text": "Nothing."}, {"question": "Which line would you keep?", "text": "The last."}]'::jsonb),
  'staff see the question, the answer and this reader''s other answers, not another reader''s and not the chapter');
select is((select string_agg(word ->> 'words', ' | ') from jsonb_array_elements(
    public.case_item_words('first_reader_answer', pg_temp.first_answer('fr716004', '07'))) as word),
  E'What stayed with you? | Good. | Where did you want more?\nNothing.\n\nWhich line would you keep?\nThe last.',
  'the case keeps the same words');
select pg_temp.sign_in('07');
select is(pg_temp.state('fr716004', '07'), 'closed', 'the chapter closes for that reader');
select pg_temp.sign_in('15');
select isnt(pg_temp.row_of('fr716004', '15'), null, 'another reader is still on the list');

/* ---------- 6. Fourteen days ---------- */

-- The last answer of the teacher to the second chapter is deleted; nobody reported that one.
select pg_temp.sign_in('07');
select public.delete_first_reader_answer(pg_temp.first_answer('fr716005', '07'));
select pg_temp.as_owner();
create temp table gone as select pg_temp.first_answer('fr716005', '07') as answer, pg_temp.copy_of('fr716004') as copy;
grant select on gone to authenticated;
update public.first_reader_answers set deleted_at = now() - interval '13 days' where id = (select answer from gone);
select public.purge_first_readers();
select pg_temp.sign_in('01');
select is(pg_temp.report('first_reader_answer', (select answer from gone)), null, 'an answer deleted 13 days ago can be reported');
select ok(public.my_reports()::text like '%Answer about chapter 1 of Story 5"%' and public.my_reports()::text not like '%One.%',
  'My reports never holds a word of a deleted answer');
select pg_temp.as_owner();
select is(pg_temp.case_content('first_reader_answer', (select answer from gone)) ->> 'text', 'One.', 'and the case shows it');
update public.first_reader_answers set deleted_at = now() - interval '15 days' where id = (select answer from gone);
select public.purge_first_readers();
select is((select count(*)::integer from public.first_reader_answers where id = (select answer from gone)), 1, 'a report holds it after 14 days');
select public.delete_moderation_case(cases.id) from public.cases where item_id = (select answer from gone);
select public.purge_first_readers();
select is((select count(*)::integer from public.first_reader_answers where id = (select answer from gone)), 0, 'and without the report it is deleted');

select pg_temp.sign_in('01');
select public.stop_first_readers('fr716004');
select is(public.first_readers_page('fr716004')::text like '%Text of draft%', false, 'after the end the writer gets no text of the copy');
select pg_temp.as_owner();
-- As if it had been shared and read 20 days ago.
update public.first_readers set created_at = now() - interval '20 days', agreed_at = now() - interval '20 days'
where chapter_id = (select id from public.chapters where code = 'fr716004');
update public.first_reader_copies set created_at = now() - interval '20 days', ended_at = now() - interval '15 days'
where id = (select copy from gone);
select pg_temp.sign_in('15');
select is(pg_temp.report('shared_draft', (select copy from gone)), pg_temp.report('shared_draft', gen_random_uuid()),
  'a share that ended 15 days ago can''t be reported');
select pg_temp.as_owner();
update public.first_reader_copies set ended_at = now() - interval '13 days' where id = (select copy from gone);
select public.purge_first_readers();
select pg_temp.sign_in('15');
select is(public.first_reader_item(pg_temp.row_of('fr716004', '15')) ->> 'report_copy_id', (select copy::text from gone), 'one that ended 13 days ago can');
select is(pg_temp.report('shared_draft', (select copy from gone)), null, 'and is reported');
select pg_temp.as_owner();
update public.first_reader_copies set ended_at = now() - interval '15 days' where id = (select copy from gone);
select public.purge_first_readers();
select is((select count(*)::integer from public.first_reader_copies where id = (select copy from gone)), 1, 'the report holds the copy');
select public.delete_moderation_case(cases.id) from public.cases where item_id = (select copy from gone);
select public.purge_first_readers();
select is((select count(*)::integer from public.first_reader_copies where id = (select copy from gone)), 0, 'without it the copy is gone');
update public.first_readers set removed_at = now() - interval '31 days', closed_at = null
where chapter_id = (select id from public.chapters where code = 'fr716004');
select public.purge_first_readers();
select is((select count(*)::integer from public.first_readers join public.chapters on chapters.id = first_readers.chapter_id
  where code = 'fr716004'), 0, 'the list of readers goes 30 days after the end');

/* ---------- 7. What staff hide ---------- */

select pg_temp.sign_in('01');
select pg_temp.share('fr716007', 'blocker');
select pg_temp.as_owner();
insert into public.moderated_items (user_id, item_type, item_id, state, moderated_by_user_id, note)
  values (pg_temp.member('01'), 'shared_draft', pg_temp.copy_of('fr716007'), 'hidden', pg_temp.member('10'), 'Test.');
select pg_temp.sign_in('15');
select is(pg_temp.state('fr716007', '15'), 'closed', 'a copy that staff hide opens for nobody');
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr716007') ->> 'problem', 'hidden', 'and the chapter can''t be shared');
select is(pg_temp.hint_of($$select pg_temp.share('fr716007', 'blocker')$$), 'first_readers:hidden', 'not by asking the database either');
select pg_temp.as_owner();
update public.first_reader_copies set ended_at = now() - interval '15 days' where id = pg_temp.copy_of('fr716007');
select public.purge_first_readers();
select is((select body || array_to_string(questions, '') from public.first_reader_copies where id = pg_temp.copy_of('fr716007')), '',
  'after 14 days its words are deleted, and only the hiding stays');
update public.moderated_items set restored_at = now(), restored_by_user_id = pg_temp.member('10'), restore_reason = 'Test.'
where item_id = pg_temp.copy_of('fr716007');
select pg_temp.sign_in('01');
select is(pg_temp.hint_of($$select pg_temp.share('fr716007', 'blocker')$$), null, 'once staff restore it the chapter can be shared again');

/* ---------- 8. Accounts that close ---------- */

select pg_temp.share('fr716008', 'teacher', 'blocker');
select pg_temp.sign_in('15');
select public.answer_first_reader_request(pg_temp.row_of('fr716008', '15'), true);
select is(pg_temp.answer('fr716008', '15', 'Mine.', '', ''), null, 'a reader answers');
select pg_temp.as_owner();
select public.hide_closing_account(pg_temp.member('15'));
select is((select count(*)::integer from public.first_readers where reader_user_id = pg_temp.member('15')
  and closed_at is null and removed_at is null), 0, 'a reader who closes the account reads nothing from that day');
select public.delete_account_rows(pg_temp.member('15'));
select is((select count(*)::integer from public.first_reader_answers where user_id = pg_temp.member('15')), 0, 'their answers go with the account');
select is((select count(*)::integer from public.first_readers where reader_user_id = pg_temp.member('15')), 0, 'and their place in every list');
select public.hide_closing_account(pg_temp.member('01'));
select is((select count(*)::integer from public.first_reader_copies where user_id = pg_temp.member('01') and ended_at is null), 0,
  'a writer''s shares end the day the account closes');
select public.delete_account_rows(pg_temp.member('01'));
select is((select string_agg(story_title, ',' order by story_title) from public.first_reader_copies where user_id = pg_temp.member('01')),
  'Story 5,Story 9', 'when the account is deleted only the reported copies stay');
select is((select count(*)::integer from public.first_readers where user_id = pg_temp.member('01')), 0, 'and no list');
select public.delete_moderation_case(cases.id) from public.cases where item_type in ('shared_draft', 'first_reader_answer');
update public.first_reader_copies set ended_at = now() - interval '15 days' where user_id = pg_temp.member('01');
update public.profiles set deleted_at = now() - interval '15 days' where id = pg_temp.member('01');
select public.purge_first_readers();
select is((select count(*)::integer from public.first_reader_copies where user_id = pg_temp.member('01'))
  + (select count(*)::integer from public.first_reader_answers where writer_user_id = pg_temp.member('01')), 0, 'and it goes once the case is deleted');

select * from finish();
rollback;

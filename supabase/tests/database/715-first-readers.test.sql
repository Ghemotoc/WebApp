-- Database tests for first readers: sharing a chapter before it is published (story S1-E3-24; the rules
-- are from Vera, PRIVACY, and Nora, SAFETY, 28 Dec 2026).
-- What it proves:
-- - with the switch off nobody can share and the page doesn't exist;
-- - the three tables are closed: every look goes through a function (policies first_reader_copies_no_client,
--   first_readers_no_client and first_reader_answers_no_client);
-- - readers get a fixed copy without pictures, videos and link addresses; a later change reaches them only
--   when the writer shares again;
-- - before "Read" a reader gets the writer's name, the story's title and the rating, nothing more;
-- - the writer never learns who pressed Read or No thanks, and opening the chapter writes nothing;
-- - answers are sent once for each copy, only to the writer, and either person can delete one;
-- - the share ends when the writer stops, publishes or deletes the chapter; then nobody gets the text;
-- - five people at a time, 20 new ones a day; a typed name that isn't allowed and one that doesn't exist
--   get the same answer;
-- - the data copy gives each person their own part only.
-- Personas: adult_writer (…01, the writer), pending_check (…05), teacher (…07), blocker (…15, follows the
-- writer) and five more adults made here. Ages, reports and the clean-up are in 716. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(96);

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

insert into public.follows_users (user_id, followed_user_id) values (pg_temp.member('15'), pg_temp.member('01'));
-- The writer's story with drafts.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, completion_status)
  select '00000000-0000-4000-9000-000000071200', pg_temp.member('01'), 'under-the-lift-712', 'Under the Lift', 'en',
    (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing';
create function pg_temp.add_draft(new_code text, new_position integer, title text, body text) returns void
language sql security definer as $$
  insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status)
  values ('00000000-0000-4000-9000-000000071200', pg_temp.member('01'), new_code, new_position, title, body, 5, 'draft');
$$;
select pg_temp.add_draft('fr71200a', 1, 'The door', 'The first draft. ![a cat](picture:11111111-1111-4111-8111-111111111111 "x") See [this place](https://example.org/a_(b)).

![Song](embed:22222222-2222-4222-8222-222222222222)

A note[here](footnote:) stays. [1]: https://example.org/hidden');
select pg_temp.add_draft('fr71200b', 2, 'Second', 'Another draft.');
select pg_temp.add_draft('fr71200c', 3, 'Empty', '![only a picture](picture:11111111-1111-4111-8111-111111111111)');
select pg_temp.add_draft('fr71200d', 4, 'Recipe', 'Mix it.');
update public.chapters set layout = 'recipe' where code = 'fr71200d';

/* ---------- 1. The switch and the closed tables ---------- */

select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200a'), null, 'with the switch off the page doesn''t exist');
select is(pg_temp.hint_of($$select pg_temp.share('fr71200a', 'blocker')$$), 'first_readers:off', 'and nobody can share');
select pg_temp.as_owner();
update public.feature_flags set is_enabled = true where key = 'first_readers';
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200a') ->> 'problem', null, 'a draft can be shared once the switch is on');
select is(public.first_readers_page('fr71200b') -> 'chapter' ->> 'kind_number', '2',
  'a draft has the number its writer sees in the editor, although nothing is published');
select pg_temp.as_owner();
update public.chapters set kind = 'prologue' where code = 'fr71200a';
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200b') -> 'chapter' ->> 'kind_number', '1', 'a prologue doesn''t count as a chapter');
select pg_temp.as_owner();
update public.chapters set kind = 'chapter' where code = 'fr71200a';
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200c') ->> 'problem', 'empty', 'a chapter with only a picture has nothing to share');
select is(public.first_readers_page('fr71200d') ->> 'problem', 'layout', 'a recipe can''t be shared yet');
select pg_temp.sign_in('05');
select is(public.first_readers_page('fr71200a'), null, 'someone else''s chapter has no page');
select is(pg_temp.hint_of($$select pg_temp.share('fr71200a', 'blocker')$$), 'first_readers:not_found', 'and can''t be shared');
select pg_temp.as_owner();
select set_config('role', 'anon', true);
select is(pg_temp.hint_of($$select public.first_readers_page('fr71200a')$$), '42501', 'a visitor can''t ask');
select pg_temp.as_owner();

/* ---------- 2. Sharing ---------- */

select pg_temp.sign_in('01');
select is(pg_temp.hint_of($$select public.share_with_first_readers('fr71200a', array['blocker'], array['One?', '', 'Three?'])$$),
  'first_readers:question', 'three questions are needed');
select is(pg_temp.hint_of($$select public.share_with_first_readers('fr71200a', array['blocker'], array['<b>One</b>', 'Two?', 'Three?'])$$),
  'first_readers:html', 'questions are plain text');
select is(pg_temp.hint_of($$select public.share_with_first_readers('fr71200a', '{}', pg_temp.questions())$$),
  'first_readers:nobody', 'somebody has to read');
select is(pg_temp.hint_of($$select pg_temp.share('fr71200a', 'nobody_has_this_name')$$), 'first_readers:cannot_add:nobody_has_this_name',
  'a name that doesn''t exist is refused');
select is(pg_temp.hint_of($$select pg_temp.share('fr71200a', 'owner')$$), 'first_readers:cannot_add:owner',
  'a staff account gets the same answer');
select is(pg_temp.hint_of($$select pg_temp.share('fr71200a', 'suspended_user')$$), 'first_readers:cannot_add:suspended_user',
  'and a paused account too');
select is(public.first_reader_person('fr71200a', 'suspended_user'), public.first_reader_person('fr71200a', 'nobody_has_this_name'),
  'the check before adding answers the same for both');
select is(public.first_reader_person('fr71200a', '@blocker') ->> 'follows', 'true', 'a person who may be added is found, with who follows');
select is(public.first_readers_page('fr71200a') -> 'suggestions' -> 0 ->> 'handle', 'blocker', 'a follower is suggested');
select pg_temp.share('fr71200a', 'blocker', 'pending_check');
select is(jsonb_array_length(public.first_readers_page('fr71200a') -> 'people'), 2, 'the chapter is shared with two people');
select is(public.first_readers_page('fr71200a') ->> 'has_changed', 'false', 'and hasn''t changed since');
select is(pg_temp.hint_of($$select count(*) from public.first_reader_copies$$), null, 'the tables can be asked');
select is((select count(*)::integer from public.first_reader_copies), 0,
  'denied: first_reader_copies_no_client: the writer reads no copy straight from the table');
select is((select count(*)::integer from public.first_readers), 0,
  'denied: first_readers_no_client: nor who said what');

/* ---------- 3. Before Read ---------- */

select pg_temp.sign_in('05');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) - 'id' - 'report_copy_id', jsonb_build_object('state', 'asked',
    'writer', jsonb_build_object('handle', 'adult_writer', 'display_name', 'Lia Scrie'), 'story_title', 'Under the Lift', 'rating', 'all_ages'),
  'before Read a reader gets the writer, the title and the rating, nothing more');
select is(pg_temp.hint_of(format($$select public.send_first_reader_answers(%L, %L, array['a', '', ''])$$,
    pg_temp.row_of('fr71200a', '05'), pg_temp.copy_of('fr71200a'))), 'first_readers:closed', 'and can''t answer');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) ->> 'report_copy_id', pg_temp.copy_of('fr71200a')::text,
  'but can report the request (test 716 sends the report)');
select is((public.my_notifications(null, 1)::text like '%fr71200a%'), false, 'the notification doesn''t name the chapter');
select pg_temp.sign_in('07');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')), null, 'someone else gets nothing for that address');

/* ---------- 4. Reading ---------- */

select pg_temp.sign_in('15');
create temp table opened as select public.first_reader_item(pg_temp.row_of('fr71200a', '15')) as item;
grant select on opened to authenticated;
select is((select item ->> 'state' from opened), 'open', 'a follower opens the chapter without being asked');
select is((select item #>> '{copy,body}' from opened), 'The first draft.  See this place.



A note[here](footnote:) stays. [1]: https://example.org/hidden',
  'allowed: first_reader_copies_no_client: the reader gets the copy through the function, without pictures and addresses');
select is((select item #>> '{copy,pictures_left_out}' from opened), 'true', 'and hears that pictures are left out');
select is((select item #>> '{copy,questions,1}' from opened), 'Where did you want more?', 'with the three questions');
select is((select item::text like '%pending_check%' from opened), false, 'nothing they receive names another reader');
select is((select item::text like '%picture:%' or item::text like '%embed:%' or item::text like '%a_(b)%' from opened), false,
  'and no address of a picture, a video or a link');
select pg_temp.as_owner();
create temp table row_counts as select
  (select count(*) from public.first_readers) + (select count(*) from public.notifications) + (select count(*) from public.audit_log)
  + (select count(*) from public.first_reader_copies) + (select count(*) from public.reading_positions)
  + (select count(*) from public.chapter_reads) as total, (select max(xmin::text::bigint) from public.first_readers) as newest;
select pg_temp.sign_in('15');
select public.first_reader_item(pg_temp.row_of('fr71200a', '15'));
select pg_temp.as_owner();
select is((select count(*) from public.first_readers) + (select count(*) from public.notifications) + (select count(*) from public.audit_log)
  + (select count(*) from public.first_reader_copies) + (select count(*) from public.reading_positions)
  + (select count(*) from public.chapter_reads), (select total from row_counts), 'opening the chapter writes no row anywhere');

-- Read: stored once, and the writer's page stays exactly the same.
select pg_temp.sign_in('01');
create temp table before_read as select public.first_readers_page('fr71200a') as page;
grant select on before_read to authenticated;
select pg_temp.sign_in('05');
select is(public.answer_first_reader_request(pg_temp.row_of('fr71200a', '05'), true) ->> 'state', 'open', 'after Read the chapter opens');
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200a'), (select page from before_read), 'nothing the writer receives says that someone pressed Read');

/* ---------- 5. A fixed copy ---------- */

select pg_temp.as_owner();
update public.chapters set draft_body = 'The second draft.' where code = 'fr71200a';
select pg_temp.sign_in('05');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) #>> '{copy,body}' like 'The first draft.%', true,
  'the reader still has the text that was shared');
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200a') ->> 'has_changed', 'true', 'the writer hears that the chapter has changed');

/* ---------- 6. Answers ---------- */

create temp table old_copy as select pg_temp.copy_of('fr71200a') as id;
grant select on old_copy to authenticated;
select pg_temp.sign_in('05');
create function pg_temp.answer(suffix text, copy uuid, variadic words text[]) returns text language sql as $$
  select pg_temp.hint_of(format('select public.send_first_reader_answers(%L, %L, %L)', pg_temp.row_of('fr71200a', suffix), copy, words));
$$;
select is(pg_temp.answer('05', (select id from old_copy), ' ', '', ''), 'first_readers:empty', 'at least one answer is needed');
select is(pg_temp.answer('05', (select id from old_copy), repeat('a', 1001), '', ''), 'first_readers:too_long', 'at most 1,000 characters');
select is(pg_temp.answer('05', (select id from old_copy), '<i>a</i>', '', ''), 'first_readers:html', 'answers are plain text');
select is(pg_temp.answer('05', (select id from old_copy), E'The door.\nAnd the cat.', '', 'The last one.'), null, 'two answers are sent');
select is(pg_temp.answer('05', (select id from old_copy), 'Again', '', ''), 'first_readers:answered', 'once for each copy');
select is(jsonb_array_length(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) -> 'answers'), 2, 'the reader sees what they sent');
select is((select count(*)::integer from public.first_reader_answers), 0,
  'denied: first_reader_answers_no_client: the reader reads nothing straight from the table');
select pg_temp.sign_in('01');
create temp table received as
  select (public.first_readers_page('fr71200a') #>> '{people,1,answers_id}')::uuid as id;
grant select on received to authenticated;
select is(public.first_reader_answers_received((select id from received)) #>> '{reader,handle}', 'pending_check',
  'allowed: first_readers_no_client: the writer reads who answered through the page');
select is(public.first_reader_answers_received((select id from received)) #>> '{answers,0,body}', E'The door.\nAnd the cat.',
  'allowed: first_reader_answers_no_client: the writer reads the answers through the function, with their lines');
select is(public.first_reader_answers_received((select id from received)) #>> '{answers,1,question}', 'Which line would you keep?',
  'an empty answer is left out');
select is((select count(*)::integer from jsonb_array_elements(public.my_notifications(null, 20) -> 'notifications') as note
           where note ->> 'kind' = 'first_reader_answered' and note::text not like '%And the cat%'), 1,
  'the writer gets one notification, without the words');
select pg_temp.sign_in('15');
select is(public.first_reader_answers_received((select id from received)), null, 'another reader gets nothing');
select pg_temp.as_owner();
select is((select count(*)::integer from public.email_outbox join public.notifications on notifications.id = any(email_outbox.notification_ids) where notifications.kind::text like 'first_reader%'), 0, 'no email is sent');

/* ---------- 7. A new version ---------- */

select pg_temp.sign_in('01');
select public.share_with_first_readers('fr71200a', '{}', pg_temp.questions());
select is((select count(*)::integer from jsonb_array_elements(public.first_readers_page('fr71200a') -> 'people')), 2, 'the same two people read on');
select pg_temp.sign_in('05');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) #>> '{copy,body}', 'The second draft.', 'they get the new version');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) ->> 'has_answered', 'false', 'and may answer it');
select pg_temp.sign_in('15');
select is(pg_temp.answer('15', (select id from old_copy), 'Late.', '', ''), null, 'who was reading the older version can still send answers for it');
select is(pg_temp.answer('15', pg_temp.copy_of('fr71200a'), 'New.', '', ''), null, 'and later for the new one');
select is(pg_temp.answer('15', (select id from old_copy), 'Late.', '', ''), 'first_readers:answered', 'but never twice');

/* ---------- 8. Deleting an answer ---------- */

select pg_temp.sign_in('01');
select public.delete_first_reader_answer((public.first_reader_answers_received((select id from received)) #>> '{answers,0,id}')::uuid);
select is(public.first_reader_answers_received((select id from received)) #>> '{answers,0,state}', 'deleted', 'a deleted answer leaves a line');
select is(public.first_reader_answers_received((select id from received)) #> '{answers,0,body}', 'null'::jsonb, 'without its words');
select pg_temp.sign_in('05');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) #>> '{answers,0,body}', 'The last one.', 'it is gone for the reader too');
select public.delete_first_reader_answer((public.first_reader_item(pg_temp.row_of('fr71200a', '05')) #>> '{answers,0,id}')::uuid);
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) -> 'answers', '[]'::jsonb, 'a reader deletes their own answer');

/* ---------- 9. No thanks, and leaving ---------- */

select pg_temp.sign_in('01');
select pg_temp.share('fr71200b', 'pending_check', 'teacher');
create temp table before_no as select public.first_readers_page('fr71200b') as page;
grant select on before_no to authenticated;
select pg_temp.sign_in('05');
select is(public.answer_first_reader_request(pg_temp.row_of('fr71200b', '05'), false) ->> 'state', 'closed', 'No thanks closes the request');
select is((select count(*)::integer from jsonb_array_elements(public.my_notifications(null, 20) -> 'notifications') as note
           where note #>> '{first_reader,id}' = pg_temp.row_of('fr71200b', '05')::text), 0, 'and it leaves the Inbox');
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200b'), (select page from before_no), 'the writer isn''t told');
select public.remove_first_reader(pg_temp.row_of('fr71200b', '05'));
select is(pg_temp.hint_of($$select public.add_first_reader('fr71200b', 'pending_check')$$), 'first_readers:cannot_add:pending_check',
  'and can''t ask again for this chapter');
select pg_temp.sign_in('07');
select public.answer_first_reader_request(pg_temp.row_of('fr71200b', '07'), true);
select public.leave_first_readers(pg_temp.row_of('fr71200b', '07'));
select is(public.first_reader_item(pg_temp.row_of('fr71200b', '07')) ->> 'state', 'closed', 'a reader leaves with one press');
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200b') #>> '{people,0,is_reading}', 'false', 'the writer reads that this person no longer reads');

/* ---------- 10. What ends a share ---------- */

select pg_temp.as_owner();
create function pg_temp.live(wanted_code text) returns integer language sql security definer as $$
  select count(*)::integer from public.first_reader_copies as copies join public.chapters on chapters.id = copies.chapter_id
  where chapters.code = wanted_code and copies.ended_at is null;
$$;
grant execute on function pg_temp.live(text) to authenticated;
select pg_temp.sign_in('01');
select is(public.stop_first_readers('fr71200a') -> 'people', '[]'::jsonb, 'the writer stops sharing');
select is(public.first_readers_page('fr71200a') -> 'questions', 'null'::jsonb, 'and doesn''t get the copy back either');
select pg_temp.sign_in('05');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) - 'id' - 'writer' - 'story_title' - 'report_copy_id',
  '{"state": "closed", "rating": null, "copy": null, "has_answered": false, "answers": [], "published": null}'::jsonb,
  'an ended share gives its reader no text');
select isnt(public.first_reader_item(pg_temp.row_of('fr71200a', '05')) ->> 'report_copy_id', null, 'only the way to report it');
select pg_temp.sign_in('01');
select pg_temp.share('fr71200a', 'blocker');
select pg_temp.as_owner();
update public.stories set first_published_at = now() where id = '00000000-0000-4000-9000-000000071200';
update public.chapters set status = 'published', published_title = draft_title, published_body = draft_body, first_published_at = now(),
  published_word_count = 3 where code = 'fr71200a';
select is(pg_temp.live('fr71200a'), 0, 'publishing the chapter ends the share');
select pg_temp.sign_in('15');
select is(public.first_reader_item(pg_temp.row_of('fr71200a', '15')) #>> '{published,chapter_code}', 'fr71200a', 'and its reader finds the published chapter');
select pg_temp.sign_in('01');
select is(public.first_readers_page('fr71200a') ->> 'problem', 'published', 'a published chapter can''t be shared');
select pg_temp.share('fr71200b', 'blocker');
select is(pg_temp.live('fr71200b'), 1, 'another chapter is shared');
select public.delete_chapter('fr71200b');
select is(pg_temp.live('fr71200b'), 0, 'deleting the chapter ends its share');
select pg_temp.as_owner();
select pg_temp.add_draft('fr71200e', 5, 'Fifth', 'Words.');
select pg_temp.sign_in('01');
select pg_temp.share('fr71200e', 'blocker');
select pg_temp.as_owner();
update public.stories set deleted_at = now() where id = '00000000-0000-4000-9000-000000071200';
select is(pg_temp.live('fr71200e'), 0, 'deleting the story ends every share in it');
update public.stories set deleted_at = null where id = '00000000-0000-4000-9000-000000071200';

/* ---------- 11. The limits ---------- */

-- Twenty-one more adults, m01 to m21, who can all be written to.
insert into auth.users (id, email, email_confirmed_at, raw_app_meta_data, raw_user_meta_data)
  select ('00000000-0000-4000-8000-0000007120' || lpad(n::text, 2, '0'))::uuid, 'm' || n || '@personas.test', now(),
    '{"seed_persona": true}', '{}' from generate_series(1, 21) as n;
insert into public.profiles (id, birth_year, age_check_result, age_checked_at, age_check_method, handle, country_code)
  select id, 1990, '18_or_over', now(), 'facial_estimation', 'reader_m' || right(id::text, 2), 'RO' from auth.users
  where id::text like '00000000-0000-4000-8000-0000007120%';
insert into public.consents (user_id, legal_document_version_id, method)
  select profiles.id, given.legal_document_version_id, given.method from public.profiles
  cross join (select distinct legal_document_version_id, method from public.consents where user_id = pg_temp.member('01')) as given
  where profiles.id::text like '00000000-0000-4000-8000-0000007120%' on conflict do nothing;
select is((select string_agg(distinct public.account_state(id)::text, ',') from public.profiles
  where id::text like '00000000-0000-4000-8000-0000007120%'), 'active', 'the new readers are active');
delete from public.first_readers;
select pg_temp.sign_in('01');
select is(pg_temp.hint_of($$select pg_temp.share('fr71200e', 'reader_m01', 'reader_m02', 'reader_m03', 'reader_m04', 'reader_m05', 'reader_m06')$$),
  'first_readers:full', 'five people at a time');
create function pg_temp.share_with(first_number integer, last_number integer) returns text language sql as $$
  select pg_temp.hint_of(format('select public.share_with_first_readers(''fr71200e'', %L, pg_temp.questions())',
    (select array_agg('reader_m' || lpad(n::text, 2, '0')) from generate_series(first_number, last_number) as n)));
$$;
select is(pg_temp.share_with(1, 5), null, 'five are fine');
select is(pg_temp.hint_of($$select public.add_first_reader('fr71200e', 'reader_m06')$$), 'first_readers:full', 'a sixth isn''t');
select public.remove_first_reader(pg_temp_row) from (select (person ->> 'id')::uuid as pg_temp_row
  from jsonb_array_elements(public.first_readers_page('fr71200e') -> 'people') as person) as listed;
select is(pg_temp.live('fr71200e'), 0, 'removing the last person ends the share');
select is(pg_temp.hint_of($$select public.add_first_reader('fr71200e', 'reader_m06')$$), 'first_readers:not_shared', 'then nobody can be added to it');
select is(pg_temp.share_with(6, 10), null, 'ten in a day');
select public.stop_first_readers('fr71200e');
select is(pg_temp.share_with(11, 15), null, 'fifteen');
select public.stop_first_readers('fr71200e');
select is(pg_temp.share_with(16, 20), null, 'twenty');
select public.stop_first_readers('fr71200e');
select is(pg_temp.share_with(21, 21), 'first_readers:daily', 'and no more on the same day');

/* ---------- 12. The data copy ---------- */

select pg_temp.as_owner();
delete from public.first_readers;
delete from public.first_reader_answers;
select pg_temp.sign_in('01');
select pg_temp.share('fr71200e', 'pending_check', 'teacher', 'blocker');
select pg_temp.sign_in('07');
select public.answer_first_reader_request(pg_temp.row_of('fr71200e', '07'), false);
select pg_temp.sign_in('05');
select public.answer_first_reader_request(pg_temp.row_of('fr71200e', '05'), true);
select public.send_first_reader_answers(pg_temp.row_of('fr71200e', '05'), pg_temp.copy_of('fr71200e'), array['Mine.', '', '']);
select pg_temp.as_owner();
create temp table copies_of as select suffix, public.export_tables_of(pg_temp.member(suffix)) as part from unnest(array['01', '05', '07']) as suffix;
select is((select part #>> '{first_reader_answers,0,answer}' from copies_of where suffix = '05'), 'Mine.', 'a reader''s data copy has their answers');
select is((select part #>> '{first_readers,0,writer_handle}' from copies_of where suffix = '05'), 'adult_writer', 'and who shared with them');
select is((select part::text like '%What stayed%' and part::text not like '%Words.%' from copies_of where suffix = '05'), true,
  'with the question, without the writer''s chapter');
select is((select part -> 'first_reader_answers' from copies_of where suffix = '01'), '[]'::jsonb, 'the writer''s has no answers of others');
select is((select part::text like '%"Words."%' from copies_of where suffix = '01'), true, 'it has their own copies');
select is((select (part -> 'first_readers')::text ~ 'declined|agreed|closed' from copies_of where suffix = '01'), false,
  'and never a No thanks');
select isnt((select part #>> '{first_readers,0,declined_at}' from copies_of where suffix = '07'), null, 'the person who said it has it in theirs');

select * from finish();
rollback;

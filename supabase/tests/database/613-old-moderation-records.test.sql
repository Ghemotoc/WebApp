-- Database tests for the end of reports, cases and data requests (story S1-E13-07; the PRIVACY thread,
-- 23 Dec 2026; GDPR art. 5(1)(e)).
-- What it proves:
-- - a case goes 3 years after its decision with its report, decision, statement, appeal, referral,
--   ended warning, cut-out words and removed picture; one day before, everything is still there;
-- - what the case removed stays hidden from readers;
-- - a case stays while an appeal is open, 3 years from an appeal's decision, while an order, evidence
--   about an abuse image or a ban needs it, 5 years for a sexual image of a child, and while it is open;
-- - a reading list held by a case goes once its case is gone;
-- - an old warning, report and picture without a case go by their own date, a new one stays;
-- - a data request goes 3 years after it was closed; an open one and a newer one stay;
-- - the nightly job runs both, and nobody can call them.
-- Personas: adult_writer (…01), blocked (…16), moderator (…10). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(28);

create function pg_temp.member(persona text) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
create function pg_temp.case_id(number integer) returns uuid language sql as $$
  select ('61300000-0000-4000-9500-' || lpad(number::text, 12, '0'))::uuid;
$$;
-- A decided case about a story of adult_writer, that old, with one statement of reasons.
create function pg_temp.add_case(number integer, age interval, item uuid default null,
  kind public.reportable_type default 'story', reason public.report_reason default 'harassment')
returns uuid language sql as $$
  insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason,
    status, decision, decided_at, decided_by_user_id)
  values (pg_temp.case_id(number), 'C-613' || number, pg_temp.member('01'), kind,
    coalesce(item, '61300000-0000-4000-9000-000000000001'), 'report', 'two_days', now(), reason,
    'decided', 'remove', now() - age, pg_temp.member('10'));
  insert into public.statements_of_reasons (id, reference, user_id, case_id, action, ground, ground_key, language,
    appeal_until, issued_at)
  values (pg_temp.case_id(number), 'S-613' || number, pg_temp.member('01'), pg_temp.case_id(number), 'remove',
    (enum_range(null::public.statement_ground))[1], 'harassment', 'en', now() - age + interval '6 months', now() - age);
  select pg_temp.case_id(number);
$$;
create function pg_temp.add_appeal(number integer, decided_ago interval) returns void language sql as $$
  insert into public.appeals (reference, user_id, statement_id, explanation, status, decided_at, decided_by_user_id, decision_note)
  values ('A-613' || number, pg_temp.member('01'), pg_temp.case_id(number), 'It is not so.',
    case when decided_ago is null then 'open' else 'upheld' end::public.appeal_status, now() - decided_ago,
    case when decided_ago is not null then pg_temp.member('10') end, case when decided_ago is not null then 'Stays.' end);
$$;
create function pg_temp.add_picture(number integer, linked_case uuid, age interval) returns uuid language sql as $$
  insert into public.picture_checks (id, user_id, bucket, path, kind, status, case_id, updated_at)
  values (pg_temp.case_id(number), pg_temp.member('01'), 'covers', '61300000/' || number || '.jpg', 'cover',
    'removed', linked_case, now() - age)
  returning id;
$$;
create function pg_temp.is_there(number integer) returns boolean language sql as $$
  select exists (select 1 from public.cases where cases.id = pg_temp.case_id(number));
$$;

/* ---------- Test data ---------- */

insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, completion_status)
  select '61300000-0000-4000-9000-000000000001', pg_temp.member('01'), 'old613-1', 'Old story', 'en',
    (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing';
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status)
  values ('61300000-0000-4000-9000-000000000002', '61300000-0000-4000-9000-000000000001', pg_temp.member('01'),
    'old61301', 1, 'One', 'Some words.', 2, 'draft');

/* ---------- 1. A case and everything that belongs to it ---------- */

select pg_temp.add_case(1, interval '3 years' - interval '1 day');
select pg_temp.add_appeal(1, interval '3 years' - interval '1 day');
insert into public.reports (user_id, item_type, item_id, reported_user_id, reason, reporter_age_band, reference, case_id, closed_at)
  values (pg_temp.member('16'), 'story', '61300000-0000-4000-9000-000000000001', pg_temp.member('01'), 'harassment',
    '18_plus', 'R-61301', pg_temp.case_id(1), now() - interval '3 years');
insert into public.case_actions (case_id, user_id, action, note) values (pg_temp.case_id(1), pg_temp.member('10'), 'remove', 'Goes.');
insert into public.safeguarding_referrals (case_id, user_id, authority_name) values (pg_temp.case_id(1), pg_temp.member('10'), 'Police');
insert into public.sanctions (user_id, kind, case_id, applied_by_user_id, note, starts_at)
  values (pg_temp.member('01'), 'warning', pg_temp.case_id(1), pg_temp.member('10'), 'Warned in 613.', now() - interval '3 years');
insert into public.moderated_items (user_id, item_type, item_id, state, case_id, moderated_by_user_id, note)
  values (pg_temp.member('01'), 'story', '61300000-0000-4000-9000-000000000001', 'removed', pg_temp.case_id(1),
    pg_temp.member('10'), 'Why it was removed.');
insert into public.story_revisions (id, user_id, story_id, chapter_id, changed_by_user_id, change_kind, reason_code, reason_text,
    before_values, after_values)
  values ('61300000-0000-4000-9000-000000000003', pg_temp.member('01'), '61300000-0000-4000-9000-000000000001',
    '61300000-0000-4000-9000-000000000002', pg_temp.member('10'), 'passage', 'personal_data', 'A name.', '{}', '{}');
insert into public.removed_passages (user_id, story_id, chapter_id, story_revision_id, case_id, removed_by_user_id,
    removed_text, marker_starts_at, marker)
  values (pg_temp.member('01'), '61300000-0000-4000-9000-000000000001', '61300000-0000-4000-9000-000000000002',
    '61300000-0000-4000-9000-000000000003', pg_temp.case_id(1), pg_temp.member('10'), 'Cut words.', 1, '[Removed]');
select pg_temp.add_picture(1, pg_temp.case_id(1), interval '1 day');

select public.purge_old_moderation_records();
select ok(pg_temp.is_there(1), 'a day before the 3 years are over the case is still there');

update public.cases set decided_at = now() - interval '3 years 1 day' where id = pg_temp.case_id(1);
update public.appeals set decided_at = now() - interval '3 years 1 day' where reference = 'A-6131';
select ok(public.purge_old_moderation_records() >= 1, 'the job counts what it deleted');
select ok(not pg_temp.is_there(1), 'a case goes 3 years after its decision');
select is((select count(*)::int from public.reports where reference = 'R-61301'), 0, 'its report goes');
select is((select count(*)::int from public.case_actions where note = 'Goes.'), 0, 'its decision and note go');
select is((select count(*)::int from public.statements_of_reasons where reference = 'S-6131'), 0, 'its statement of reasons goes');
select is((select count(*)::int from public.appeals where reference = 'A-6131'), 0, 'its appeal goes');
select is((select count(*)::int from public.safeguarding_referrals where case_id = pg_temp.case_id(1)), 0, 'its referral goes');
select is((select count(*)::int from public.sanctions where note = 'Warned in 613.'), 0, 'its warning goes');
select is((select count(*)::int from public.removed_passages where removed_text = 'Cut words.'), 0,
  'the words staff cut out go, not only their link to the case');
select is((select count(*)::int from public.picture_checks where id = pg_temp.case_id(1)), 0,
  'the row of the removed picture goes, so the Storage sweep takes the file');
select ok(public.is_moderated_away('story', '61300000-0000-4000-9000-000000000001'), 'the removed story stays hidden');
select is((select note from public.moderated_items where item_id = '61300000-0000-4000-9000-000000000001'),
  'The case is deleted.', 'and the reason is no longer kept');

/* ---------- 2. What keeps a case ---------- */

select pg_temp.add_case(2, interval '4 years');
select pg_temp.add_appeal(2, null);
select pg_temp.add_case(3, interval '4 years');
select pg_temp.add_appeal(3, interval '2 years');
select pg_temp.add_case(4, interval '4 years');
update public.cases set preserve_until = now() + interval '1 day' where id = pg_temp.case_id(4);
select pg_temp.add_case(5, interval '6 years');
insert into public.abuse_image_evidence (user_id, case_id, case_reference, picture_kind, uploaded_at, source, description, keep_until)
  values (pg_temp.member('01'), pg_temp.case_id(5), 'C-6135', 'cover', now() - interval '6 years', 'moderator', 'For the test.',
    now() + interval '1 day');
select pg_temp.add_case(6, interval '4 years');
insert into public.sanctions (user_id, kind, case_id, applied_by_user_id, note, starts_at)
  values (pg_temp.member('01'), 'ban', pg_temp.case_id(6), pg_temp.member('10'), 'Banned in 613.', now() - interval '4 years');
select pg_temp.add_case(7, interval '4 years', kind => 'story', reason => 'child_sexual_content');
select pg_temp.add_case(8, interval '5 years 1 day', kind => 'story', reason => 'child_sexual_content');
insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, received_at, deadline_at)
  values (pg_temp.case_id(9), 'C-6139', pg_temp.member('01'), 'story', '61300000-0000-4000-9000-000000000001', 'report',
    'two_days', now() - interval '4 years', now());

select public.purge_old_moderation_records();
select ok(pg_temp.is_there(2), 'a case with an open appeal stays');
select ok(pg_temp.is_there(3), 'a case stays 3 years from the decision on its appeal');
select ok(pg_temp.is_there(4), 'a case that an authority asked to keep stays');
select ok(pg_temp.is_there(5), 'a case with evidence about an abuse image stays as long as the evidence');
select ok(pg_temp.is_there(6), 'the case of a ban that stands stays');
select ok(pg_temp.is_there(7) and not pg_temp.is_there(8), 'a case about a sexual image of a child stays 5 years');
select ok(pg_temp.is_there(9), 'an open case stays, however old');

/* ---------- 3. What has no case ---------- */

insert into public.reading_lists (id, user_id, name, deleted_at)
  values ('61300000-0000-4000-9000-000000000010', pg_temp.member('01'), 'Held in 613', now());
select pg_temp.add_case(10, interval '1 year', '61300000-0000-4000-9000-000000000010', 'reading_list');
insert into public.sanctions (user_id, kind, applied_by_user_id, note, starts_at) values
  (pg_temp.member('16'), 'warning', pg_temp.member('10'), 'Old warning 613.', now() - interval '4 years'),
  (pg_temp.member('16'), 'warning', pg_temp.member('10'), 'New warning 613.', now() - interval '1 year');
insert into public.reports (user_id, item_type, item_id, reported_user_id, reason, reporter_age_band, reference, closed_at) values
  (pg_temp.member('16'), 'story', '61300000-0000-4000-9000-000000000001', pg_temp.member('01'), 'harassment', '18_plus',
    'R-61302', now() - interval '4 years'),
  (pg_temp.member('16'), 'chapter', '61300000-0000-4000-9000-000000000002', pg_temp.member('01'), 'harassment', '18_plus',
    'R-61303', now() - interval '1 year');
select pg_temp.add_picture(11, null, interval '4 years');
select pg_temp.add_picture(12, null, interval '1 year');

select public.purge_old_moderation_records();
select is((select count(*)::int from public.reading_lists where name = 'Held in 613'), 1, 'a deleted reading list stays with its case');
select is((select array_agg(note) from public.sanctions where note like '%warning 613.'), array['New warning 613.'],
  'a warning without a case goes after 3 years, a newer one stays');
select is((select array_agg(reference) from public.reports where reference in ('R-61302', 'R-61303')), array['R-61303'],
  'a closed report without a case goes after 3 years, a newer one stays');
select is((select array_agg(path) from public.picture_checks where path like '61300000/%'), array['61300000/12.jpg'],
  'a picture removed without a case goes after 3 years, a newer one stays');
update public.cases set decided_at = now() - interval '4 years' where id = pg_temp.case_id(10);
select public.purge_old_moderation_records();
select is((select count(*)::int from public.reading_lists where name = 'Held in 613'), 0, 'and goes with it, the same night');

/* ---------- 4. Data requests, and the nightly job ---------- */

insert into public.data_requests (reference, user_id, request_type, channel, received_on, due_on, identity, state, outcome,
    closed_at, created_by_user_id, handled_by_user_id)
  select row.reference, pg_temp.member('01'), (enum_range(null::public.data_request_type))[1],
    (enum_range(null::public.data_request_channel))[1], date '2020-01-01', date '2020-02-01',
    (enum_range(null::public.data_request_identity))[1], row.state::public.data_request_state, row.outcome, row.closed_at,
    pg_temp.member('09'), pg_temp.member('09')
  from (values ('D-61301', 'closed', 'Sent.', now() - interval '3 years 1 day'),
               ('D-61302', 'closed', 'Sent.', now() - interval '2 years'),
               ('D-61303', 'open', null, null)) as row (reference, state, outcome, closed_at);
select public.run_retention_jobs();
select is((select array_agg(reference order by reference) from public.data_requests where reference like 'D-6130_'),
  array['D-61302', 'D-61303'], 'a data request goes 3 years after it was closed; a newer and an open one stay');
select is((select array_agg(job_name order by job_name) from public.retention_runs
    where ran_at = now() and job_name in ('purge_old_moderation_records', 'purge_old_data_requests')),
  array['purge_old_data_requests', 'purge_old_moderation_records'], 'the nightly job runs both and writes it down');
select ok(not has_function_privilege('authenticated', 'public.purge_old_moderation_records()', 'execute')
    and not has_function_privilege('authenticated', 'public.purge_old_data_requests()', 'execute')
    and not has_function_privilege('anon', 'public.delete_removed_pictures(uuid)', 'execute'),
  'denied: no member or visitor can start the clean-up');

select * from finish();
rollback;

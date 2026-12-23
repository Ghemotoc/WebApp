-- Database tests for the deletion a banned person asks for (S1-E13-11; Laura, LEGAL, and Vera, PRIVACY,
-- 23 Dec 2026; GDPR art. 17).
-- What it proves:
-- - with the switch off staff can plan nothing and the nightly job deletes nothing;
-- - only staff who handle data requests plan it, with a note; a case about a child needs safeguarding
--   staff, and an undecided one stops it;
-- - the letter holds a fresh copy link, the date, what is kept and for how long; the parent's letter goes
--   to the address in the agreement, names the account and holds no link and no number of years;
-- - the content goes only after the date AND after the copy link was used or ran out; never while a
--   letter is still on its way;
-- - stories, chapters, comments, posts, threads, messages, pictures and the archive go; another person's
--   words stay; forum posts lose their words;
-- - only the item an open appeal is about waits, and the sign-in address with it; after the decision the
--   next night finishes it;
-- - evidence about a child abuse image keeps the sign-in address, not the content;
-- - afterwards the ban still refuses the same email address;
-- - staff stop it, or hurry it once the copy was opened; a lifted ban stops it;
-- - an account that was already closing when the ban came gets the letter and goes the same way.
-- Personas: adult_writer (…01), teen_17 (…02), kid_14_ok (…03), blocker (…15), blocked (…16),
-- moderator with safeguarding (…10), support (…11), admin (…09). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(77);

-- The switch is on since S1-E14-12; this test begins with it off, so it goes off first.
update public.feature_flags set is_enabled = false where key = 'banned_account_rights';

create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
create function pg_temp.as_owner() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
create function pg_temp.member(persona text) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
-- The SQLSTATE and the hint a statement raises, as "23514:hint", or null.
create function pg_temp.problem(statement text) returns text language plpgsql as $$
declare
  found_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics found_hint = pg_exception_hint;
  return sqlstate || ':' || coalesce(found_hint, '');
end;
$$;
-- Every due email, as our email server gets it.
create function pg_temp.claimed() returns jsonb language sql security definer as $$
  select public.email_worker_claim(
    (select decrypted_secret from vault.decrypted_secrets where name = 'email_worker_key'), 100);
$$;
-- The claimed email to one address, and the address of a persona.
create function pg_temp.letter_to(emails jsonb, address text) returns jsonb language sql as $$
  select email from jsonb_array_elements(emails) as email where email ->> 'to' = address limit 1;
$$;
create function pg_temp.address(persona text) returns text language sql security definer as $$
  select users.email from auth.users where users.id = pg_temp.member(persona);
$$;
-- All claimed letters have left.
create function pg_temp.letters_leave() returns void language sql security definer as $$
  update public.email_outbox set sent_at = now() where sent_at is null;
$$;
-- The open request to delete one persona's data.
create function pg_temp.request_of(persona text) returns uuid language sql security definer as $$
  select data_requests.id from public.data_requests
  where data_requests.user_id = pg_temp.member(persona) and data_requests.request_type = 'delete' limit 1;
$$;
-- The days pass: the deletion's date has come and the copy link ran out.
create function pg_temp.time_passes(persona text) returns void language sql security definer as $$
  update public.account_deletions set requested_at = now() - interval '20 days', delete_after = now() - interval '1 day'
  where user_id = pg_temp.member(persona) and cancelled_at is null and completed_at is null;
  update public.banned_account_copy_links
  set expires_at = now() - interval '1 day', opened_at = opened_at - interval '2 hours'
  where user_id = pg_temp.member(persona);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;
create temporary table kept (label text primary key, words text, document jsonb);
grant all on kept to anon, authenticated;

/* ---------- Test data ---------- */

update public.email_outbox set sent_at = now() where sent_at is null;
-- The seed's own open cases about the writer would hold items too.
update public.cases set status = 'decided', decision = 'no_action', decided_at = now(), decided_by_user_id = pg_temp.member('10')
where cases.user_id = pg_temp.member('01') and cases.status = 'open';
-- The writer: "Goes" (two chapters, a picture) and "Stays" (one chapter), the story an appeal is about.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, completion_status)
  select ('62400000-0000-4000-9000-00000000000' || listed.n)::uuid, pg_temp.member(listed.persona), 'del624-' || listed.n,
    listed.title, 'en', (select id from public.categories where slug = 'fiction'), 'all_ages', 'ongoing'
  from (values (1, '01', 'Goes'), (2, '01', 'Stays'), (3, '02', 'Another writer')) as listed(n, persona, title);
insert into public.chapters (id, story_id, user_id, code, position, draft_title, draft_body, word_count, status)
  select ('62400000-0000-4000-9100-00000000000' || listed.n)::uuid, ('62400000-0000-4000-9000-00000000000' || listed.story)::uuid,
    pg_temp.member(listed.persona), 'd624000' || listed.n, listed.place, 'Chapter', 'Words.', 1, 'draft'
  from (values (1, 1, '01', 1), (2, 1, '01', 2), (3, 2, '01', 1), (4, 3, '02', 1)) as listed(n, story, persona, place);
insert into public.picture_checks (user_id, bucket, path, kind, story_id, chapter_id)
  values (pg_temp.member('01'), 'chapter-images', 'd624/1.png', 'chapter_picture',
    '62400000-0000-4000-9000-000000000001', '62400000-0000-4000-9100-000000000001');
insert into public.comments (id, user_id, chapter_id, body)
  values ('62400000-0000-4000-9200-000000000001', pg_temp.member('01'), '62400000-0000-4000-9100-000000000004', 'My comment.');
-- A thread only the writer wrote in, and one with another person's answer.
insert into public.forum_threads (id, user_id, forum_id, title)
  select ('62400000-0000-4000-9300-00000000000' || n)::uuid, pg_temp.member('01'), (select id from public.forums order by created_at limit 1), 'Thread ' || n
  from generate_series(1, 2) as n;
insert into public.forum_posts (id, user_id, thread_id, post_number, body)
  select ('62400000-0000-4000-9400-00000000000' || listed.n)::uuid, pg_temp.member(listed.persona),
    ('62400000-0000-4000-9300-00000000000' || listed.thread)::uuid, listed.place, listed.words
  from (values (1, '01', 1, 1, 'Alone'), (2, '01', 2, 1, 'First'), (3, '15', 2, 2, 'An answer')) as listed(n, persona, thread, place, words);
insert into public.story_archives (user_id, email_hash, handle, title, story, delete_after)
  values (pg_temp.member('01'), 'x', 'adult_writer', 'Archived', '{}', now() + interval '1 year');

/* ---------- 1. Off: nothing ---------- */

select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_apply_sanction(pg_temp.member('01'), 'ban', null, null, 'Spam', 'Spam.') $$,
  'a moderator bans the writer');
select pg_temp.sign_in('11');
select lives_ok($$ select public.admin_open_data_request(pg_temp.member('01'), 'delete', 'email', public.romania_today(), '') $$,
  'support logs the request that came by email');
select is(public.admin_banned_deletion(pg_temp.request_of('01')), null, 'off: the page shows no deletion');
select is(pg_temp.problem($$ select public.admin_plan_banned_deletion(pg_temp.request_of('01'), 'Asked') $$),
  '23514:not_banned', 'off: staff can plan none');
select pg_temp.as_owner();
select is(public.delete_banned_accounts(), 0, 'off: the nightly job does nothing');

/* ---------- 2. On: planning ---------- */

update public.feature_flags set is_enabled = true where key = 'banned_account_rights';
select pg_temp.letters_leave();
select pg_temp.sign_in('01');
select is(pg_temp.problem($$ select public.admin_plan_banned_deletion(pg_temp.request_of('01'), 'x') $$),
  '42501:not_allowed', 'denied: a member can''t plan a deletion');
select is(pg_temp.problem($$ select public.admin_banned_deletion(pg_temp.request_of('01')) $$),
  '42501:not_allowed', 'denied: nor see one');
select is(pg_temp.problem($$ select public.delete_banned_accounts() $$), '42501:', 'denied: nor run the nightly job');
select pg_temp.sign_in('10');
select is(pg_temp.problem($$ select public.admin_plan_banned_deletion(pg_temp.request_of('01'), 'x') $$),
  '42501:not_allowed', 'denied: a moderator doesn''t handle data requests');
select pg_temp.sign_in('11');
select is(pg_temp.problem($$ select public.admin_plan_banned_deletion(pg_temp.request_of('01'), ' ') $$),
  '23514:note', 'support needs a note');
select is(public.admin_banned_deletion(pg_temp.request_of('01')) -> 'is_planned', 'false'::jsonb, 'nothing is planned yet');
select is(public.admin_plan_banned_deletion(pg_temp.request_of('01'), 'Asked by email') -> 'is_planned', 'true'::jsonb,
  'allowed: support plans it');
select is(pg_temp.problem($$ select public.admin_plan_banned_deletion(pg_temp.request_of('01'), 'Again') $$),
  '23514:already_planned', 'only once');
select pg_temp.as_owner();
select ok((select delete_after between now() + interval '13 days' and now() + interval '15 days'
           from public.account_deletions where user_id = pg_temp.member('01')), 'the deletion comes 14 days later');
select is((select count(*)::integer from public.audit_log where action = 'banned_deletion.planned'
           and target_user_id = pg_temp.member('01') and reason = 'Asked by email'), 1, 'and it is in the staff log');
select ok(public.banned_deletion_date((now() + interval '10 days')::date) <= now() + interval '10 days'
          and public.banned_deletion_date((now() + interval '2 days')::date) = now() + interval '7 days',
  'the date keeps to the deadline of the request, but the copy link always has its seven days');

/* ---------- 3. The letter ---------- */

insert into kept (label, document) values ('letter', pg_temp.letter_to(pg_temp.claimed(), pg_temp.address('01')));
select is((select document ->> 'delivery' from kept where label = 'letter'), 'required', 'the letter can''t be switched off');
select matches((select document #>> '{items,0,account_copy,token}' from kept where label = 'letter'), '^[0-9a-f]{64}$',
  'it holds a new copy link');
select is((select (document #> '{items,0,account_deletion}') - 'delete_on' - 'reference' from kept where label = 'letter'),
  '{"keep_years": 3, "waits": false, "keeps_evidence": false, "username": null}'::jsonb,
  'it says how long the ban is kept, and that nothing waits');
select is((select document #>> '{items,0,account_deletion,delete_on}' from kept where label = 'letter'),
  (select (delete_after at time zone 'Europe/Bucharest')::date::text from public.account_deletions where user_id = pg_temp.member('01')),
  'and the date');

/* ---------- 4. The copy goes first ---------- */

update public.account_deletions set requested_at = now() - interval '20 days', delete_after = now() - interval '1 day'
where user_id = pg_temp.member('01');
select is(public.delete_banned_accounts(), 0, 'nothing is deleted while the letter is on its way');
select pg_temp.letters_leave();
select is(public.delete_banned_accounts(), 0, 'nor while the copy link still works unopened');
update public.banned_account_copy_links set opened_at = now() where user_id = pg_temp.member('01');
select is(public.delete_banned_accounts(), 0, 'nor in the hour after the person opened it');

/* ---------- 5. An open appeal: only its item waits ---------- */

insert into public.cases (id, reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason, status,
  decision, decided_at, decided_by_user_id)
  values ('62400000-0000-4000-9500-000000000001', 'C-62401', pg_temp.member('01'), 'story', '62400000-0000-4000-9000-000000000002',
    'report', 'two_days', now(), 'harassment', 'decided', 'remove', now(), pg_temp.member('10'));
update public.statements_of_reasons set case_id = '62400000-0000-4000-9500-000000000001'
where user_id = pg_temp.member('01') and action = 'ban';
insert into public.appeals (id, reference, user_id, statement_id, explanation, original_decider_user_id)
  select '62400000-0000-4000-9600-000000000001', 'A-62401', pg_temp.member('01'), statements_of_reasons.id, 'I disagree.', pg_temp.member('10')
  from public.statements_of_reasons where user_id = pg_temp.member('01') and action = 'ban';
select ok(public.content_is_held_for_moderation('story', '62400000-0000-4000-9000-000000000002'),
  'an open appeal holds the story it is about');
insert into public.writing_days (user_id, day, words) values (pg_temp.member('01'), '2026-12-01', 250) on conflict do nothing;
select pg_temp.time_passes('01');
select is(public.delete_banned_accounts(), 1, 'once the copy link is over, the content goes');
select is((select string_agg(slug, ',' order by slug) from public.stories where user_id = pg_temp.member('01')), 'del624-2',
  'every story goes, except the one the appeal is about');
select is((select string_agg(code, ',') from public.chapters where user_id = pg_temp.member('01')), 'd6240003',
  'which keeps its chapter');
select is((select count(*)::integer from public.comments where user_id = pg_temp.member('01') and body <> '')
  + (select count(*)::integer from public.messages where user_id = pg_temp.member('01'))
  + (select count(*)::integer from public.picture_checks where user_id = pg_temp.member('01'))
  + (select count(*)::integer from public.story_archives where user_id = pg_temp.member('01')), 0,
  'comments, messages, pictures and archived stories go');
select is((select count(*)::integer from public.forum_threads where id = '62400000-0000-4000-9300-000000000001'), 0,
  'a thread nobody else wrote in goes');
select is((select string_agg(coalesce(nullif(body, ''), '(erased)'), ',' order by post_number) from public.forum_posts
           where thread_id = '62400000-0000-4000-9300-000000000002'), '(erased),An answer',
  'in a thread with others the posts lose their words, and the other person''s post stays');
select is((select count(*)::integer from public.forum_posts where user_id = pg_temp.member('01') and body <> ''), 0,
  'no forum post of the person keeps its words');
select is((select row(content_deleted_at is not null, completed_at is null)::text from public.account_deletions
           where user_id = pg_temp.member('01')), '(t,t)', 'the deletion isn''t done yet');
select isnt(pg_temp.address('01'), pg_temp.member('01')::text || '@deleted.invalid',
  'the sign-in address waits, so the outcome of the appeal reaches the person');
select pg_temp.sign_in('11');
select is(public.admin_banned_deletion(pg_temp.request_of('01')) -> 'waits', '["appeal"]'::jsonb, 'staff see what it waits for');
select is(pg_temp.problem($$ select public.admin_change_banned_deletion(pg_temp.request_of('01'), 'stop', 'Changed their mind') $$),
  '23514:already_deleted', 'and can''t stop what already happened');
select pg_temp.as_owner();
insert into kept (label, words) values ('address', pg_temp.address('01'));
update public.appeals set status = 'upheld', decided_by_user_id = pg_temp.member('09'), decided_at = now(), decision_note = 'Stands'
where id = '62400000-0000-4000-9600-000000000001';
select pg_temp.letters_leave();
select is(public.delete_banned_accounts(), 0, 'the next night after the decision');
select is((select count(*)::integer from public.stories where user_id = pg_temp.member('01')), 0, 'the last story goes');
select is((select row(users.email = users.id || '@deleted.invalid', profiles.birth_date is null, profiles.deleted_at is not null)::text
           from auth.users join public.profiles on profiles.id = users.id where users.id = pg_temp.member('01')), '(t,t,t)',
  'and the sign-in address and the profile with it');
select ok((select completed_at is not null from public.account_deletions where user_id = pg_temp.member('01')), 'the deletion is done');
select is((select count(*)::integer from public.writing_days where user_id = pg_temp.member('01')), 0,
  'and the days on which the person wrote are gone');
select ok((public.active_sanction(pg_temp.member('01'), 'ban')).id is not null, 'the ban stands');
select ok(public.is_email_banned((select words from kept where label = 'address')), 'and the same address is still refused');

/* ---------- 6. Stop, hurry and a lifted ban ---------- */

select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_apply_sanction(pg_temp.member('16'), 'ban', null, null, 'Spam', 'Spam.') $$, 'a second ban');
select pg_temp.sign_in('11');
select lives_ok($$ select public.admin_open_data_request(pg_temp.member('16'), 'delete', 'email', public.romania_today(), '');
  select public.admin_plan_banned_deletion(pg_temp.request_of('16'), 'Asked') $$, 'with a planned deletion');
select is(pg_temp.problem($$ select public.admin_change_banned_deletion(pg_temp.request_of('16'), 'hurry', 'x') $$),
  '23514:copy_not_opened', 'it can''t be hurried before the copy was opened');
select is(public.admin_change_banned_deletion(pg_temp.request_of('16'), 'stop', 'Not their request') -> 'is_planned', 'false'::jsonb,
  'staff stop it');
select lives_ok($$ select public.admin_plan_banned_deletion(pg_temp.request_of('16'), 'Asked again') $$, 'and plan it again');
select pg_temp.as_owner();
select pg_temp.claimed();
select pg_temp.letters_leave();
update public.banned_account_copy_links set opened_at = now() where user_id = pg_temp.member('16');
select pg_temp.sign_in('11');
select ok((public.admin_change_banned_deletion(pg_temp.request_of('16'), 'hurry', 'Has the copy') ->> 'delete_after')::timestamptz
  <= now() + interval '1 second', 'after the person opened the copy, staff let it happen the next night');
select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_lift_sanction((select id from public.sanctions
    where user_id = pg_temp.member('16') and kind = 'ban' and lifted_at is null), 'Our mistake') $$, 'the ban is lifted first');
select pg_temp.as_owner();
select is((select count(*)::integer from public.account_deletions where user_id = pg_temp.member('16') and cancelled_at is null), 0,
  'and the deletion stops');

/* ---------- 7. A case about a child, and the evidence ---------- */

select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_apply_sanction(pg_temp.member('15'), 'ban', null, null, 'Case', 'Case.') $$, 'a third ban');
select pg_temp.as_owner();
select pg_temp.letters_leave();
insert into public.abuse_image_evidence (user_id, case_reference, picture_kind, uploaded_at, source, description, keep_until,
    created_at, updated_at, reported_at)
  values (pg_temp.member('15'), 'C-62402', 'avatar', now(), 'moderator', 'For the police.', now() + interval '5 years',
    now() - interval '1 hour', now() - interval '1 hour', now() - interval '1 hour');
select pg_temp.sign_in('11');
select lives_ok($$ select public.admin_open_data_request(pg_temp.member('15'), 'delete', 'email', public.romania_today(), '') $$,
  'support logs the request');
select is(public.admin_banned_deletion(pg_temp.request_of('15')) - 'delete_after' - 'letter_sent_at' - 'copy_opened_at'
    - 'content_deleted_at' - 'completed_at' - 'is_planned',
  '{"checks": ["safeguarding"], "waits": ["safeguarding"], "may_act": false}'::jsonb,
  'and learns only that another staff member handles it');
select is(pg_temp.problem($$ select public.admin_plan_banned_deletion(pg_temp.request_of('15'), 'x') $$), '42501:safeguarding',
  'denied: support can''t plan it');
-- The owner handles data requests and has the safeguarding permission.
select pg_temp.sign_in('08');
select lives_ok($$ select public.admin_plan_banned_deletion(pg_temp.request_of('15'), 'Checked') $$, 'allowed: safeguarding staff plan it');
select pg_temp.as_owner();
select is((pg_temp.letter_to(pg_temp.claimed(), pg_temp.address('15')) #> '{items,0,account_deletion}') - 'delete_on' - 'reference' - 'waits',
  '{"keep_years": 5, "keeps_evidence": true, "username": null}'::jsonb,
  'the letter says that evidence is kept, and the ban for five years');
select pg_temp.letters_leave();
select pg_temp.time_passes('15');
select is(public.delete_banned_accounts(), 1, 'the content goes');
select ok(pg_temp.address('15') not like '%@deleted.invalid', 'the sign-in address stays while the evidence does');

/* ---------- 8. A parent's request, and an account that was already closing ---------- */

update public.parental_consents set parent_email = 'parent.624@example.com', language = 'en'
where user_id = pg_temp.member('03') and status = 'agreed';
select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_apply_sanction(pg_temp.member('03'), 'ban', null, null, 'Spam', 'Spam.') $$, 'a ban of a child');
select pg_temp.sign_in('11');
select lives_ok($$ select public.admin_open_data_request(pg_temp.member('03'), 'delete', 'email', public.romania_today(), '') $$,
  'the parent asks for deletion');
select pg_temp.as_owner();
select pg_temp.letters_leave();
update public.data_requests set goes_to_parent = true, identity = 'asked' where id = pg_temp.request_of('03');
select pg_temp.sign_in('11');
select is(pg_temp.problem($$ select public.admin_plan_banned_deletion(pg_temp.request_of('03'), 'x') $$), '23514:identity_not_checked',
  'staff wait for the parent''s answer');
select pg_temp.as_owner();
update public.data_requests set identity = 'confirmed' where id = pg_temp.request_of('03');
select pg_temp.sign_in('11');
select lives_ok($$ select public.admin_plan_banned_deletion(pg_temp.request_of('03'), 'Parent confirmed') $$, 'then they plan it');
select pg_temp.as_owner();
insert into kept (label, document) values ('family', pg_temp.claimed());
select is(pg_temp.letter_to((select document from kept where label = 'family'), 'parent.624@example.com') #>> '{items,0,account_deletion,username}',
  (select handle from public.profiles where id = pg_temp.member('03')), 'the parent''s letter names the account');
select is(pg_temp.letter_to((select document from kept where label = 'family'), 'parent.624@example.com') #> '{items,0,account_copy}', null,
  'and holds no link to the copy');
select is(pg_temp.letter_to((select document from kept where label = 'family'), 'parent.624@example.com') #> '{items,0,account_deletion,keep_years}',
  'null'::jsonb, 'nor a number of years: five would tell the parent about a child image case');
select ok(pg_temp.letter_to((select document from kept where label = 'family'), pg_temp.address('03')) @? '$.items[*].account_copy',
  'the child''s own letter does');
-- A request that somebody closed too early: the planned deletion can still be stopped.
select pg_temp.sign_in('11');
select lives_ok($$ select public.admin_close_data_request(pg_temp.request_of('03'), 'Planned.') $$, 'a request is closed too early');
select is((public.admin_banned_deletion(pg_temp.request_of('03')) ->> 'may_act')::boolean, true, 'its deletion can still be changed');
select lives_ok($$ select public.admin_change_banned_deletion(pg_temp.request_of('03'), 'stop', 'The parent changed their mind') $$,
  'and stopped');
select is(pg_temp.problem($$ select public.admin_plan_banned_deletion(pg_temp.request_of('03'), 'x') $$), '23514:request_closed',
  'but a closed request plans nothing new');
select pg_temp.as_owner();

insert into public.account_deletions (user_id, delete_after, reason) values (pg_temp.member('02'), now() + interval '2 days', 'requested');
update public.profiles set deleted_at = now() where id = pg_temp.member('02');
select pg_temp.sign_in('10');
select lives_ok($$ select public.admin_apply_sanction(pg_temp.member('02'), 'ban', null, null, 'Spam', 'Spam.') $$,
  'a ban of a person who is already leaving');
select pg_temp.as_owner();
select is(public.delete_banned_accounts(), 0, 'the nightly job deletes nothing yet');
select ok((select letter_queued_at is not null and delete_after >= now() + interval '7 days' from public.account_deletions
           where user_id = pg_temp.member('02')), 'but queues the letter, and the copy link gets its days');
select ok(pg_temp.letter_to(pg_temp.claimed(), pg_temp.address('02')) is not null, 'which reaches a closing account');
select pg_temp.letters_leave();
select pg_temp.time_passes('02');
select is(public.purge_closed_accounts(), 0, 'the job for closed accounts leaves it alone');
select is(public.delete_banned_accounts(), 1, 'and this job deletes it');
select is((select count(*)::integer from cron.job where jobname = 'delete-banned-accounts'), 1, 'which runs every night');

select * from finish();
rollback;

-- Database tests for the Translate button and the second yes to a ban (story S1-E18-04, part 2).
-- What it proves:
-- - both switches start off, and with them off nobody gets a text to translate;
-- - a moderator gets the reported words, the words around them and the notes of reporters, never a
--   username, and each time is in the audit log without the words;
-- - a case about children's safety waits for its own switch; members and support staff get nothing;
-- - a ban on a translated case suspends the account and tells the person at once; a second moderator
--   closes it, or the same one after 24 hours while there is no other; another decision ends the
--   suspension; a case nobody translated is decided as before;
-- - the notice says that a machine translated the text;
-- - a language without a moderator who reads it opens only with the switch on.
begin;

create extension if not exists pgtap with schema extensions;

select plan(37);

-- This test is about closed languages. The site's own ones opened with S1-E18-22, so they are closed
-- again here, inside the test's transaction.
update public.languages set status = 'closed' where is_interface and code not in ('en', 'ro');
-- The switch that S1-E18-22 turned on is off again here, so a language needs a moderator who reads it.
update public.feature_flags set is_enabled = false where key in ('case_translation', 'reports_read_in_firefox');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- The hint of an error, or null when nothing went wrong.
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;
-- A case about a comment by the persona "blocker" (…15), reported by "teacher" (…07) with a note.
create function pg_temp.new_case(label text, words text, why public.report_reason) returns uuid language plpgsql as $$
declare
  comment_id uuid;
  case_id uuid;
begin
  insert into public.comments (user_id, chapter_id, body)
    select '00000000-0000-4000-8000-000000000015', chapters.id, words
    from public.chapters where chapters.code = 'trans667'
    returning id into comment_id;
  insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason)
    values ('R-667' || label, '00000000-0000-4000-8000-000000000015', 'comment', comment_id, 'report', 'same_day',
            now() + interval '1 day', why)
    returning id into case_id;
  insert into public.reports (user_id, item_type, item_id, reported_user_id, reason, details, reporter_age_band,
                              reference, case_id)
    values ('00000000-0000-4000-8000-000000000007', 'comment', comment_id, '00000000-0000-4000-8000-000000000015',
            why, 'Han hotar mig.', '18_plus', 'P-667' || label, case_id);
  return case_id;
end;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- The persona starts without sanctions of its own.
delete from public.banned_email_hashes where sanction_id in
  (select id from public.sanctions where user_id = '00000000-0000-4000-8000-000000000015');
delete from public.sanctions where user_id = '00000000-0000-4000-8000-000000000015';

insert into public.chapters (story_id, user_id, code, position, status, published_title, published_body)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'trans667', 99,
        'published', 'A chapter to comment on', 'Synthetic text.');

create temporary table made (label text primary key, id uuid) on commit drop;
grant all on made to authenticated;
insert into made values
  ('threat', pg_temp.new_case('1', 'Jag vet var du bor.', 'harassment')),
  ('child', pg_temp.new_case('2', 'Hur gammal är du?', 'threat_to_minor')),
  ('plain', pg_temp.new_case('3', 'Go away.', 'harassment')),
  ('mild', pg_temp.new_case('4', 'Vilken dålig bok.', 'harassment'));

/* ---------- The switches ---------- */

select results_eq($$ select key, is_enabled, is_public from public.feature_flags where key like 'case_translation%' order by key $$,
  $$ values ('case_translation', false, false), ('case_translation_safeguarding', false, false) $$,
  'both switches can be off, and neither is public');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(public.admin_case_translation((select id from made where label = 'threat')) -> 'is_offered', 'false'::jsonb,
  'with the switch off the page offers no button');
select throws_ok($$ select public.admin_case_texts_to_translate((select id from made where label = 'threat')) $$,
  '42501', null, 'and no text leaves');
select throws_ok($$ select public.admin_mark_case_translated((select id from made where label = 'threat')) $$,
  '42501', null, 'nor is a case marked');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(pg_temp.hint_of($$ select public.admin_set_language_status('da', 'open') $$), 'no_moderator',
  'a language without a moderator who reads it stays closed');

reset role;
update public.feature_flags set is_enabled = true where key = 'case_translation';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select isnt(coalesce(pg_temp.hint_of($$ select public.admin_set_language_status('da', 'open') $$), 'opened'), 'no_moderator',
  'with the switch on that check passes, and the others stay');

/* ---------- The texts ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(public.admin_case_translation((select id from made where label = 'threat')) -> 'is_offered', 'true'::jsonb,
  'the page offers the button');
select is(public.admin_case_texts_to_translate((select id from made where label = 'threat')),
  '[{"kind": "text", "text": "Jag vet var du bor.", "is_cut": false, "is_reported": true},
    {"kind": "report", "text": "Han hotar mig.", "is_cut": false, "is_reported": false}]'::jsonb,
  'a moderator gets the reported comment and the note of the reporter, and no username');
reset role;
select results_eq($$ select user_id, reason, before_values, after_values from public.audit_log
    where action = 'sensitive_read.case_translation' and target_id = (select id::text from made where label = 'threat') $$,
  $$ values ('00000000-0000-4000-8000-000000000010'::uuid, null::text, null::jsonb, null::jsonb) $$,
  'the audit log says who asked and for which case, without the words');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_case_texts_to_translate((select id from made where label = 'child')) $$,
  '42501', null, 'a case about a threat to a minor waits for its own switch');
select is(public.admin_case_translation((select id from made where label = 'child')) -> 'is_offered', 'false'::jsonb,
  'so its page has no button');
reset role;
update public.feature_flags set is_enabled = true where key = 'case_translation_safeguarding';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(public.admin_case_translation((select id from made where label = 'child')) -> 'is_offered', 'true'::jsonb,
  'which opens it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select throws_ok($$ select public.admin_case_texts_to_translate((select id from made where label = 'threat')) $$,
  '42501', null, 'denied: support staff');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000015');
select throws_ok($$ select public.admin_case_texts_to_translate((select id from made where label = 'threat')) $$,
  '42501', null, 'denied: a member, even the one who wrote the text');
select throws_ok($$ select public.admin_case_translation((select id from made where label = 'threat')) $$,
  '42501', null, 'who can''t see the state of the case either');

-- A long text is cut, around the passage when there is one.
reset role;
select is((select part -> 'is_cut' from public.case_translation_part('text', repeat('a', 4001), true, 4000) as part),
  'true'::jsonb, 'a text over 4,000 characters is cut, and says so');
select is(public.text_around_passage(repeat('a', 3000) || 'HERE' || repeat('b', 3000), 'HERE'),
  repeat('a', 1500) || 'HERE' || repeat('b', 1500), 'a reported passage keeps 1,500 characters on each side');
select is(public.text_around_passage('xxHEREyy', 'HERE'), 'xxHEREyy', 'or what there is, near the start');
select is(public.text_around_passage('The text', 'gone'), 'The text', 'a passage that is gone leaves the text whole');

/* ---------- The second yes ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select ok(public.admin_mark_case_translated((select id from made where label = 'threat')) is not null,
  'our server marks the case before it shows the translation');
select is(pg_temp.hint_of($$ select public.admin_decide_case((select id from made where label = 'threat'), 'ban', 'Threat.') $$),
  'person_message_missing', 'the first yes needs the reason for the person');
select is(public.admin_decide_case((select id from made where label = 'threat'), 'ban', 'Threat.', null,
  'You wrote "Jag vet var du bor."'), false, 'the first yes doesn''t close the account');
reset role;
select is(public.account_state('00000000-0000-4000-8000-000000000015')::text, 'suspended', 'it suspends it');
select is((select status::text from public.cases where id = (select id from made where label = 'threat')), 'open',
  'the case stays open');
select results_eq($$ select action::text, machine_translated, facts from public.statements_of_reasons
    where user_id = '00000000-0000-4000-8000-000000000015' and issued_at = now() $$,
  $$ values ('suspend', true, 'You wrote "Jag vet var du bor."') $$,
  'the person is told at once, with the reason and that a machine translated the text');
select is((select count(*)::integer from public.notifications where user_id = '00000000-0000-4000-8000-000000000015'
    and kind = 'moderation_decision' and created_at = now()), 1, 'in a notification');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(pg_temp.hint_of($$ select public.admin_decide_case((select id from made where label = 'threat'), 'ban', 'Yes.', null, 'Why.') $$),
  'second_yes_too_early', 'the same moderator can''t confirm it');
reset role;
update public.cases set ban_asked_at = now() - interval '25 hours' where id = (select id from made where label = 'threat');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(public.admin_case_translation((select id from made where label = 'threat')) -> 'needs_another_moderator',
  'true'::jsonb, 'not after 24 hours either, while there is another moderator');
reset role;
create temporary table other_staff on commit drop as
  select * from public.staff_roles where user_id <> '00000000-0000-4000-8000-000000000010';
delete from public.staff_roles where user_id <> '00000000-0000-4000-8000-000000000010';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(public.admin_case_translation((select id from made where label = 'threat')) -> 'may_confirm_ban', 'true'::jsonb,
  'the only moderator may, after 24 hours');
reset role;
insert into public.staff_roles select * from other_staff;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_decide_case((select id from made where label = 'threat'), 'ban', 'I agree.', null, 'You wrote a threat.'),
  true, 'a second moderator closes the account');
reset role;
select is(public.account_state('00000000-0000-4000-8000-000000000015')::text, 'banned', 'which is banned now');
select is((select public.ban_reasons_json(reference) -> 'machine_translated' from public.statements_of_reasons
    where case_id = (select id from made where label = 'threat')), 'true'::jsonb,
  'and the email with the reasons says that a machine translated the text');

/* ---------- Another decision, and a case nobody translated ---------- */

update public.sanctions set lifted_at = now(), lifted_by_user_id = '00000000-0000-4000-8000-000000000009'
  where user_id = '00000000-0000-4000-8000-000000000015' and lifted_at is null;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select public.admin_mark_case_translated((select id from made where label = 'mild'));
select public.admin_decide_case((select id from made where label = 'mild'), 'ban', 'Insult.', null, 'You insulted a writer.');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_decide_case((select id from made where label = 'mild'), 'no_action', 'Only an opinion.'), true,
  'a second moderator decides otherwise');
reset role;
select is((public.active_sanction('00000000-0000-4000-8000-000000000015', 'suspension')).id, null,
  'and the suspension ends at once');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(public.admin_decide_case((select id from made where label = 'plain'), 'ban', 'Harassment.', null, 'You harassed a member.'),
  true, 'a case nobody translated is decided with one yes, as before');
reset role;
select is((select machine_translated from public.statements_of_reasons
    where case_id = (select id from made where label = 'plain')), false, 'and its notice names no machine');
select is((select count(*)::integer from public.cases where translated_at is not null
    and id in (select id from made where label in ('threat', 'mild'))), 2, 'only the two pressed cases are marked');

select * from finish();
rollback;

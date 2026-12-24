-- Database tests for the opening of Swedish, Norwegian and Danish (story S1-E18-22).
-- What it proves:
-- - staff read reports in Firefox, and the Translate button stays off;
-- - a moderator says that they read a case there; a ban then waits for a second yes and the notice
--   says that a machine translated the text; nobody else can say it, and not on a decided case;
-- - the languages are open, with a name for every tag, genre and mood and checked report texts;
-- - a visitor is offered them, and search engines hear about their addresses;
-- - the audit log says that a release did it, not a member of staff;
-- - staff can close one of them and open it again on Settings, with the same checks.
-- Who runs it: CI's database job. What it checks: migration 20270205101510.
-- Personas: admin (…09), moderator (…10), support (…11), blocker (…15, the reported person).
-- Test data: one comment and its case.
begin;

create extension if not exists pgtap with schema extensions;

select plan(23);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to authenticated;

/* ---------- Reports are read in Firefox ---------- */

select results_eq(
  $$ select key, is_enabled, is_public from public.feature_flags
     where key like 'case_translation%' or key = 'reports_read_in_firefox' order by key $$,
  $$ values ('case_translation', false, false), ('case_translation_safeguarding', false, false),
            ('reports_read_in_firefox', true, false) $$,
  'staff read reports in Firefox, and the Translate button stays off');
select is(
  (select count(*)::integer from public.audit_log
   where actor = 'system' and action = 'settings.flag' and target_id = 'reports_read_in_firefox' and reason like 'S1-E18-22:%'), 1,
  'the audit log says that a release turned the setting on');

-- A case about a comment by the persona "blocker". The reason points to a child, the kind of case the
-- Translate button never gets, so it shows that Firefox covers it too.
delete from public.banned_email_hashes where sanction_id in
  (select id from public.sanctions where user_id = '00000000-0000-4000-8000-000000000015');
delete from public.sanctions where user_id = '00000000-0000-4000-8000-000000000015';
insert into public.chapters (story_id, user_id, code, position, status, published_title, published_body)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'opens678', 99,
        'published', 'A chapter to comment on', 'Synthetic text.');
create temporary table made (label text primary key, id uuid) on commit drop;
grant select on made to authenticated;
with written as (
  insert into public.comments (user_id, chapter_id, body)
  select '00000000-0000-4000-8000-000000000015', chapters.id, 'Synthetic comment.'
  from public.chapters where chapters.code = 'opens678' returning id
), opened as (
  insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at, top_reason)
  select 'R-678', '00000000-0000-4000-8000-000000000015', 'comment', written.id, 'report', 'same_day',
         now() + interval '1 day', 'threat_to_minor' from written returning id
)
insert into made select 'case', opened.id from opened;

select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select throws_ok($$ select public.admin_mark_case_read_in_firefox((select id from made)) $$,
  '42501', null, 'denied: support staff can''t say that they read a case');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000015');
select throws_ok($$ select public.admin_mark_case_read_in_firefox((select id from made)) $$,
  '42501', null, 'denied: a member');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select results_eq(
  $$ select state -> 'is_offered', state -> 'is_firefox_offered', state -> 'translated_at'
     from public.admin_case_translation((select id from made)) as state $$,
  $$ values ('false'::jsonb, 'true'::jsonb, 'null'::jsonb) $$,
  'the case page offers a moderator only "I read this in Firefox", also on a case about a child');
select isnt(public.admin_mark_case_read_in_firefox((select id from made)), null,
  'a moderator says that they read the case in Firefox');
select isnt(public.admin_mark_case_read_in_firefox((select id from made)), null, 'a second press changes nothing');
reset role;
select results_eq(
  $$ select user_id, reason, before_values, after_values from public.audit_log
     where action = 'case.read_in_firefox' and target_id = (select id::text from made) $$,
  $$ values ('00000000-0000-4000-8000-000000000010'::uuid, null::text, null::jsonb, null::jsonb) $$,
  'the audit log says once who read which case, and no words of it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(public.admin_decide_case((select id from made), 'ban', 'Threat.', null, 'You wrote a threat.'), false,
  'a ban then waits for a second yes');
reset role;
select results_eq(
  $$ select action::text, machine_translated from public.statements_of_reasons
     where user_id = '00000000-0000-4000-8000-000000000015' and issued_at = now() $$,
  $$ values ('suspend', true) $$, 'and the notice says that a machine translated the text');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_decide_case((select id from made), 'ban', 'I agree.', null, 'You wrote a threat.'), true,
  'a second moderator closes the account');
reset role;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_mark_case_read_in_firefox((select id from made)) $$,
  '23514', null, 'nobody says it on a decided case');
reset role;
update public.feature_flags set is_enabled = false where key = 'reports_read_in_firefox';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_mark_case_read_in_firefox((select id from made)) $$,
  '42501', null, 'with the setting off nobody says it at all');
reset role;
update public.feature_flags set is_enabled = true where key = 'reports_read_in_firefox';

/* ---------- The languages ---------- */

select is(
  (select count(*)::integer from public.languages
   where code in ('sv', 'nb', 'da') and is_interface and status = 'open' and are_report_texts_checked), 3,
  'every language of this group is open and its report texts are checked');
select is_empty(
  $$ select language_code, missing.kind, missing.english
     from unnest(array['sv', 'nb', 'da']) as language_code, public.names_missing_in(language_code) as missing $$,
  'no tag, genre or mood lacks a name in them');
select is(
  (select count(*)::integer from public.tag_names
   where language_code in ('sv', 'nb', 'da') and tag_id = public.tag_for_name('Coming of age')), 3,
  'a tag that the first lists left out has its name in each');

/* ---------- What a visitor and a search engine get ---------- */

set local role anon;
select is(
  (select count(*)::integer from public.story_language_choices() where code in ('sv', 'nb', 'da') and is_open), 3,
  'a visitor can choose each of them');
reset role;
select ok(
  (select listed_languages @> array['sv', 'nb', 'da'] from public.website_places() where country_code = 'RO'),
  'search engines hear about each of them');
select ok(exists (select 1 from public.sitemap_entries() where path = '/ro/sv/help'),
  'the sitemap lists the help centre in Swedish');

/* ---------- Who did it ---------- */

select is(
  (select count(*)::integer from public.audit_log
   where actor = 'system' and action in ('settings.language_status', 'settings.language_report_texts')
     and target_id in ('sv', 'nb', 'da') and reason like 'S1-E18-22:%'), 6,
  'the audit log names the release twice for each language: texts checked, language opened');

/* ---------- Staff can still close one ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_language_status('sv', 'closed'), 'closed'::public.language_status,
  'an admin closes Swedish on Settings');
reset role;
select ok(not (select listed_languages @> array['sv'] from public.website_places() where country_code = 'RO'),
  'and search engines stop hearing about it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select is(public.admin_set_language_status('sv', 'open'), 'open'::public.language_status,
  'the Settings page finds nothing missing and opens it again');
reset role;

select * from finish();
rollback;

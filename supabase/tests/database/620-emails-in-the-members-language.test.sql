-- Database tests for emails, messages and decisions in a person's own language (story S1-E18-03).
-- What it proves:
-- - the database keeps a person's language instead of turning it into English, and refuses a made-up one;
-- - the words the database writes itself are in that language once they exist, and in English until then,
--   never in Romanian: a ticket's subject, the statement about Adult work, the age check's ticket and its
--   answer, the messages about closing an account;
-- - new English words for a canned reply drop the old translations;
-- - the language chosen in Settings reaches the log-in record that Supabase Auth's emails read.
-- Test data: seed personas; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(25);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- The person's own language ---------- */

select is(public.written_language_for('sv'), 'sv', 'a Swedish member is written to in Swedish');
select is(public.written_language_for('ro'), 'ro', 'a Romanian member is written to in Romanian');
select is(public.written_language_for('xx'), 'en', 'an unknown language becomes English');
select is(public.written_language_for(null), 'en', 'no language at all becomes English, never Romanian');
select is(public.words_in_language('{"en": "Hello", "ro": "Bună"}', 'sv') #>> '{}', 'Hello',
  'a text without Swedish words is read in English');
select is(public.words_in_language('{"en": "Hello", "sv": "Hej"}', 'sv') #>> '{}', 'Hej',
  'a text with Swedish words is read in Swedish');

/* ---------- Tickets ---------- */

-- Both settings have all ten languages since S1-E11-128. Swedish is taken out here, for this test only,
-- to show what a language without words gets.
update public.settings set value = value - 'sv'
where key in ('contact_topic_subjects', 'adult_work_closed_words');

select throws_ok(
  $$ insert into public.support_tickets (requester_email, language, subject, channel)
     values ('ana@example.com', 'xx', 'Hi', 'email') $$,
  '23514', null, 'a ticket refuses a language the site does not know');
select is(public.contact_topic_subject('account', 'sv'), 'Account problem',
  'a Swedish message gets its English subject until there is a Swedish one');
select is(public.contact_topic_subject('account', 'ro'), 'Problemă cu contul', 'a Romanian one stays Romanian');
select is(public.contact_topic_subject('something new', 'en'), 'Other', 'an unknown topic is Other');
update public.settings set value = value || '{"sv": {"account": "Kontoproblem", "other": "Annat"}}'
where key = 'contact_topic_subjects';
select is(public.contact_topic_subject('account', 'sv'), 'Kontoproblem',
  'the Swedish subject is used as soon as it exists');

/* ---------- A decision ---------- */

select is(public.adult_work_closed_words('sv', true), public.adult_work_closed_words('en', true),
  'the statement about a chapter with Adult content is in English until there is a Swedish one');
select isnt(public.adult_work_closed_words('ro', false), public.adult_work_closed_words('en', false),
  'and in Romanian for a Romanian writer');
select isnt(public.adult_work_closed_words('en', true), public.adult_work_closed_words('en', false),
  'a chapter and a story have their own words');

/* ---------- The age check's ticket and its answer ---------- */

update public.languages set status = 'open' where code = 'sv';
update public.profiles set locale = 'sv' where id = '00000000-0000-4000-8000-000000000006';
update public.support_canned_replies set other_languages = '{"sv": "Hej {{name}}, skicka ett bevis."}'
where id = '2cc63418-aefb-434d-aa47-d8ad153116a8';
select public.open_age_proof_ticket('00000000-0000-4000-8000-000000000006');
select is(
  (select tickets.language || ': ' || tickets.subject from public.support_tickets as tickets
   where tickets.requester_user_id = '00000000-0000-4000-8000-000000000006' and 'age-check' = any (tickets.tags)
   order by tickets.number desc limit 1),
  'sv: ' || (public.setting_value('age_check_proof_ticket_subject') ->> 'sv'),
  'the ticket and its subject are Swedish');
select matches(
  (select messages.body from public.support_ticket_messages as messages
   join public.support_tickets as tickets on tickets.id = messages.ticket_id
   where tickets.requester_user_id = '00000000-0000-4000-8000-000000000006' and messages.is_automatic
   order by messages.created_at desc limit 1),
  '^Hej .+, skicka ett bevis\.$', 'the automatic message uses the reply''s Swedish words and the name');
-- The next answer without its Swedish words, as after staff change the English ones.
update public.support_canned_replies set other_languages = '{}'
where id = '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e01';
select public.answer_age_check_ticket('00000000-0000-4000-8000-000000000006', 'passed_18', null, null);
select ok(
  exists (select 1 from public.support_ticket_messages as messages
          join public.support_tickets as tickets on tickets.id = messages.ticket_id
          join public.support_canned_replies as replies on replies.id = '6d1f6f0e-3c55-4b8e-9a3e-1b2f4c7d8e01'
          where tickets.requester_user_id = '00000000-0000-4000-8000-000000000006'
            and left(messages.body, 3) = left(replies.body_en, 3) and messages.body like '%18+%'),
  'staff''s answer is in English while that reply has no Swedish words');

/* ---------- Canned replies ---------- */

select throws_ok(
  $$ update public.support_canned_replies set other_languages = '{"en": "twice"}'
     where id = '2cc63418-aefb-434d-aa47-d8ad153116a8' $$,
  '23514', null, 'English and Romanian words stay in their own columns');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select public.admin_save_canned_reply(id, 'New title', body_ro, body_en) from public.support_canned_replies
where id = '2cc63418-aefb-434d-aa47-d8ad153116a8';
reset role;
select isnt((select other_languages from public.support_canned_replies
             where id = '2cc63418-aefb-434d-aa47-d8ad153116a8'), '{}'::jsonb, 'a new title keeps the translations');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select public.admin_save_canned_reply('2cc63418-aefb-434d-aa47-d8ad153116a8', 'New title', 'Text nou', 'New words');
reset role;
select is((select other_languages from public.support_canned_replies
           where id = '2cc63418-aefb-434d-aa47-d8ad153116a8'), '{}'::jsonb,
  'new English words drop the translations of the old ones');

/* ---------- Closing an account about its age ---------- */

update public.feature_flags set is_enabled = true where key = 'banned_account_rights';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
create temporary table closing on commit drop as
  select public.admin_age_closing('00000000-0000-4000-8000-000000000006') as answer;
reset role;
select is((select answer ->> 'language' from closing), 'sv', 'staff see that the member reads Swedish');
select is(
  (select answer -> 'reasons' -> 0 ->> 'message' from closing),
  (select public.setting_value('age_closing_messages') -> (answer -> 'reasons' -> 0 ->> 'reason') ->> 'en' from closing),
  'and the message is in English while there is no Swedish one');

/* ---------- Supabase Auth's emails ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.set_my_locale('en');
reset role;
select is((select raw_user_meta_data ->> 'locale' from auth.users where id = '00000000-0000-4000-8000-000000000001'),
  'en', 'the language chosen in Settings reaches the emails about logging in');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.set_my_locale('ro');
reset role;
select is((select raw_user_meta_data ->> 'locale' from auth.users where id = '00000000-0000-4000-8000-000000000001'),
  'ro', 'and again when the member changes it back');

/* ---------- An account whose language nobody knows ---------- */

update public.feature_flags set is_enabled = false where key = 'date_of_birth_rules';
insert into auth.users (instance_id, id, aud, role, email, raw_app_meta_data, raw_user_meta_data)
select '00000000-0000-0000-0000-000000000000', '00000000-0000-4000-8000-0000000e1803', 'authenticated',
  'authenticated', 'no-language@example.com', '{"provider": "email"}',
  jsonb_build_object('birth_year', '1990', 'invite_code', 'PERSONAS-TEST-INVITE')
    || jsonb_object_agg('accepted_' || newest.slug || '_version_id', newest.id)
from (select distinct on (documents.slug) documents.slug, versions.id
      from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug in ('terms', 'privacy') and versions.language = 'en' and versions.published_at <= now()
      order by documents.slug, versions.published_at desc) as newest;
select is((select locale from public.profiles where id = '00000000-0000-4000-8000-0000000e1803'), 'en',
  'an account whose language nobody knows starts in English');

select * from finish();
rollback;

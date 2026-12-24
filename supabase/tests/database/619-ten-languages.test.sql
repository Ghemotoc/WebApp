-- Database tests for the ten interface languages (story S1-E18-01).
-- What it proves:
-- - the database lists the same ten languages as src/schemas/interfaceLanguages.ts, and the five
--   new ones arrive closed;
-- - nobody saves a closed one as their language; once staff open German, a member can;
-- - emails and replies to an account in a new language keep that language (S1-E18-03; whoever writes
--   the words falls back to English while there are none, test 620);
-- - a parent's or guardian's email can be in any open language, never in a closed one;
-- - a parent who agrees on the German page has the English legal texts recorded while there are
--   no German ones, and the German ones once there are (GDPR art. 7(1)).
-- Test data: seed personas and made-up secrets; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(15);

-- This test is about closed languages. The site's own ones opened with S1-E18-22, so they are closed
-- again here, inside the test's transaction.
update public.languages set status = 'closed' where is_interface and code not in ('en', 'ro');
-- They also lose their tag names and the record that the report texts were checked, so the test can
-- show what a language needs before it opens.
delete from public.tag_names where language_code not in ('en', 'ro');
update public.languages set are_report_texts_checked = false where is_interface and code not in ('en', 'ro');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- A payload as our server signs it, with the test secret below.
create function pg_temp.signed(payload text) returns text language sql as $$
  select encode(extensions.hmac(payload, 'test-language-secret', 'sha256'), 'hex');
$$;
create function pg_temp.hashed(token text) returns text language sql as $$
  select encode(extensions.digest(token, 'sha256'), 'hex');
$$;
-- The writer asks a parent, with the email in this language.
create function pg_temp.ask_parent(language text) returns jsonb language sql as $$
  select public.begin_parental_consent('mum@example.com', language, pg_temp.hashed('link-' || language),
    pg_temp.signed('consent|00000000-0000-4000-8000-000000000004|mum@example.com|' || language || '|'
      || pg_temp.hashed('link-' || language)));
$$;
-- The member asks a guardian for a document, with the email in this language.
create function pg_temp.ask_guardian(language text) returns jsonb language sql as $$
  select public.begin_guardian_age_proof('aunt@example.com', language, pg_temp.hashed('proof-' || language),
    pg_temp.signed('guardian|00000000-0000-4000-8000-000000000006|aunt@example.com|' || language || '|'
      || pg_temp.hashed('proof-' || language)));
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- Both of our server's secrets are the test secret.
select vault.create_secret('test-language-secret', wanted.name)
from (values ('parental_consent_secret'), ('age_check_secret')) as wanted (name)
where not exists (select 1 from vault.secrets where secrets.name = wanted.name);
select vault.update_secret(id, 'test-language-secret') from vault.secrets
where name in ('parental_consent_secret', 'age_check_secret');

-- Minors may join. kid_14_waiting (…04) waits for a parent; the request from the seed is older
-- than the one-minute wait. failed_check (…06) needs proof of age.
update public.feature_flags set is_enabled = false where key = 'adults_only';
update public.parental_consents set created_at = now() - interval '2 minutes'
where user_id = '00000000-0000-4000-8000-000000000004';
select public.open_age_proof_ticket('00000000-0000-4000-8000-000000000006');

/* ---------- The list ---------- */

select is(public.interface_language_codes(), array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'],
  'the database lists the same ten languages, in the same order, as src/schemas/interfaceLanguages.ts');
select results_eq(
  $$ select code, status::text, is_interface from public.languages
     where code in ('de', 'fr', 'es', 'it', 'pt') order by code $$,
  $$ values ('de', 'closed', true), ('es', 'closed', true), ('fr', 'closed', true),
            ('it', 'closed', true), ('pt', 'closed', true) $$,
  'German, Spanish, French, Italian and Portuguese are interface languages that can be closed');
select is(
  (select array_agg(public.written_language_for(code) order by place)
   from unnest(array['de', 'fr', 'es', 'it', 'pt', 'ro']) with ordinality as asked (code, place)),
  array['de', 'fr', 'es', 'it', 'pt', 'ro'],
  'emails to the new languages keep the person''s own language');

-- S1-E18-04: it also opens only with help numbers where it is read and checked report texts.
update public.languages set reader_countries = '{RO}', are_report_texts_checked = true where code = 'de';

/* ---------- While German is closed ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000004');
select throws_ok($$ select public.set_my_locale('de') $$, '22023', null,
  'a member can''t save German as their language while it is closed');
select throws_ok($$ select pg_temp.ask_parent('de') $$, '23514', 'Unknown language.',
  'a parent''s email can''t be asked for in a closed language');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000006');
select throws_ok($$ select pg_temp.ask_guardian('de') $$, '23514', 'Unknown language.',
  'nor can a guardian''s');

/* ---------- Once staff open it ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_set_staff_languages('00000000-0000-4000-8000-000000000010', '{ro,en,de}');
-- S1-E18-16: a language opens only once every approved tag, genre and mood has a name in it.
select ok((public.admin_save_names('de', (select jsonb_agg(jsonb_build_object('kind', kind, 'key', key,
  'name', 'de ' || left(key, 36))) from public.admin_names_to_write('de'))) ->> 'saved')::int > 0,
  'an admin gives the tags, genres and moods German names');
select is(public.admin_set_language_status('de', 'open'), 'open'::public.language_status,
  'an admin opens German once a moderator reads it');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000004');
select is(public.set_my_locale('de'), 'de', 'then a member saves German as their language');
select is(pg_temp.ask_parent('de') ->> 'outcome', 'ok', 'and asks a parent in German');
select is(public.my_parental_consent() ->> 'language', 'de', 'the request keeps the language');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000006');
select is(pg_temp.ask_guardian('de') ->> 'outcome', 'ok', 'a guardian can be asked in German too');

/* ---------- What the parent agreed to ---------- */

reset role;
-- A language can open before its legal texts are written: here German without its own (S1-E18-08).
delete from public.legal_document_versions where language = 'de';
select is(public.latest_legal_version('terms', 'de'), public.latest_legal_version('terms', 'en'),
  'a German page without a German text shows, and records, the English Terms');
-- The parent says yes on the German page, through our server.
select public.answer_parental_consent('link-de', 'agree', 'de',
  pg_temp.signed('answer|' || pg_temp.hashed('link-de') || '|agree'));
select ok(
  (select terms_version_id = public.latest_legal_version('terms', 'en')
      and privacy_version_id = public.latest_legal_version('privacy', 'en')
   from public.parental_consents where token_hash = pg_temp.hashed('link-de')),
  'the yes is stored with the versions the parent read');
insert into public.legal_document_versions (document_id, version_label, language, title, body_markdown, published_at)
select document_id, version_label, 'de', 'Bedingungen', 'Text', published_at
from public.legal_document_versions where id = public.latest_legal_version('terms', 'en');
select is(
  (select language from public.legal_document_versions where id = public.latest_legal_version('terms', 'de')),
  'de', 'once there is a German text, that is the one recorded');

select * from finish();
rollback;

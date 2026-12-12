-- Database tests for the home page sketch kept at sign-up (bundle KEEPIT-1; Robert, 12 Dec 2026:
-- "when they press on Keep It, Join Free … they should have it as a draft in their account";
-- card 06:05 UTC: kept, finished as chapter 1).
-- What it proves:
-- - kept_sketches exists with row-level security on;
-- - a sign-up that sends a sketch keeps it with the new account, tidied (spaces, the chapter text
--   rules), and the sketch leaves the sign-up data, also after a later write of it (Supabase Auth
--   writes its copy back), so it never travels in the session token;
-- - a sketch that breaks a rule (HTML, an unknown layout) is dropped and the account is still made;
--   a sign-up without a sketch keeps nothing;
-- - only the member reads their own sketch (allowed and denied), a visitor reads nothing, and
--   nobody writes the table directly;
-- - my_kept_sketch() gives the card's title, first paragraph, words and layout;
-- - start_chapter_from_kept_sketch() says no_sketch when there is none, else makes the chapter
--   with the sketch as its draft (title, text, layout, poem switch, word count) and uses the
--   sketch up; discard_kept_sketch() deletes it once;
-- - deleting an account deletes the sketch, and the data download holds it.
-- Personas: …01 adult_writer (story statia-meteo-seed01), …07 teacher.
begin;

create extension if not exists pgtap with schema extensions;

select plan(27);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;

-- Sign-up data with the current legal versions, the working seed invite, an adult's date of birth
-- (30 years ago today) and a country; each test adds its own sketch.
create function pg_temp.sign_up_data(extra jsonb)
returns jsonb
language sql
as $$
  select jsonb_build_object(
    'invite_code', 'PERSONAS-TEST-INVITE',
    'birth_date', (((now() at time zone 'Europe/Bucharest')::date) - make_interval(years => 30))::date::text,
    'country', 'SE',
    'accepted_terms_version_id', (
      select versions.id from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug = 'terms' and versions.language = 'en'
        and versions.published_at <= now() order by versions.published_at desc limit 1),
    'accepted_privacy_version_id', (
      select versions.id from public.legal_document_versions as versions
      join public.legal_documents as documents on documents.id = versions.document_id
      where documents.slug = 'privacy' and versions.language = 'en'
        and versions.published_at <= now() order by versions.published_at desc limit 1)
  ) || extra;
$$;

create function pg_temp.sign_up(email text, sign_up_data jsonb)
returns uuid
language sql
as $$
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at, confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000', gen_random_uuid(), 'authenticated', 'authenticated',
    email, 'not-a-real-hash', '{"provider": "email", "providers": ["email"]}', sign_up_data,
    now(), now(), '', '', '', ''
  )
  returning id;
$$;

-- The new account's ID by its email, read as the test owner.
create function pg_temp.account_of(address text) returns uuid language sql as $$
  select users.id from auth.users where users.email = address;
$$;

/* ---------- 1. The table ---------- */

select has_table('public', 'kept_sketches', 'kept_sketches exists');
select is(
  (select relrowsecurity from pg_class where oid = 'public.kept_sketches'::regclass),
  true,
  'kept_sketches has row-level security on'
);

/* ---------- 2. The sign-up keeps it ---------- */

select lives_ok(
  $$ select pg_temp.sign_up('keepit.one@example.com', pg_temp.sign_up_data(jsonb_build_object(
       'sketch', jsonb_build_object(
         'title', '  The   first   night  ',
         'body', 'Rain on the glass.' || chr(10) || chr(10) || 'She waited.',
         'layout', 'poem')))) $$,
  'a sign-up that sends a sketch makes the account'
);
select is(
  (select title from public.kept_sketches where user_id = pg_temp.account_of('keepit.one@example.com')),
  'The first night',
  'the sketch is kept with the new account, its title tidied'
);
select is(
  (select body || ' | ' || layout from public.kept_sketches
   where user_id = pg_temp.account_of('keepit.one@example.com')),
  'Rain on the glass.' || chr(10) || chr(10) || 'She waited. | poem',
  'the text and the layout are kept as sent'
);
select is(
  (select raw_user_meta_data ? 'sketch' from auth.users where email = 'keepit.one@example.com'),
  false,
  'the sketch leaves the sign-up data, so it never travels in the session token'
);
-- Supabase Auth writes its own copy of the metadata back after the insert and on confirm.
update auth.users
set raw_user_meta_data = raw_user_meta_data || '{"sketch": {"title": "Back again"}}'::jsonb
where email = 'keepit.one@example.com';
select is(
  (select raw_user_meta_data ? 'sketch' from auth.users where email = 'keepit.one@example.com'),
  false,
  'a later write of the sign-up data that brings the sketch back loses it again'
);

select lives_ok(
  $$ select pg_temp.sign_up('keepit.html@example.com', pg_temp.sign_up_data(jsonb_build_object(
       'sketch', jsonb_build_object('title', 'Fine', 'body', '<script>alert(1)</script>',
                                    'layout', 'prose')))) $$,
  'a sketch with HTML in it never stops the sign-up'
);
select is(
  (select count(*)::integer from public.kept_sketches
   where user_id = pg_temp.account_of('keepit.html@example.com')),
  0,
  'a sketch with HTML in it is dropped'
);
select lives_ok(
  $$ select pg_temp.sign_up('keepit.opera@example.com', pg_temp.sign_up_data(jsonb_build_object(
       'sketch', jsonb_build_object('title', 'Act one', 'body', 'Words.', 'layout', 'opera')))) $$,
  'a sketch with an unknown layout never stops the sign-up'
);
select is(
  (select count(*)::integer from public.kept_sketches
   where user_id in (pg_temp.account_of('keepit.opera@example.com'))),
  0,
  'a sketch with an unknown layout is dropped'
);
select lives_ok(
  $$ select pg_temp.sign_up('keepit.none@example.com', pg_temp.sign_up_data('{}'::jsonb)) $$,
  'a sign-up without a sketch works as before'
);
select is(
  (select count(*)::integer from public.kept_sketches
   where user_id = pg_temp.account_of('keepit.none@example.com')),
  0,
  'a sign-up without a sketch keeps nothing'
);

/* ---------- 3. Who reads it ---------- */

select pg_temp.sign_in(pg_temp.account_of('keepit.one@example.com')::text);
select is(
  (select count(*)::integer from public.kept_sketches),
  1,
  'allowed: the member reads their own sketch'
);
select is(
  (select (public.my_kept_sketch()) ->> 'title') || ' · ' ||
  (select (public.my_kept_sketch()) ->> 'opening') || ' · ' ||
  (select (public.my_kept_sketch()) ->> 'words') || ' · ' ||
  (select (public.my_kept_sketch()) ->> 'layout'),
  'The first night · Rain on the glass. · 6 · poem',
  'my_kept_sketch() gives the card its title, first paragraph, words and layout'
);
select throws_ok(
  $$ insert into public.kept_sketches (user_id, title) values ((select auth.uid()), 'Mine') $$,
  '42501',
  null,
  'denied: nobody writes the table directly, the member included'
);

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(
  (select count(*)::integer from public.kept_sketches),
  0,
  'denied: another member reads none of it'
);

select pg_temp.sign_out();
set local role anon;
select throws_ok(
  $$ select count(*) from public.kept_sketches $$,
  '42501',
  null,
  'denied: a visitor reads nothing'
);
reset role;

/* ---------- 4. Chapter 1, and Delete ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(
  (public.start_chapter_from_kept_sketch('statia-meteo-seed01')) ->> 'outcome',
  'no_sketch',
  'without a sketch there is nothing to start from'
);

select pg_temp.sign_out();
insert into public.kept_sketches (user_id, title, body, layout)
values ('00000000-0000-4000-8000-000000000001', 'Kept title', 'One line.' || chr(10) || chr(10) || 'Two line.', 'poem');

-- The answer is kept in a table made by the test owner, so the checks below can read it.
create temporary table started (answer jsonb) on commit drop;
grant insert, select on started to authenticated;

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into started select public.start_chapter_from_kept_sketch('statia-meteo-seed01');
select is((select answer ->> 'outcome' from started), 'ok', 'the sketch starts a chapter');

select pg_temp.sign_out();
select is(
  (select draft_title || ' | ' || draft_body || ' | ' || layout || ' | ' || is_poem::text || ' | ' || word_count::text
   from public.chapters where code = (select answer ->> 'code' from started)),
  'Kept title | One line.' || chr(10) || chr(10) || 'Two line. | poem | true | 4',
  'the chapter''s draft is the sketch: title, text, layout, poem switch and word count'
);
select is(
  (select count(*)::integer from public.kept_sketches where user_id = '00000000-0000-4000-8000-000000000001'),
  0,
  'the sketch is used up once it is a chapter'
);

insert into public.kept_sketches (user_id, title, body, layout)
values ('00000000-0000-4000-8000-000000000001', 'Second', 'Words.', 'prose');
-- The select policy: the writer reads the own sketch, and nobody else reads it.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(
  (select count(*)::integer from public.kept_sketches),
  1,
  'allowed: kept_sketches_select_own (the writer reads the own sketch)'
);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000002');
select is(
  (select count(*)::integer from public.kept_sketches
   where user_id = '00000000-0000-4000-8000-000000000001'),
  0,
  'denied: kept_sketches_select_own (another member never reads it)'
);
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(
  public.discard_kept_sketch()::text || ' then ' || public.discard_kept_sketch()::text,
  'true then false',
  'Delete removes the sketch once'
);

/* ---------- 5. Deleting an account and downloading data ---------- */

select pg_temp.sign_out();
select is(
  (select action from public.account_deletion_rules() where table_name = 'kept_sketches'),
  'delete',
  'deleting an account deletes the sketch'
);
select is(
  (select count(*)::integer from public.data_export_tables() where table_name = 'kept_sketches'),
  1,
  'the data download holds the sketch'
);

select * from finish();
rollback;

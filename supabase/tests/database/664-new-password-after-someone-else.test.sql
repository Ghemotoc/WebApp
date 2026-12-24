-- Database tests for an account that someone else used: it needs a new password before it is used again
-- (S1-E10-34; Nora, SAFETY, 23 Dec 2026; follows S1-E10-29).
-- What it proves:
-- - "someone else used the account" ends the password, sessions, links and codes already sent, a waiting
--   change of email address, passkeys and logins without a confirmed address, in the same step;
-- - the account's own address and a login confirmed for that address stay;
-- - the member gets the message by email, because nobody can log in to read it, whether the account opens or
--   stays closed for something else, and the queue holds no words;
-- - "not a sexual image of a child" ends nothing;
-- - a member can't call any of it.
begin;

create extension if not exists pgtap with schema extensions;

select plan(20);

-- The helpers of test 635: a fresh password sign-in, and pressing and reversing the decision.
create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', json_build_object(
           'sub', '00000000-0000-4000-8000-0000000000' || persona, 'role', 'authenticated',
           'amr', json_build_array(json_build_object('method', 'password',
                                                     'timestamp', extract(epoch from now())::bigint)))::text, true);
$$;
create temporary table named (label text primary key, id uuid);
grant all on named to authenticated;
create function pg_temp.id_of(wanted text) returns uuid language sql as $$ select id from named where label = wanted $$;
create function pg_temp.payload(picture uuid) returns text language sql as $$
  select jsonb_build_object('purpose', 'abuse_image', 'pictureId', picture, 'fileSha256', repeat('c', 64),
    'issuedAt', extract(epoch from now())::bigint)::text;
$$;
create function pg_temp.press(wanted text) returns jsonb language sql as $$
  select public.admin_reject_abuse_image(pg_temp.id_of('c' || wanted), 'WORDS FOR THE POLICE', 'We removed it.',
    'We closed your account.', 'Clear case.', pg_temp.payload(pg_temp.id_of('p' || wanted)),
    encode(extensions.hmac(pg_temp.payload(pg_temp.id_of('p' || wanted)), 'test-signup-secret', 'sha256'), 'hex'));
$$;
create function pg_temp.reverse(wanted text, outcome text) returns text language sql as $$
  select public.admin_reverse_abuse_image_decision(pg_temp.id_of('c' || wanted), outcome, 'TYPED REASON');
$$;
-- How a member can still get in, read past row-level security: "password 1 session 0 ...".
create function pg_temp.ways_in(persona text) returns text language sql security definer as $$
  select 'password ' || (encrypted_password <> '')::integer
    || ', sessions ' || (select count(*) from auth.sessions where sessions.user_id = users.id)
    || ', links ' || (select count(*) from auth.one_time_tokens as tokens where tokens.user_id = users.id)
    || ', passkeys ' || (select count(*) from auth.webauthn_credentials as passkeys where passkeys.user_id = users.id)
    || ', half done ' || (select count(*) from auth.flow_state where flow_state.user_id = users.id)
    || ', new address ' || (coalesce(email_change, '') <> '')::integer
  from auth.users where id = ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
create function pg_temp.providers(persona text) returns text language sql security definer as $$
  select string_agg(provider, ' ' order by provider) from auth.identities
  where user_id = ('00000000-0000-4000-8000-0000000000' || persona)::uuid and provider <> 'email';
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

select vault.create_secret('test-signup-secret', 'signup_context_secret')
  where not exists (select 1 from vault.secrets where name = 'signup_context_secret');
select vault.update_secret(id, 'test-signup-secret') from vault.secrets where name = 'signup_context_secret';
update public.feature_flags set is_enabled = true where key in ('picture_uploads', 'abuse_image_addresses');
update public.feature_flags set is_enabled = false where key = 'picture_check';
update public.profiles set locale = 'en' where id::text like '00000000-0000-4000-8000-0000000000%';
delete from public.email_outbox;

-- A picture each: 1 adult_writer (not such an image), 2 blocker and 3 blocked (someone else uploaded it).
insert into public.picture_checks (user_id, bucket, path, kind, uploader_ip_scrambled, uploader_ip_period)
  select ('00000000-0000-4000-8000-0000000000' || persona)::uuid, 'avatars', 'r664/' || n || '.png', 'avatar',
    repeat('e', 64), '2026-12'
  from (values (1, '01'), (2, '15'), (3, '16')) as pictures (n, persona);
insert into named select 'p' || substr(path, 6, 1), id from public.picture_checks where path like 'r664/%';
select pg_temp.sign_in('03');
select public.report_item('picture', id::text, 'child_sexual_content') from named where label like 'p%';
reset role;
insert into named select 'c' || substr(label, 2, 1), cases.id from named
  join public.cases on cases.item_type = 'picture' and cases.item_id = named.id where label like 'p%';
select pg_temp.sign_in('10');
select pg_temp.press(n) from (values ('1'), ('2'), ('3')) as cases (n);
reset role;
insert into public.safeguarding_referrals (user_id, case_id, authority_name, is_police_report)
  select '00000000-0000-4000-8000-000000000010', id, 'Police', true from named where label in ('c2', 'c3');
-- The account of 3 is also closed for something else.
insert into public.sanctions (user_id, kind, note, applied_by_user_id)
  values ('00000000-0000-4000-8000-000000000016', 'ban', 'Spam.', '00000000-0000-4000-8000-000000000008');

-- What the other person knows or holds in each account, as Supabase Auth keeps it.
create temporary table people as select id, email from auth.users
  where id in ('00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-000000000015',
               '00000000-0000-4000-8000-000000000016');
insert into auth.sessions (id, user_id, created_at, updated_at) select gen_random_uuid(), id, now(), now() from people;
insert into auth.one_time_tokens (id, user_id, token_type, token_hash, relates_to)
  select gen_random_uuid(), id, 'recovery_token', 'hash-' || id, email from people;
insert into auth.webauthn_credentials (user_id, credential_id, public_key)
  select id, decode(md5(id::text), 'hex'), decode('00', 'hex') from people;
insert into auth.flow_state (id, user_id, provider_type, authentication_method)
  select gen_random_uuid(), id, 'email', 'magiclink' from people;
update auth.users set email_change = 'someone-else@example.com', email_change_token_new = 'change-' || id
  where id in (select id from people);
-- Adding a login asks for a request first (S1-E2-09).
insert into public.identity_link_requests (user_id, provider)
  select id, provider from people cross join (values ('google'), ('azure'), ('apple')) as providers (provider);
insert into auth.identities (provider_id, user_id, provider, identity_data)
  select 'own-' || id, id, 'google', jsonb_build_object('sub', 'own', 'email', upper(email), 'email_verified', true) from people
  union all
  -- The same address, but the owner of its domain never confirmed it.
  select 'unsure-' || id, id, 'azure', jsonb_build_object('sub', 'unsure', 'email', email, 'email_verified', true) from people
  union all
  select 'other-' || id, id, 'apple', jsonb_build_object('sub', 'other', 'email', 'someone-else@example.com') from people;
insert into public.identity_link_requests (user_id, provider) select id, 'azure' from people;

/* ---------- 1. Not such an image: nothing ends ---------- */

select pg_temp.sign_in('08');
select is(pg_temp.reverse('1', 'not_abuse_image'), 'done', 'a decision about a picture that was fine is reversed');
select is(pg_temp.ways_in('01'), 'password 1, sessions 1, links 1, passkeys 1, half done 1, new address 1',
  'nobody else used the account, so the password and everything else stay');
select is(pg_temp.providers('01'), 'apple azure google', 'the other logins included');
reset role;
select is((select count(*)::integer from public.email_outbox where delivery = 'decision_reversed'), 0,
  'and the member reads the message in the app');

/* ---------- 2. Someone else used the account ---------- */

select pg_temp.sign_in('08');
select is(pg_temp.reverse('2', 'other_uploader'), 'done', 'someone else uploaded the picture');
select is(pg_temp.ways_in('15'), 'password 0, sessions 0, links 0, passkeys 0, half done 0, new address 0',
  'the password and everything else that the other person may know or hold has ended');
select is(pg_temp.providers('15'), 'google', 'only a login confirmed for the account''s own address stays');
reset role;
select is((select count(*)::integer from public.identity_link_requests
    where user_id = '00000000-0000-4000-8000-000000000015'), 0, 'and so does a login that was being added');
select is((select email::text from auth.users where id = '00000000-0000-4000-8000-000000000015'),
  (select email::text from people where id = '00000000-0000-4000-8000-000000000015'), 'the email address stays');
select is((select banned_until from auth.users where id = '00000000-0000-4000-8000-000000000015'), null,
  'and the account is open, so the email link works');
select is((select after_values ->> 'password_ended' from public.audit_log where action = 'safeguarding.decision_reversed'
    and target_id = pg_temp.id_of('c2')::text), 'true', 'the staff log says that the password ended');

/* ---------- 3. The account that stays closed ---------- */

select pg_temp.sign_in('08');
select pg_temp.reverse('3', 'other_uploader');
select is(pg_temp.ways_in('16'), 'password 0, sessions 0, links 0, passkeys 0, half done 0, new address 0',
  'the same goes for an account that stays closed for something else');
reset role;

/* ---------- 4. The email ---------- */

select is((select count(*)::integer from public.email_outbox where delivery = 'decision_reversed'), 2,
  'both members get the message by email');
-- What the worker hands over, read as the worker does.
create temporary table sent as
  select entry ->> 'to' as address, entry ->> 'delivery' as delivery, entry -> 'unsubscribe_key' as unsubscribe_key,
    entry #> '{items,0,decision_reversed}' as message
  from jsonb_array_elements(public.email_worker_claim(
      (select decrypted_secret from vault.decrypted_secrets where name = 'email_worker_key'), 100)) as entry
  where entry #>> '{items,0,kind}' = 'decision_reversed';
select is((select count(*)::integer from sent join people on people.email = sent.address
    where sent.delivery = 'required' and sent.unsubscribe_key = 'null'::jsonb), 2, 'which is always sent');
select is((select bool_and(message ->> 'message' like '%old password no longer works%Forgot the password?%') from sent), true,
  'and says that the old password no longer works and how to choose a new one');
select is((select bool_or(message ->> 'message' ~* 'police') from sent), false, 'but never mentions the police');
select is((select string_agg(message ->> 'is_open', ' ' order by address) from sent),
  (select string_agg((id = '00000000-0000-4000-8000-000000000015')::text, ' ' order by email) from people
    where id <> '00000000-0000-4000-8000-000000000001'), 'and knows which account is open');

/* ---------- 5. Only the reversal does it ---------- */

select pg_temp.sign_in('01');
select throws_ok($$select public.close_known_ways_in('00000000-0000-4000-8000-000000000002')$$, '42501', null,
  'denied: a member can''t end another member''s ways in');
select throws_ok($$select public.queue_reversal_email('00000000-0000-4000-8000-000000000002', gen_random_uuid())$$,
  '42501', null, 'denied: nor queue the email');
select throws_ok($$select public.reversal_email_items(null)$$, '42501', null, 'denied: nor read what it says');

select * from finish();
rollback;

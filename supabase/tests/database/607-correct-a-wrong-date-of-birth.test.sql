-- Database tests for staff correcting a wrong date of birth, the year included (S1-E2-28; Laura, LEGAL,
-- 23 Dec 2026; Terms section 2; GDPR art. 16). What it proves:
-- - allowed: owner, admin and moderator; denied: the member, support and visitors, and any statement
--   that changes the year outside the staff function;
-- - a later date needs no document, and the rules of that age apply at once: a parent's yes (with 14
--   days from the correction, so tonight's clean-up deletes nothing), and Adult work that closes;
-- - an earlier date needs a document staff accepted since the last correction, one that
--   showed 18 or over, or the date saved in the same step as the decision; a member who is 18 or over on the date we hold needs none, and can't be asked for one;
-- - staff ask for the document in any country, the account stays as it is meanwhile, and the date is
--   saved in the same step as the decision; the member gets a reply made for this;
-- - the audit log keeps the old and the new date, the change record keeps none, the member is told;
-- - a won appeal opens the stories the wrong date had closed, only after the date is corrected.
-- Test data: made-up accounts; rolled back at the end.
begin;

create extension if not exists pgtap with schema extensions;

select plan(54);

update public.feature_flags set is_enabled = (key in ('date_of_birth_rules', 'parental_consent'))
where key in ('adults_only', 'date_of_birth_rules', 'parental_consent');

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_in_as_moderator() returns void language sql as $$
  select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
$$;
create function pg_temp.member(member_number integer) returns uuid language sql as $$
  select ('00000000-0000-4000-8000-0000006070' || lpad(member_number::text, 2, '0'))::uuid;
$$;
-- The day someone was born who is this many years and one month old, in Romanian time.
create function pg_temp.aged(years integer) returns date language sql as $$
  select (public.romania_today() - make_interval(years => years, months => 1))::date;
$$;
-- An active account from 100 days ago with this date of birth. Outside the UK no check is needed.
create function pg_temp.join_with(member_number integer, born date, country text default 'SE', year_only integer default null)
returns void language plpgsql as $$
begin
  insert into auth.users (instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
    raw_app_meta_data, raw_user_meta_data, created_at, updated_at, confirmation_token, recovery_token,
    email_change_token_new, email_change)
  values ('00000000-0000-0000-0000-000000000000', pg_temp.member(member_number), 'authenticated',
    'authenticated', 'm607-' || member_number || '@example.com', 'x', now() - interval '100 days',
    '{"provider": "email", "seed_persona": true}', '{}', now() - interval '100 days', now(), '', '', '', '');
  insert into public.profiles (id, birth_date, birth_year, handle, age_check_result, country_code, country_chosen_at, locale)
  values (pg_temp.member(member_number), born, coalesce(year_only, extract(year from born)::integer), 'm607_' || member_number, 'pending', country,
    now() - interval '100 days', 'en');
  insert into public.consents (user_id, legal_document_version_id, method)
  select pg_temp.member(member_number), versions.id, 'sign_up' from public.legal_document_versions as versions
  where versions.published_at <= now()
  on conflict do nothing;
  -- The seed flag only skips the sign-up trigger; a real account never has it.
  update auth.users set raw_app_meta_data = '{"provider": "email"}' where id = pg_temp.member(member_number);
end;
$$;
create function pg_temp.set_date(member_number integer, new_date date) returns date language sql as $$
  select public.admin_set_birth_date(pg_temp.member(member_number), new_date, 'The member wrote to support.');
$$;
create function pg_temp.born(member_number integer) returns text language sql security definer as $$
  select concat_ws('|', birth_date, birth_year, birth_month) from public.profiles where id = pg_temp.member(member_number);
$$;
create function pg_temp.day_parts(born date) returns text language sql as $$
  select concat_ws('|', born, extract(year from born), extract(month from born));
$$;
create function pg_temp.state(member_number integer) returns text language sql security definer as $$
  select public.account_state(pg_temp.member(member_number))::text;
$$;
create function pg_temp.open_check(member_number integer) returns uuid language sql security definer as $$
  select id from public.manual_age_checks where user_id = pg_temp.member(member_number) and status = 'open';
$$;
-- The member sent a document, and the decision screen already deleted the file.
create function pg_temp.proof_arrives(member_number integer) returns void language sql security definer as $$
  update public.manual_age_checks set proof_sent_at = now(), proof_route = 'own'
  where user_id = pg_temp.member(member_number) and status = 'open';
$$;
create function pg_temp.decide(member_number integer, decision text, new_date date) returns jsonb language sql as $$
  select public.admin_decide_manual_age_check(pg_temp.open_check(member_number), decision, 'We read the document.', new_date);
$$;
-- The last message of the member's age-check ticket.
create function pg_temp.last_reply(member_number integer) returns text language sql security definer as $$
  select messages.body from public.support_ticket_messages as messages
  join public.support_tickets on support_tickets.id = messages.ticket_id
  where support_tickets.requester_user_id = pg_temp.member(member_number) and messages.kind = 'staff_reply'
  order by messages.created_at desc, messages.body like '%The document was deleted%' desc limit 1;
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

select pg_temp.join_with(1, pg_temp.aged(30));
select pg_temp.join_with(2, pg_temp.aged(30));
select pg_temp.join_with(3, pg_temp.aged(15));
select pg_temp.join_with(4, pg_temp.aged(16));
select pg_temp.join_with(5, pg_temp.aged(16));
select pg_temp.join_with(6, pg_temp.aged(17));
select pg_temp.join_with(7, pg_temp.aged(14));
-- 8: only a year, whose first day means 18 and whose last day means 17.
select pg_temp.join_with(8, null, 'SE', extract(year from public.romania_today() + 1)::integer - 18);

/* ---------- 1. Who may ---------- */

select throws_ok(format($$ update public.profiles set birth_date = %L where id = %L $$, pg_temp.aged(40), pg_temp.member(1)),
  '23514', null, 'denied: a statement outside the staff function can''t move the year');
select pg_temp.sign_in(pg_temp.member(1)::text);
select throws_ok($$ select pg_temp.set_date(1, pg_temp.aged(20)) $$, '42501', null, 'denied: the member');
select throws_ok($$ select public.admin_ask_birth_date_proof(pg_temp.member(1), 'x') $$, '42501', null,
  'denied: a member can''t open the request either');
select throws_ok($$ select public.write_corrected_birth_date(pg_temp.member(1), pg_temp.aged(20), 'x') $$, '42501', null,
  'denied: nobody calls the inner step');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000011');
select throws_ok($$ select pg_temp.set_date(1, pg_temp.aged(20)) $$, '42501', null, 'denied: support');
select throws_ok($$ select public.admin_ask_birth_date_proof(pg_temp.member(1), 'x') $$, '42501', null,
  'denied: support can''t ask for a document');
select throws_ok($$ select public.admin_check_birth_date_of_proof(gen_random_uuid(), 'passed_18', 'x', pg_temp.aged(20)) $$, '42501', null,
  'denied: support can''t check a decision');
set local role anon;
select throws_ok($$ select public.admin_ask_birth_date_proof(pg_temp.member(1), 'x') $$, '42501', null, 'denied: a visitor');

/* ---------- 2. Younger: no document, and the rules apply at once ---------- */

select pg_temp.sign_in_as_moderator();
select is(pg_temp.set_date(1, pg_temp.aged(25)), pg_temp.aged(25), 'allowed: a moderator saves a later date without a document');
reset role;
select is(pg_temp.born(1), pg_temp.day_parts(pg_temp.aged(25)), 'and the year and month follow');
select is(pg_temp.state(1), 'active', 'an adult stays an adult');
select ok(exists (select 1 from public.audit_log where action = 'account.birth_date_changed_by_staff'
    and target_user_id = pg_temp.member(1) and before_values ->> 'birth_date' = pg_temp.aged(30)::text
    and after_values ->> 'birth_date' = pg_temp.aged(25)::text), 'the audit log keeps the old and the new date');
select is((select concat_ws('|', detail, coalesce(before_value, '-'), coalesce(after_value, '-'))
  from public.profile_staff_changes where user_id = pg_temp.member(1)), 'birth_date|-|-', 'the change record keeps none');
select is((select count(*)::integer from public.notifications where user_id = pg_temp.member(1)
  and kind = 'profile_changed_by_staff' and is_required), 1, 'and the member is told');

-- A story for adults by someone who turns out to be 12 to 15 in a country that asks for a parent's yes.
insert into public.stories (id, user_id, slug, title, language_code, category_id, rating, content_note, visibility,
  first_published_at, last_chapter_published_at)
select ('00000000-0000-4000-9607-00000000000' || kept.place)::uuid, pg_temp.member(2), 'adult-607-' || kept.place, 'Adult', 'en',
  (select id from public.categories where slug = 'fiction'), '18_plus', 'Violence.', kept.visibility::public.story_visibility,
  now(), now()
from (values ('1', 'public'), ('2', 'unlisted')) as kept (place, visibility);
update public.profiles set country_code = 'RO' where id = pg_temp.member(2);
select pg_temp.sign_in_as_moderator();
select is(pg_temp.set_date(2, pg_temp.aged(14)), pg_temp.aged(14), 'an adult who turns out to be 14');
reset role;
select is(pg_temp.state(2), 'awaiting_parental_consent', 'needs a parent''s yes at once');
select is(public.parental_consent_deadline(pg_temp.member(2)), now() + interval '14 days', 'with 14 days from the correction');
select is((select string_agg(distinct visibility::text, ',') from public.stories where user_id = pg_temp.member(2)), 'private',
  'and the Adult stories are closed');
select public.erase_unchecked_accounts();
select is((select deleted_at from public.profiles where id = pg_temp.member(2)), null, 'tonight''s clean-up deletes nothing');

/* ---------- 3. Older: a document first ---------- */

select pg_temp.sign_in_as_moderator();
select throws_ok($$ select pg_temp.set_date(3, pg_temp.aged(20)) $$, '23514',
  'A date of birth that makes the member older needs proof of age first.', 'an earlier date without a document is refused');
select throws_ok($$ select pg_temp.set_date(3, pg_temp.aged(15) - 1) $$, '23514', null, 'one day earlier too, for someone under 18');
select is(pg_temp.set_date(1, pg_temp.aged(30)), pg_temp.aged(30), 'from 25 to 30 needs no document: no rule changes above 18');
select throws_ok($$ select public.admin_ask_birth_date_proof(pg_temp.member(1), 'Says 40.') $$, '23514',
  'The account already says 18 or over, so no document is needed.', 'and an adult can''t be asked for one');
select throws_ok($$ select pg_temp.set_date(4, pg_temp.aged(20)) $$, '23514', null, 'from under 18 to 20 still does');
select ok(public.admin_ask_birth_date_proof(pg_temp.member(3), 'Says 20, account says 15.'), 'staff ask for a document');
select throws_ok($$ select public.admin_ask_birth_date_proof(pg_temp.member(3), 'Again') $$, '23514', null, 'once at a time');
select is((select is_for_birth_date from public.admin_manual_age_checks() where handle = 'm607_3'), true,
  'the staff list says what the document is for');
reset role;
select is(pg_temp.state(3), 'active', 'the account stays as it was');
select ok(pg_temp.last_reply(3) like '%To correct the date of birth%', 'the ticket says what to send');
select is((select public.latest_age_proof(profiles) ->> 'can_send' from public.profiles where id = pg_temp.member(3)), 'true',
  'and the member may send it, in Sweden too');

/* ---------- 4. The decision and the date in one step ---------- */

select pg_temp.sign_in_as_moderator();
select throws_ok($$ select pg_temp.decide(3, 'passed_18', pg_temp.aged(20)) $$, '23514', null, 'not before a document arrives');
select pg_temp.proof_arrives(3);
select throws_ok($$ select pg_temp.decide(3, 'passed_18', null) $$, '23514', 'Type the date of birth the document shows.',
  'accepting needs the date');
select throws_ok($$ select pg_temp.decide(3, 'passed_13', pg_temp.aged(20)) $$, '23514', 'The date doesn''t fit the decision.',
  'which must fit the decision');
select throws_ok($$ select pg_temp.decide(3, 'refused', pg_temp.aged(20)) $$, '23514', null, 'a refusal carries no date');
select throws_ok($$ select public.admin_check_birth_date_of_proof(pg_temp.open_check(3), 'passed_13', 'x', pg_temp.aged(20)) $$, '23514', null,
  'the check before the document is deleted refuses the same');
select ok(public.admin_check_birth_date_of_proof(pg_temp.open_check(3), 'passed_18', 'x', pg_temp.aged(20)) and pg_temp.open_check(3) is not null,
  'and saves nothing when the date fits');
select is(pg_temp.decide(3, 'passed_18', pg_temp.aged(20)) ->> 'outcome', 'ok', 'staff accept the document and correct the date');
reset role;
select is(pg_temp.born(3), pg_temp.day_parts(pg_temp.aged(20)), 'the date is saved');
select is(public.age_band_of(pg_temp.member(3))::text, '18_plus', 'and the member is an adult');
select ok(pg_temp.last_reply(3) like '%We corrected the date of birth%', 'the reply says so');
select is((select status::text from public.support_tickets where requester_user_id = pg_temp.member(3)), 'solved', 'and the ticket ends');
select pg_temp.sign_in_as_moderator();
select is(pg_temp.set_date(3, pg_temp.aged(16)), pg_temp.aged(16), 'put back to 16');
select throws_ok($$ select pg_temp.set_date(3, pg_temp.aged(22)) $$, '23514', null,
  'one document is good for one correction');

-- 4: refused, so the date stays and the account too.
select public.admin_ask_birth_date_proof(pg_temp.member(4), 'Says 20.');
select pg_temp.proof_arrives(4);
select pg_temp.decide(4, 'refused', null);
reset role;
select is(pg_temp.born(4) || '|' || pg_temp.state(4), pg_temp.day_parts(pg_temp.aged(16)) || '|active', 'a refused document changes nothing');
select ok(pg_temp.last_reply(4) like '%couldn''t correct the date of birth%', 'and the reply says that');

-- 5 and 7: an accepted document that showed under 18 covers no date typed later by hand (Nora, 23 Dec 2026).
insert into public.manual_age_checks (user_id, status, decision_reason, decided_at, proof_sent_at)
values (pg_temp.member(5), 'passed_13', 'Shows 17.', now(), now()),
  (pg_temp.member(7), 'passed_13', 'Shows 14.', now(), now());
select pg_temp.sign_in_as_moderator();
select throws_ok($$ select pg_temp.set_date(5, pg_temp.aged(18)) $$, '23514', null, 'a document that showed under 18 proves no adult');
select throws_ok($$ select pg_temp.set_date(5, pg_temp.aged(17)) $$, '23514', null, 'nor 17: staff ask again and save the date with the decision');
select throws_ok($$ select pg_temp.set_date(7, pg_temp.aged(17)) $$, '23514', null, 'so 14 to 17 can''t skip a parent''s yes');
select throws_ok($$ select pg_temp.set_date(8, pg_temp.aged(36)) $$, '23514', null, 'an account with only a year counts as under 18 until the last day of that year has passed');

/* ---------- 5. A won appeal ---------- */

reset role;
create temporary table appealed on commit drop as
  select statements_of_reasons as statement from public.statements_of_reasons
  where user_id = pg_temp.member(2) and automated_decision and item_type = 'story' order by story_id;
select throws_ok($$ select public.undo_decision_for_appeal(statement, 'A-607') from appealed limit 1 $$, '23514', null,
  'an appeal can''t open the story while the account says under 18');
insert into public.manual_age_checks (user_id, status, decision_reason, decided_at, proof_sent_at)
values (pg_temp.member(2), 'passed_18', 'Shows 30.', clock_timestamp(), now());
select pg_temp.sign_in_as_moderator();
select is(pg_temp.set_date(2, pg_temp.aged(30)), pg_temp.aged(30), 'the date is put right');
reset role;
select public.undo_decision_for_appeal(statement, 'A-607') from appealed;
select is((select jsonb_object_agg(slug, visibility) from public.stories where user_id = pg_temp.member(2)),
  '{"adult-607-1": "public", "adult-607-2": "unlisted"}'::jsonb, 'and a won appeal gives each story the visibility it had');
select is(pg_temp.state(2), 'active', 'the account writes again');
select is((select deleted_at from public.profiles where id = pg_temp.member(6)), null, 'nobody else changed');

select * from finish();
rollback;

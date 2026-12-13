-- Database tests for LINKCARDS-V88 (Robert, 12 Dec 2026, 16:31 to 16:37 UTC; canvas Version 88):
-- the cards drawn again with the bigger words, the most shared cards first, a card that fails to
-- draw no longer stays claimed, and the invite link's preview in the inviter's language.
-- What it proves:
-- - a card's fingerprint carries the drawing's version ('v88'), so a new drawing makes every card
--   due again; visitors and members can't call the internal functions;
-- - link_card_worker_claim() takes the site, join and invitation cards before older others;
-- - link_card_worker_save() lets go of a card the worker reports as failed (counting one failure)
--   or handed back (counting none), and of a card whose details changed while it was drawn;
-- - three failures in a row, or three claims that ran out, stop a card being due, with draw_failures
--   back at 0; a saved drawing sets it back to 0 too;
-- - invite_link_language() gives the inviter's language, ro or en, null for an unknown code, and
--   visitors may call it.
-- No table or policy is added, so there is no new allowed and denied pair (CLAUDE.md rule 1); the
-- link_cards policy keeps its tests in 498.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '{"role": "anon"}', true);
$$;
grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

-- The answers of the worker's calls, kept so the checks can read them as the test's own role.
create temporary table answers (step text primary key, value jsonb);
grant all on answers to service_role;

-- The English invitation card, and a story card to stand behind it in the queue. Security
-- definer: the service role may only call the worker's functions, not read the table.
create function pg_temp.invite_card() returns uuid language sql security definer as $$
  select id from public.link_cards
  where subject_kind = 'invite' and subject_id = public.link_card_fixed_subject('en');
$$;
create function pg_temp.story_card() returns uuid language sql security definer as $$
  select id from public.link_cards
  where subject_kind = 'story' and subject_id = '00000000-0000-4000-9000-000000000001';
$$;
create function pg_temp.invite_row() returns public.link_cards language sql security definer as $$
  select * from public.link_cards where id = pg_temp.invite_card();
$$;
create function pg_temp.answer(step_name text) returns jsonb language sql as $$
  select value from answers where step = step_name;
$$;
-- One claim of a single card, kept under a step name.
create function pg_temp.claim_one(step_name text) returns void language sql as $$
  insert into answers values (step_name, public.link_card_worker_claim(1));
$$;
-- Saves one item for the invitation card with the version its last claim gave.
create function pg_temp.save_invite(step_name text, extra jsonb) returns jsonb language sql as $$
  select public.link_card_worker_save(jsonb_build_array(jsonb_build_object(
    'card_id', pg_temp.invite_card(),
    'version', pg_temp.answer(step_name) #>> '{due,0,version}') || extra));
$$;
grant execute on all functions in schema pg_temp to anon, authenticated, service_role;

/* ---------- 1. The fingerprint and who may call what ---------- */

-- LINKCARDS-FIT moved the drawing to 'v96' (524); the fingerprint follows whatever version is live.
select ok(public.link_card_drawing_version() ~ '^v[0-9]+$', 'the drawing has a version');
select is(public.link_card_fingerprint('{"kind": "join"}'::jsonb),
  md5(public.link_card_drawing_version() || ':{"kind": "join"}'),
  'a card''s fingerprint is the drawing''s version and its details');
select col_not_null('public', 'link_cards', 'draw_failures', 'every card counts its failed drawings');

select pg_temp.sign_out();
select throws_ok($$ select public.link_card_fingerprint('{}'::jsonb) $$, '42501', null,
  'a visitor can''t call the fingerprint');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.link_card_worker_release(gen_random_uuid(), true) $$, '42501', null,
  'nor can a member let go of a card');
reset role;

/* ---------- 2. The most shared cards first ---------- */

-- Only the invitation card and the story card are due; the story card changed a day earlier, so
-- by age alone it would come first.
insert into public.link_cards (subject_kind, subject_id)
select 'story', '00000000-0000-4000-9000-000000000001'
where not exists (select 1 from public.link_cards
                  where subject_kind = 'story' and subject_id = '00000000-0000-4000-9000-000000000001');
update public.link_cards set stale = false, claimed_at = null, draw_failures = 0;
update public.link_cards set stale = true where id in (pg_temp.invite_card(), pg_temp.story_card());
set local session_replication_role = replica;
update public.link_cards set updated_at = now() - interval '1 day' where id = pg_temp.story_card();
set local session_replication_role = origin;

set local role service_role;
select pg_temp.claim_one('claim1');
reset role;

select is(pg_temp.answer('claim1') #>> '{due,0,card_id}', pg_temp.invite_card()::text,
  'a claim of one card takes the invitation card before an older story card');
select is(pg_temp.answer('claim1') #>> '{due,0,version}',
  public.link_card_fingerprint(public.link_card_details('invite', public.link_card_fixed_subject('en'))),
  'and hands the worker the fingerprint with the drawing''s version');
select ok((select claimed_at is null from public.link_cards where id = pg_temp.story_card()),
  'the story card waits for the next claim');

/* ---------- 3. A failed or handed-back card is let go ---------- */

set local role service_role;
select pg_temp.save_invite('claim1', '{"failed": true}'::jsonb);
reset role;
select ok((pg_temp.invite_row()).claimed_at is null and (pg_temp.invite_row()).stale,
  'a failed drawing lets the card go and keeps it due');
select is((pg_temp.invite_row()).draw_failures, 1, 'and counts one failure');

set local role service_role;
select pg_temp.claim_one('claim2');
select pg_temp.save_invite('claim2', '{"released": true}'::jsonb);
reset role;
select ok((pg_temp.invite_row()).claimed_at is null and (pg_temp.invite_row()).stale,
  'a card the call had no time for is let go and stays due');
select is((pg_temp.invite_row()).draw_failures, 1, 'without counting a failure');

set local role service_role;
select pg_temp.save_invite('claim2', '{"failed": true}'::jsonb);
reset role;
select is((pg_temp.invite_row()).draw_failures, 1,
  'a report for a card that is no longer claimed changes nothing');

/* ---------- 4. Three failures in a row ---------- */

update public.link_cards set draw_failures = 2 where id = pg_temp.invite_card();
set local role service_role;
select pg_temp.claim_one('claim3');
select pg_temp.save_invite('claim3', '{"failed": true}'::jsonb);
reset role;
select ok(not (pg_temp.invite_row()).stale and (pg_temp.invite_row()).claimed_at is null,
  'the third failure in a row stops the card being due');
select is((pg_temp.invite_row()).draw_failures, 0, 'and its count starts again');

/* ---------- 5. A claim that ran out ---------- */

-- The call that claimed it died before it could report (the processor limit): ten minutes later
-- the next claim takes it again and counts the failure.
update public.link_cards set stale = true, claimed_at = now() - interval '10 minutes', draw_failures = 0
where id = pg_temp.invite_card();
set local role service_role;
select pg_temp.claim_one('claim4');
reset role;
select is(pg_temp.answer('claim4') #>> '{due,0,card_id}', pg_temp.invite_card()::text,
  'a claim that ran out is claimed again');
select is((pg_temp.invite_row()).draw_failures, 1, 'and counts as one failure');

update public.link_cards set claimed_at = now() - interval '10 minutes', draw_failures = 2
where id = pg_temp.invite_card();
set local role service_role;
select pg_temp.claim_one('claim5');
reset role;
select ok(coalesce(pg_temp.answer('claim5') #>> '{due,0,card_id}', '') <> pg_temp.invite_card()::text,
  'after three claims that ran out the card is not handed out again');
select ok(not (pg_temp.invite_row()).stale and (pg_temp.invite_row()).draw_failures = 0,
  'and stops being due, its count back at 0');

/* ---------- 6. Changed details, then a good drawing ---------- */

update public.link_cards set stale = true, claimed_at = null, draw_failures = 1
where id = pg_temp.invite_card();
update public.link_cards set stale = false where id = pg_temp.story_card();
set local role service_role;
select pg_temp.claim_one('claim6');
insert into answers values ('save6', public.link_card_worker_save(jsonb_build_array(jsonb_build_object(
  'card_id', pg_temp.invite_card(), 'version', 'details from before',
  'file_path', '00000000-0000-4000-8000-0000000000a1.png', 'alt_text', 'An invitation.'))));
reset role;
select ok((pg_temp.invite_row()).claimed_at is null and (pg_temp.invite_row()).stale,
  'a drawing of details that changed meanwhile lets the card go, still due');

set local role service_role;
select pg_temp.claim_one('claim7');
select pg_temp.save_invite('claim7', jsonb_build_object(
  'file_path', '00000000-0000-4000-8000-0000000000a2.png', 'alt_text', 'An invitation.'));
reset role;
select ok((pg_temp.invite_row()).file_path = '00000000-0000-4000-8000-0000000000a2.png'
          and (pg_temp.invite_row()).draw_failures = 0
          and (pg_temp.invite_row()).drawn_version = pg_temp.answer('claim7') #>> '{due,0,version}',
  'a good drawing is kept with its fingerprint, and its failures count starts again');

/* ---------- 7. The invite link's language ---------- */

update public.profiles set locale = 'en' where id = '00000000-0000-4000-8000-000000000009';
update public.profiles set locale = 'ro' where id = '00000000-0000-4000-8000-000000000008';
insert into public.invites (user_id, purpose, code_hash, max_uses)
values ('00000000-0000-4000-8000-000000000009', 'platform', public.invite_code_hash('V88-ENGLISH-INVITE'), 1),
       ('00000000-0000-4000-8000-000000000008', 'platform', public.invite_code_hash('V88-ROMANIAN-INVITE'), 1);

select pg_temp.sign_out();
select is(public.invite_link_language('V88-ENGLISH-INVITE'), 'en',
  'a visitor reads an English member''s invite link as English');
select is(public.invite_link_language('V88-ROMANIAN-INVITE'), 'ro',
  'and a Romanian member''s invite link as Romanian');
select is(public.invite_link_language('NO-SUCH-INVITE'), null, 'an unknown code has no language');
reset role;

select * from finish();
rollback;

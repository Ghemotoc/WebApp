-- Database tests for the note sent with a request to join a space (story S1-E13-15; the PRIVACY
-- thread, 23 Dec 2026; GDPR art. 5(1)(c) and (e)).
-- What it proves:
-- - the note is there while the request waits, and gone after a yes, a no, a withdrawal and a block;
-- - an answer about one request leaves the notes of other requests alone;
-- - a reported note stays with its case, out of sight, and goes once the case is gone;
-- - a note whose request was answered before the change stays until somebody decides about it;
-- - nobody can call the trigger's function.
-- Personas: adult_writer (…01, the owner), teacher (…07) and blocker (…15), who ask to join. Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

create function pg_temp.sign_in(persona text) returns void language sql as $$
  select set_config('role', 'authenticated', true), set_config('request.jwt.claims',
    '{"sub": "00000000-0000-4000-8000-0000000000' || persona || '", "role": "authenticated"}', true);
$$;
create function pg_temp.as_postgres() returns void language sql as $$
  select set_config('role', 'postgres', true), set_config('request.jwt.claims', '', true);
$$;
-- The usernames and the notes that are kept, read as the database's owner.
create function pg_temp.handle_of(persona text) returns text language sql security definer as $$
  select profiles.handle from public.profiles
  where profiles.id = ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
create function pg_temp.notes_of(persona text) returns integer language sql security definer as $$
  select count(*)::integer from public.space_join_notes
  where space_join_notes.user_id = ('00000000-0000-4000-8000-0000000000' || persona)::uuid;
$$;
grant execute on all functions in schema pg_temp to authenticated;

update public.settings set value = value
  || '{"space_create": {"new_account": 20, "older_account": 20}, "space_join": {"new_account": 50, "older_account": 50}}'::jsonb
where key = 'rate_limits';

-- A space that approves each request.
select pg_temp.sign_in('01');
select public.create_space('Cerc 641', 'Un spațiu cu cereri.', '', 'members', 'approve', 'members', 'plum');

/* ---------- 1. Every answer ends the note ---------- */

select pg_temp.sign_in('15');
select public.join_space('cerc-641', 'Citesc mult.');
select pg_temp.sign_in('07');
select public.join_space('cerc-641', 'Scriu poezie.');
select is(pg_temp.notes_of('07'), 1, 'the note is kept while the request waits');

select pg_temp.sign_in('01');
select public.decide_space_join_request('cerc-641', pg_temp.handle_of('07'), false);
select is(pg_temp.notes_of('07'), 0, 'a no deletes the note');
select is(pg_temp.notes_of('15'), 1, 'the note of another request stays');

select pg_temp.sign_in('07');
select public.join_space('cerc-641', 'Încă o dată.');
select public.leave_space('cerc-641');
select is(pg_temp.notes_of('07'), 0, 'a withdrawn request deletes the note');

select public.join_space('cerc-641', 'A treia oară.');
select pg_temp.sign_in('01');
select public.decide_space_join_request('cerc-641', pg_temp.handle_of('07'), true);
select is(pg_temp.notes_of('07'), 0, 'a yes deletes the note');

select public.block_space_member('cerc-641', pg_temp.handle_of('15'));
select is(pg_temp.notes_of('15'), 0, 'a block deletes the note');

/* ---------- 2. A reported note stays with its case ---------- */

select pg_temp.sign_in('07');
select public.leave_space('cerc-641');
select public.join_space('cerc-641', 'Un text raportat.');
select pg_temp.sign_in('01');
select lives_ok(format($$select * from public.report_item('space_join_note', %L, 'harassment')$$,
    public.space_join_requests('cerc-641') -> 0 -> 'note' ->> 'id'), 'the owner reports a note');
select public.decide_space_join_request('cerc-641', pg_temp.handle_of('07'), false);
select pg_temp.as_postgres();
select results_eq($$select note, deleted_at is not null from public.space_join_notes
    where user_id = '00000000-0000-4000-8000-000000000007'$$,
  $$values ('Un text raportat.', true)$$, 'a reported note stays with its case, marked deleted');

select public.purge_records_without_case();
select is(pg_temp.notes_of('07'), 1, 'the nightly job leaves it while the case exists');

select public.delete_moderation_case(cases.id) from public.cases where cases.item_type = 'space_join_note';
select public.purge_records_without_case();
select is(pg_temp.notes_of('07'), 0, 'once the case is gone, the nightly job deletes the note');

/* ---------- 3. Older notes, and who can call it ---------- */

-- A note of a member who is already in the space, as before this change.
insert into public.space_join_notes (user_id, space_id, note)
select '00000000-0000-4000-8000-000000000001', spaces.id, 'O notă veche.' from public.spaces where spaces.slug = 'cerc-641';
select public.purge_records_without_case();
select is(pg_temp.notes_of('01'), 1, 'a note from before the change stays');

select is(has_function_privilege('authenticated', 'public.forget_answered_join_note()', 'execute'), false,
  'members can''t call the trigger''s function');

select * from finish();
rollback;

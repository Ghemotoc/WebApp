-- Database tests for the version a writer doesn't pick (S1-E3-16; CLAUDE.md rules 1 and 15).
-- What it proves:
-- - the saved draft goes in History even when an automatic version was kept a moment ago;
-- - this device's text goes in History, under the same rules as a save;
-- - the same text is never kept twice, by a pick or by the save that follows it;
-- - ordinary saves keep their 10 minutes;
-- - only the writer sees and restores such a version (allowed and denied);
-- - visitors, other members and accounts that can't write are refused, and the limit holds;
-- - nobody calls the inner helper.
-- No new table or policy: chapter_revisions_select_own is S1-E3-02a's.
begin;

create extension if not exists pgtap with schema extensions;

select plan(24);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('request.jwt.claims', '', true), set_config('role', 'anon', true);
$$;
-- How many versions of the test chapter hold these words (the caller sees only their own).
create function pg_temp.versions_saying(words text) returns integer language sql as $$
  select count(*)::integer from public.chapter_revisions where body = words;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

-- adult_writer's (…01) seed story gets a draft chapter (the seed has no chapters).
insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count,
  draft_version, draft_saved_at)
values ('00000000-0000-4000-9000-000000000001', '00000000-0000-4000-8000-000000000001', 'pick0001', 1,
  'Titlu', 'Pick: prima.', 2, 1, now() - interval '1 hour');

/* ---------- 1. The writer keeps this device's text ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
-- The other device saves: the first text becomes an automatic version, a moment ago.
select public.save_chapter_draft('pick0001', 'Titlu', 'Pick: laptop.', 1);
select is(public.keep_unpicked_chapter_version('pick0001') ->> 'status', 'kept',
  'the saved draft is kept, also when an automatic version is less than 10 minutes old');
select is(pg_temp.versions_saying('Pick: laptop.'), 1, 'the other device''s words are in History');
select is(public.save_chapter_draft('pick0001', 'Titlu', 'Pick: telefon.', 2) ->> 'status', 'saved',
  'then this device''s words are saved');
select is(pg_temp.versions_saying('Pick: laptop.'), 1, 'the save doesn''t keep the same words again');

/* ---------- 2. The writer keeps the other version ---------- */

select is(
  public.keep_unpicked_chapter_version('pick0001', 'Titlu', 'Pick: nesalvat.') ->> 'status', 'kept',
  'this device''s words are kept before they leave the screen');
select is(
  (select reason::text || '/' || title from public.chapter_revisions where body = 'Pick: nesalvat.'),
  'autosave/Titlu', 'as an automatic version, with its title');
select is((select draft_body from public.chapters where code = 'pick0001'), 'Pick: telefon.',
  'the draft itself doesn''t change');

/* ---------- 3. Never twice ---------- */

select is(
  public.keep_unpicked_chapter_version('pick0001', 'Titlu', 'Pick: nesalvat.') ->> 'status',
  'already_kept', 'the same words again are already kept');
select is(pg_temp.versions_saying('Pick: nesalvat.'), 1, 'and stay one version');
select is(
  public.keep_unpicked_chapter_version('pick0001', ' Titlu ', 'Pick: telefon.') ->> 'status',
  'already_kept', 'words the draft already holds need no version');
select is(public.keep_unpicked_chapter_version('pick0001', '', ' ') ->> 'status', 'nothing_to_keep',
  'an empty text is nothing to keep');

-- An old automatic version with the same words starts its 90 days anew.
reset role;
update public.chapter_revisions set created_at = now() - interval '80 days' where body = 'Pick: nesalvat.';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.keep_unpicked_chapter_version('pick0001', 'Titlu', 'Pick: nesalvat.');
select ok(
  (select created_at > now() - interval '1 day' from public.chapter_revisions where body = 'Pick: nesalvat.'),
  'words picked away again stay for 90 days from now');

/* ---------- 4. Ordinary saves keep their 10 minutes ---------- */

select public.save_chapter_draft('pick0001', 'Titlu', 'Pick: mai departe.', 3);
select is(pg_temp.versions_saying('Pick: telefon.'), 0,
  'an ordinary save within 10 minutes keeps nothing');

/* ---------- 5. Only the writer sees and restores it ---------- */

create temporary table named (label text primary key, id uuid) on commit drop;
grant all on named to anon, authenticated;
insert into named select 'version', id from public.chapter_revisions where body = 'Pick: nesalvat.';
-- teacher (…07) is another active member.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select is(pg_temp.versions_saying('Pick: nesalvat.'), 0, 'another member doesn''t see the version');
select is(public.restore_chapter_version((select id from named), 4) ->> 'status', 'not_found',
  'nor restores it');
select is(public.keep_unpicked_chapter_version('pick0001', 'Titlu', 'Pick: străin.') ->> 'status',
  'not_found', 'nor adds one to someone else''s chapter');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(public.restore_chapter_version((select id from named), 4) ->> 'status', 'saved',
  'the writer restores it');

/* ---------- 6. The rules of a save, and who may call ---------- */

select throws_ok(
  $$ select public.keep_unpicked_chapter_version('pick0001', 'Titlu', '<script>x</script>') $$,
  '23514', null, 'words that break a rule of the text are refused');
select throws_ok(
  $$ select public.keep_unpicked_chapter_version('pick0001', repeat('a', 201), 'Text') $$,
  '23514', null, 'and so is a title that is too long');
select throws_ok(
  $$ select public.keep_chapter_words(gen_random_uuid(), gen_random_uuid(), 'a', 'b', null) $$,
  '42501', null, 'a member can''t call the inner helper');

select pg_temp.sign_out();
select throws_ok($$ select public.keep_unpicked_chapter_version('pick0001') $$, '42501', null,
  'a visitor can''t call it');

-- suspended_user (…13) can't write.
select pg_temp.sign_in('00000000-0000-4000-8000-000000000013');
select is(public.keep_unpicked_chapter_version('pick0001') ->> 'status', 'not_active',
  'an account that can''t write is told so');

/* ---------- 7. The limit ---------- */

reset role;
update public.settings
set value = value || '{"chapter_pick": {"new_account": 1, "older_account": 1}}'::jsonb
where key = 'rate_limits';
delete from public.rate_limit_events where action = 'chapter_pick';
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select public.keep_unpicked_chapter_version('pick0001', 'Titlu', 'Pick: unu.');
select throws_ok(
  $$ select public.keep_unpicked_chapter_version('pick0001', 'Titlu', 'Pick: doi.') $$,
  '54000', null, 'more picks than the hourly limit are refused');
select is(pg_temp.versions_saying('Pick: doi.'), 0, 'and add nothing to History');

select * from finish();
rollback;

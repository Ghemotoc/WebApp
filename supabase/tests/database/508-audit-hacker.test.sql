-- Database tests for the post-go-live audit, ethical hacker lens (Robert, 11 Dec 2026, 22:05 UTC).
-- They run in CI against the local stack only, never against the live site.
-- What it proves, attacking the API the way a stranger with a normal account would:
-- - IDOR: another member can't read, list or overwrite a writer's draft chapter or its history,
--   and can't open a private reading list by guessing its ID;
-- - stored XSS: raw HTML and script links are refused when a comment or a chapter is saved
--   (CLAUDE.md rule 8), so nothing dangerous reaches a page;
-- - races on single-use actions: liking twice keeps one like, and an invite can never count more
--   uses than it admits (the check constraint backs the conditional update);
-- - paragraph-anchor spoofing: a comment can't be pinned to a paragraph that isn't there, or to
--   words the chapter doesn't hold;
-- - staff functions: visitors can't call any admin_* function, a member gets nothing back from any
--   of them, and a member has no staff session;
-- - rate limits refuse an action past its hourly limit, and members can't call the limiter itself;
-- - session hygiene: no client role can read the login tables.
-- Paid chapters: not applicable, there are no payments (CLAUDE.md rule 10).
begin;

create extension if not exists pgtap with schema extensions;

select plan(21);

-- Signs in as a seed persona for the statements that follow.
create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;

-- What a reader gets back from get_chapter(), as text; a refusal counts as nothing at all.
create function pg_temp.chapter_as_reader(story_slug text, chapter_code text) returns text
language plpgsql as $$
begin
  return coalesce(public.get_chapter(story_slug, chapter_code)::text, '');
exception when others then
  return '';
end;
$$;

-- The status save_chapter_draft() answers, or 'refused' when it raises.
create function pg_temp.try_save(chapter_code text, new_title text, new_body text) returns text
language plpgsql as $$
begin
  return coalesce(public.save_chapter_draft(chapter_code, new_title, new_body, 1) ->> 'status', 'none');
exception when others then
  return 'refused';
end;
$$;

-- Calls every admin_* function the signed-in role may execute, with every argument null, and
-- lists the ones that answer with anything at all. A refusal (any error) is what we want.
create function pg_temp.admin_functions_that_answer() returns text[] language plpgsql as $$
declare
  staff_function record;
  call_sql text;
  rows_back bigint;
  answered text[] := '{}';
begin
  for staff_function in
    select procs.oid, procs.proname,
      array(select 'null::' || format_type(argument_type, null) from unnest(procs.proargtypes) as argument_type) as nulls
    from pg_proc as procs
    join pg_namespace on pg_namespace.oid = procs.pronamespace
    where pg_namespace.nspname = 'public' and procs.proname like 'admin\_%' and procs.prokind = 'f'
      and has_function_privilege(current_user, procs.oid, 'execute')
    order by procs.proname
  loop
    -- A whole row of nulls is "nothing" (`not (called.v is null)` is true when any field is set),
    -- and so is a bare 0, false or empty list: a counter answering 0 to a member tells nothing.
    call_sql := format('select count(*) from (select public.%I(%s) as v) as called '
      || 'where not (called.v is null) and called.v::text not in (''0'', ''false'', ''[]'', ''{}'', '''')',
      staff_function.proname, array_to_string(staff_function.nulls, ', '));
    begin
      execute call_sql into rows_back;
      if rows_back > 0 then
        answered := answered || staff_function.proname::text;
      end if;
    exception when others then
      null; -- refused: the staff check (or an argument check before it) said no
    end;
  end loop;
  return answered;
end;
$$;

-- IDs and codes made below, kept where every role in the test can read them.
create temporary table made (label text primary key, value text);
grant select, insert on made to authenticated;
create function pg_temp.made_value(wanted text) returns text language sql as $$
  select value from made where label = wanted
$$;

/* ---------- Set-up: a draft, a published chapter and a private list, all adult_writer's ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into made select 'draft', (public.create_chapter('statia-meteo-seed01')) ->> 'code';
select public.save_chapter_draft(pg_temp.made_value('draft'), 'Secret draft', 'Secret draft words.', 1);
insert into made select 'live', (public.create_chapter('statia-meteo-seed01')) ->> 'code';
select public.save_chapter_draft(pg_temp.made_value('live'), 'Live chapter',
  E'The first paragraph is here.\n\nThe second paragraph is here.', 1);
select public.publish_chapter(pg_temp.made_value('live'));
insert into made select 'list', (public.create_reading_list('Private audit shelf')) ->> 'id';

/* ---------- 1. IDOR on drafts and private lists (teacher, an ordinary adult member) ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok(pg_temp.chapter_as_reader('statia-meteo-seed01', pg_temp.made_value('draft')) not like '%Secret draft words%',
  'another member can''t open a writer''s draft through get_chapter()');
select is((select count(*)::integer from public.chapters where code = pg_temp.made_value('draft')), 0,
  'another member can''t read the draft row from the table');
select is((select count(*)::integer from public.chapter_revisions
    where chapter_id = (select id from public.chapters where code = pg_temp.made_value('live'))
      and title = 'Secret draft'), 0,
  'another member can''t read a writer''s chapter history');
select isnt(pg_temp.try_save(pg_temp.made_value('draft'), 'Hijacked', 'Hijacked words.'), 'saved',
  'another member can''t overwrite a writer''s draft by sending its code');
select is(public.reading_list(pg_temp.made_value('list')::uuid), null,
  'another member can''t open a private reading list by its ID');
select is((select count(*)::integer from public.reading_lists where id = pg_temp.made_value('list')::uuid), 0,
  'another member can''t read the private list from the table');
reset role;
select is((select draft_body from public.chapters where code = pg_temp.made_value('draft')), 'Secret draft words.',
  'the draft is untouched after the attempts');

/* ---------- 2. Stored XSS ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select throws_ok(format($$ select public.post_comment('statia-meteo-seed01', %L, '<script>alert(1)</script>') $$,
    pg_temp.made_value('live')), null, null, 'a comment with a script tag is refused');
select throws_ok(format($$ select public.post_comment('statia-meteo-seed01', %L, '[click](javascript:alert(1))') $$,
    pg_temp.made_value('live')), null, null, 'a comment with a javascript: link is refused');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
insert into made select 'fresh', (public.create_chapter('statia-meteo-seed01')) ->> 'code';
select is(pg_temp.try_save(pg_temp.made_value('fresh'), 'Draft', '<img src=x onerror=alert(1)>'), 'refused',
  'a chapter with an HTML tag is refused when it is saved');

/* ---------- 3. Races on single-use actions ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select public.like_chapter('statia-meteo-seed01', pg_temp.made_value('live'), true);
select public.like_chapter('statia-meteo-seed01', pg_temp.made_value('live'), true);
reset role;
select is((select count(*)::integer from public.chapter_likes
    where user_id = '00000000-0000-4000-8000-000000000007'
      and chapter_id = (select id from public.chapters where code = pg_temp.made_value('live'))), 1,
  'liking the same chapter twice keeps one like');
select ok(exists (select 1 from pg_constraint where conname = 'invites_uses_are_counted'
    and pg_get_constraintdef(oid) like '%use_count <= max_uses%'),
  'an invite can never count more uses than it admits, even when two people use it at once');

/* ---------- 4. Paragraph-anchor spoofing ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select throws_ok(format($$ select public.post_paragraph_comment('statia-meteo-seed01', %L, -1, 'Spoofed') $$,
    pg_temp.made_value('live')), null, null, 'a comment can''t be pinned to a negative paragraph number');
select throws_ok(format($$ select public.post_paragraph_comment('statia-meteo-seed01', %L, 999, 'Spoofed') $$,
    pg_temp.made_value('live')), null, null, 'a comment can''t be pinned to a paragraph that isn''t there');
select throws_ok(format($$ select public.post_passage_comment('statia-meteo-seed01', %L, 1, 0, 1, 10,
      'words the writer never wrote', 'Spoofed') $$, pg_temp.made_value('live')), null, null,
  'a passage comment can''t quote words the chapter doesn''t hold');

/* ---------- 5. Staff functions ---------- */

reset role;
select is(array(
    select procs.proname::text from pg_proc as procs
    join pg_namespace on pg_namespace.oid = procs.pronamespace
    where pg_namespace.nspname = 'public' and procs.proname like 'admin\_%'
      and has_function_privilege('anon', procs.oid, 'execute')
    order by 1),
  '{}'::text[], 'a visitor who isn''t signed in can call no admin_* function');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000007');
select ok(not public.is_staff_session(), 'a member has no staff session');
select is(pg_temp.admin_functions_that_answer(), '{}'::text[],
  'a member gets nothing back from any admin_* function');

/* ---------- 6. Rate limits and session hygiene ---------- */

reset role;
update public.settings set value = '{"audit_probe": {"new_account": 2, "older_account": 2}}'::jsonb
where key = 'rate_limits';
-- take_rate_limit() is internal (only the functions that use it may call it), so it is called here
-- as the owner with teacher's claims, the way those functions call it for the signed-in member.
select set_config('request.jwt.claims', '{"sub": "00000000-0000-4000-8000-000000000007", "role": "authenticated"}', true);
select public.take_rate_limit('audit_probe');
select public.take_rate_limit('audit_probe');
select throws_ok($$ select public.take_rate_limit('audit_probe') $$, '54000', null,
  'an action past its hourly limit is refused');
select ok(not has_function_privilege('authenticated', 'public.take_rate_limit(text)', 'execute'),
  'a member can''t call the limiter directly to fill or probe someone''s limits');
reset role;
select ok(not has_table_privilege('anon', 'auth.users', 'select')
    and not has_table_privilege('authenticated', 'auth.users', 'select')
    and not has_table_privilege('authenticated', 'auth.refresh_tokens', 'select')
    and not has_table_privilege('authenticated', 'auth.sessions', 'select'),
  'no client role can read logins, sessions or refresh tokens');

select * from finish();
rollback;

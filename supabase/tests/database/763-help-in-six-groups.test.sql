-- Tests for Help in six groups and the three pages in its note (story S1-E20-04).
-- What it proves:
-- - every live help page stands in one of six groups, and its group's name is in the reader's language;
-- - the pages come in the order of the groups, and a page nobody placed keeps its section and is last;
-- - the address and the words of a page stay as they were;
-- - staff who may edit the website place a page and choose three pages for every language, and it is logged;
-- - a visitor, a member and a moderator can do neither, and nobody reads the tables directly.
begin;

create extension if not exists pgtap with schema extensions;

select plan(27);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
-- The hint of the error a statement raises, or null when it doesn't raise.
create function pg_temp.hint_of(statement text) returns text language plpgsql as $$
declare
  raised_hint text;
begin
  execute statement;
  return null;
exception when others then
  get stacked diagnostics raised_hint = pg_exception_hint;
  return raised_hint;
end;
$$;
grant execute on all functions in schema pg_temp to authenticated, anon;

/* ---------- What a visitor sees ---------- */

set local role anon;
select is((select count(distinct content ->> 'group') from public.website_content('help_page', null, 'en')
  where entry_key not like 'legal-%'), 6::bigint, 'allowed: a visitor sees the help pages in six groups');
select is((select count(*) from public.website_content('help_page', null, 'en')
  where entry_key not like 'legal-%' and content ->> 'group' is null), 0::bigint, 'every help page has a group');
select is((select array_agg(content ->> 'section' order by first_place) from (
    select content ->> 'section' as name, min((content ->> 'order')::integer) as first_place,
      jsonb_build_object('section', content ->> 'section') as content
    from public.website_content('help_page', null, 'en') group by content ->> 'section') as groups),
  array['Start here', 'Account', 'Read', 'Write', 'Together', 'Safety and rules'], 'the groups have their names and order');
select is((select content ->> 'section' from public.website_content('help_page', null, 'sv') where entry_key = 'writers-rights'),
  'Skriv', 'a Swedish reader sees the group in Swedish');
select is((select array_agg(entry_key) from (select entry_key from public.website_content('help_page', null, 'en') limit 3) as first_rows),
  array['getting-started', 'join-as-a-teenager', 'how-to-log-in'], 'the pages come in the order of the groups');
select ok(not exists (select 1 from public.website_content('help_page', null, 'en') where content ? 'notePlace'),
  'no page is in the note before staff choose three');
reset role;
select is((select count(*) from public.help_groups where (select count(*) from jsonb_object_keys(names)) = 10),
  6::bigint, 'each group has a name in ten languages');
select is((select count(*) from public.help_page_places as places where not exists (
    select 1 from public.cms_live_versions('help_page') as live where live.entry_key = places.entry_key)),
  0::bigint, 'every placed page exists, at the address it had');
select is(
  (select content - 'group' - 'order' - 'section' from public.website_content('help_page', null, 'en') where entry_key = 'getting-started'),
  (select content - 'section' from public.cms_live_versions('help_page') where entry_key = 'getting-started' and language_code = 'en' and market_code is null),
  'the words of a page stay as staff wrote them');

/* ---------- Who may not ---------- */

set local role anon;
select throws_ok($$ select public.admin_help_places() $$, '42501', null, 'denied: a visitor can''t read the staff list');
select throws_ok($$ select * from public.help_page_places $$, '42501', null, 'denied: nobody reads the places directly');
reset role;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.admin_set_help_group('getting-started', 'read') $$, '42501', null, 'denied: a member can''t move a page');
select throws_ok($$ select public.admin_set_help_note('{}') $$, '42501', null, 'denied: a member can''t change the note');
select is((select count(*) from public.help_groups), 0::bigint, 'denied: help_groups_no_client: a member reads no row of the table');
select is((select count(*) from public.help_page_places), 0::bigint, 'denied: help_page_places_no_client: a member reads no row of the table');
select throws_ok($$ update public.help_groups set place = 1 $$, '42501', null, 'denied: a member can''t change a group');
reset role;
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select throws_ok($$ select public.admin_set_help_group('getting-started', 'read') $$, '42501', null, 'denied: a moderator can''t move a page');
reset role;

/* ---------- What website staff do ---------- */

select pg_temp.sign_in((select id::text from public.profiles where handle = 'admin'));
select is(jsonb_array_length(public.admin_help_places() -> 'groups'), 6, 'allowed: help_groups_no_client and allowed: help_page_places_no_client: an admin reads both through the function');
select public.admin_set_help_group('writers-rights', 'safety');
select is((select content ->> 'section' from public.website_content('help_page', null, 'ro') where entry_key = 'writers-rights'),
  'Siguranță și reguli', 'allowed: an admin moves a page, in every language at once');
select is(pg_temp.hint_of($$ select public.admin_set_help_group('writers-rights', 'other') $$), 'unknown_group',
  'denied: a group outside the six');
select throws_ok($$ select public.admin_set_help_group('no-such-page', 'read') $$, 'P0002', null, 'denied: a page that doesn''t exist');
select public.admin_set_help_note(array['how-to-schedule-chapters', 'join-as-a-teenager', 'how-to-class-space']);
select is((select array_agg(entry_key order by (content ->> 'notePlace')::integer)
    from public.website_content('help_page', null, 'de') where content ? 'notePlace'),
  array['how-to-schedule-chapters', 'join-as-a-teenager', 'how-to-class-space'],
  'allowed: an admin chooses three pages, and a German reader sees them in that order');
select is(pg_temp.hint_of($$ select public.admin_set_help_note(array['getting-started', 'getting-started', 'how-to-log-in']) $$),
  'three_or_none', 'denied: the same page twice');
select is(pg_temp.hint_of($$ select public.admin_set_help_note(array['getting-started', 'no-such-page', 'how-to-log-in']) $$),
  'page_not_live', 'denied: a page that isn''t live');
select public.admin_set_help_note('{}');
select ok(not exists (select 1 from public.website_content('help_page', null, 'en') where content ? 'notePlace'),
  'an admin empties the note');
reset role;
select is((select count(*) from public.audit_log where action in ('website.help_group_set', 'website.help_note_set')),
  3::bigint, 'each change is in the staff log');

/* ---------- A page nobody placed ---------- */

delete from public.help_page_places where entry_key = 'getting-started';
select is((select entry_key || ':' || (content ->> 'section') from (
    select *, row_number() over () as row_place from public.website_content('help_page', null, 'en')) as listed
  order by row_place desc limit 1), 'getting-started:Start here', 'a page without a group keeps its section and comes last');

select * from finish();
rollback;

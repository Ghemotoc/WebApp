-- Database tests for writing prompts in every language and campaign prompts (S1-E11-104).
-- What it proves:
-- - staff save words in any language of the site; only English is needed; an unknown language, a
--   text over 300 characters and a list that isn't one are refused; leaving the languages out keeps
--   them, and an empty text takes one away; short names follow the same rules, up to 30 characters;
-- - a campaign needs a last day that isn't before the first, may name a page that exists, and never
--   shares a day with another campaign; a weekly prompt has neither, and may start on the same day;
-- - a member and a moderator can't save a campaign, and members can't read the table;
-- - hub_writing_prompts() gives the reader's language or English, the weekly prompts and only the
--   campaign that runs today, with a link only while the page is live; a visitor gets nothing;
-- - writers_hub_prompts(), which the apps read, never shows a campaign and never misses a text;
-- - a story can start from a campaign prompt; a deleted campaign leaves the hub;
-- - the first campaign, The Wonderful Wizard of Oz, has its days and words in every language of the site.
-- Personas: adult_writer (…01), admin (…09), moderator (…10). Rolled back.
begin;

create extension if not exists pgtap with schema extensions;

select plan(42);

create function pg_temp.sign_in(persona_id text) returns void language sql as $$
  select set_config('role', 'authenticated', true),
         set_config('request.jwt.claims', '{"sub": "' || persona_id || '", "role": "authenticated"}', true);
$$;
create function pg_temp.sign_out() returns void language sql as $$
  select set_config('role', 'anon', true), set_config('request.jwt.claims', '', true);
$$;
-- The SQLSTATE a statement raises, or 'ok' when it runs.
create function pg_temp.refusal(statement text) returns text language plpgsql as $$
begin
  execute statement;
  return 'ok';
exception when others then
  return sqlstate;
end;
$$;
-- Prompt IDs the test names later, kept where every role can read them.
create temporary table kept (label text primary key, id uuid) on commit drop;
grant all on kept to anon, authenticated;
create function pg_temp.kept(wanted text) returns uuid language sql as $$
  select id from kept where label = wanted;
$$;
-- An audit-log row of a prompt with this action, read past the policies.
create function pg_temp.a_log(prompt uuid, wanted text) returns jsonb language sql security definer as $$
  select to_jsonb(audit_log) from public.audit_log where target_id = prompt::text
    and audit_log.action = wanted limit 1;
$$;
grant execute on all functions in schema pg_temp to anon, authenticated;

/* ---------- 1. The first campaign, as the migration loads it ---------- */

select is((select row(starts_on, ends_on)::text from public.writing_prompts
           where prompt_kind = 'campaign' and deleted_at is null and prompt_en like 'Reimagine The Wonderful Wizard of Oz%'),
  row(date '2027-01-01', date '2027-02-28')::text,
  'the Oz campaign runs from 1 January to 28 February 2027');
select is((select count(*)::integer from public.writing_prompts,
             unnest(public.interface_language_codes()) as codes (code)
           where prompt_en like 'Reimagine The Wonderful Wizard of Oz%' and prompt_kind = 'campaign'
             and (coalesce(case codes.code when 'en' then prompt_en when 'ro' then prompt_ro
               else other_words ->> codes.code end, '') = '' or not tag_names ? codes.code)), 0,
  'and has its words and its short name in every language of the site');

-- Everything loaded steps aside, so that the days below are free on every date.
update public.writing_prompts set deleted_at = now() where deleted_at is null;
-- Two campaign pages: one visitors can open, one that waits for next week.
insert into public.landing_pages (slug, page_type) values ('live-687', 'campaign'), ('later-687', 'campaign');
insert into public.landing_page_versions (page_id, status, published_at, content, show_from)
select pages.id, 'published', now(), oz.content,
  public.romania_today() + case pages.slug when 'live-687' then -1 else 7 end
from public.landing_pages as pages
cross join (select versions.content from public.landing_page_versions as versions
  join public.landing_pages as oz_pages on oz_pages.id = versions.page_id
  where versions.status = 'published' limit 1) as oz
where pages.slug in ('live-687', 'later-687');

/* ---------- 2. Words in every language ---------- */

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
insert into kept select 'weekly', public.admin_save_writing_prompt(null, null, ' A letter arrives late. ',
  public.romania_today() - 2, '{"sv": " Ett brev kommer för sent. ", "de": "  "}');
insert into kept select 'old', public.admin_save_writing_prompt(null, 'Ultimul tren.', 'The last train.',
  public.romania_today() - 30);
select is((select row(prompt_kind, prompt_ro, prompt_en, other_words)::text from public.writing_prompts
           where id = pg_temp.kept('weekly')),
  row('weekly', null, 'A letter arrives late.', '{"sv": "Ett brev kommer för sent."}'::jsonb)::text,
  'only English is needed; the words lose the spaces around them, and an empty language is left out');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, 'Scrie', null, public.romania_today() - 9) $$),
  '23514', 'a prompt without English words is refused');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Write', public.romania_today() - 9, '{"xx": "Write"}') $$),
  '23514', 'a language the site doesn''t have is refused');
select is(pg_temp.refusal(format($$ select public.admin_save_writing_prompt(null, null, 'Write', public.romania_today() - 9, %L) $$,
  jsonb_build_object('sv', repeat('a', 301)))), '23514', 'a text over 300 characters is refused in any language');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Write', public.romania_today() - 9, '["sv"]') $$),
  '23514', 'the other languages must be named');
select public.admin_save_writing_prompt(pg_temp.kept('weekly'), 'O scrisoare.', 'A letter arrives late.', public.romania_today() - 2);
select is((select other_words from public.writing_prompts where id = pg_temp.kept('weekly')),
  '{"sv": "Ett brev kommer för sent."}'::jsonb, 'a page from before the release changes a prompt and the other languages stay');
select is(pg_temp.a_log(pg_temp.kept('weekly'), 'writing_prompt.saved') #>> '{after_values,other_words,sv}', 'Ett brev kommer för sent.',
  'the audit log keeps the words in the other languages');
select public.admin_save_writing_prompt(pg_temp.kept('weekly'), '', 'A letter arrives late.',
  public.romania_today() - 2, '{"sv": "", "fr": "Une lettre arrive trop tard."}');
select is((select row(prompt_ro, other_words)::text from public.writing_prompts where id = pg_temp.kept('weekly')),
  row(null, '{"fr": "Une lettre arrive trop tard."}'::jsonb)::text, 'an empty text takes its language away');

-- The short name, which becomes the tag of the prompt's stories.
select public.admin_save_writing_prompt(pg_temp.kept('weekly'), '', 'A letter arrives late.',
  public.romania_today() - 2, tag_names => '{"en": " The letter ", "fr": "La lettre", "sv": ""}');
select is((select row(tag_names, other_words)::text from public.writing_prompts where id = pg_temp.kept('weekly')),
  row('{"en": "The letter", "fr": "La lettre"}'::jsonb, '{"fr": "Une lettre arrive trop tard."}'::jsonb)::text,
  'a prompt gets a short name in each language, and its words stay');
select is(pg_temp.refusal(format($$ select public.admin_save_writing_prompt(%L, '', 'A letter', public.romania_today() - 2, tag_names => %L) $$,
  pg_temp.kept('weekly'), jsonb_build_object('en', repeat('a', 31)))), '23514', 'a short name has up to 30 characters');
select is(pg_temp.refusal(format($$ select public.admin_save_writing_prompt(%L, '', 'A letter', public.romania_today() - 2, tag_names => '{"xx": "Letter"}') $$,
  pg_temp.kept('weekly'))), '23514', 'in a language the site knows');

/* ---------- 3. Campaign prompts ---------- */

select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Retell', public.romania_today(), null, 'campaign') $$),
  '23514', 'a campaign needs a last day');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Retell', public.romania_today(), null, 'campaign', public.romania_today() - 1) $$),
  '23514', 'and it can''t be before the first');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Retell', public.romania_today(), null, 'campaign', public.romania_today(), 'no-such-page') $$),
  '23503', 'a page that doesn''t exist is refused');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Retell', public.romania_today(), null, 'monthly') $$),
  '23514', 'there are two kinds only');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Write', public.romania_today() - 9, null, 'weekly', public.romania_today()) $$),
  '23514', 'a weekly prompt has no last day of its own');
insert into kept select 'campaign', public.admin_save_writing_prompt(null, null, 'Retell a classic.',
  public.romania_today() - 2, '{"sv": "Berätta om en klassiker."}', 'campaign', public.romania_today(), 'live-687');
select is((select count(*)::integer from public.writing_prompts where id = pg_temp.kept('campaign')), 1,
  'a campaign may start on the same day as a weekly prompt');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Another', public.romania_today(), null, 'campaign', public.romania_today() + 9) $$),
  '23P01', 'two campaigns can''t share a day');
insert into kept select 'next campaign', public.admin_save_writing_prompt(null, null, 'Another classic.',
  public.romania_today() + 1, null, 'campaign', public.romania_today() + 60, 'later-687');
select isnt(pg_temp.kept('next campaign'), null, 'the next one may start the day after');
select is(pg_temp.refusal(format($$ select public.admin_save_writing_prompt(%L, null, 'Retell', public.romania_today() - 2, null, 'weekly') $$,
  pg_temp.kept('campaign'))), '23514', 'a saved campaign stays a campaign, so it still needs its last day');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Mine', public.romania_today() + 90, null, 'campaign', public.romania_today() + 99) $$),
  '42501', 'denied: a member can''t add a campaign');
select is((select count(*)::integer from public.writing_prompts), 0, 'denied: a member can''t read the table');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000010');
select is(pg_temp.refusal($$ select public.admin_save_writing_prompt(null, null, 'Mine', public.romania_today() + 90, null, 'campaign', public.romania_today() + 99) $$),
  '42501', 'denied: nor can a moderator, who has no contests area');

/* ---------- 4. What the website shows ---------- */

select pg_temp.sign_out();
select is(pg_temp.refusal($$ select * from public.hub_writing_prompts('en') $$), '42501',
  'denied: a visitor who isn''t logged in gets no prompts');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select array_agg(prompt_id) from public.hub_writing_prompts('sv')),
  array[pg_temp.kept('weekly'), pg_temp.kept('old'), pg_temp.kept('campaign')],
  'allowed: a member gets the weekly prompts, newest first, and the campaign that runs today, not the next one');
select is((select row(words, words_language)::text from public.hub_writing_prompts('sv') where prompt_kind = 'campaign'),
  row('Berätta om en klassiker.', 'sv')::text, 'the words are in the reader''s language');
select is((select row(words, words_language)::text from public.hub_writing_prompts('de') where prompt_kind = 'campaign'),
  row('Retell a classic.', 'en')::text, 'or in English when that language is missing');
select is((select row(words, words_language)::text from public.hub_writing_prompts('ro') where prompt_id = pg_temp.kept('old')),
  row('Ultimul tren.', 'ro')::text, 'Romanian comes from its own place');
select is((select count(*)::integer from public.hub_writing_prompts(null) where words_language = 'en'), 3,
  'an unknown language reads in English');
select is((select tag_name from public.hub_writing_prompts('fr') where prompt_id = pg_temp.kept('weekly')), 'La lettre',
  'the short name is in the reader''s language');
select is((select tag_name from public.hub_writing_prompts('ro') where prompt_id = pg_temp.kept('weekly')), 'The letter',
  'or in English');
select is((select count(*)::integer from public.hub_writing_prompts('en', pg_temp.kept('next campaign'))), 3,
  'denied: a link to a prompt that hasn''t started brings nothing more');
select is((select row(ends_on, is_current, writer_count, campaign_slug)::text from public.hub_writing_prompts('en')
           where prompt_kind = 'campaign'),
  row(public.romania_today(), true, 0, 'live-687')::text,
  'a campaign shows on its last day too, with its page while visitors can open it');
select is((select array_agg(prompt_ro) from public.writers_hub_prompts()),
  array['A letter arrives late.', 'Ultimul tren.'],
  'the apps'' list has the weekly prompts only, and English words where Romanian is missing');
select is(public.start_story_from_prompt('statia-meteo-seed01', pg_temp.kept('campaign')), true,
  'a writer starts a story from the campaign prompt');
select is((select writer_count from public.hub_writing_prompts('en') where prompt_kind = 'campaign'), 1,
  'and the campaign counts its writer');

-- The page goes back to waiting: the prompt stays, the link goes.
select set_config('role', 'postgres', true);
update public.writing_prompts set campaign_slug = 'later-687' where id = pg_temp.kept('campaign');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select row(words, campaign_slug)::text from public.hub_writing_prompts('en') where prompt_kind = 'campaign'),
  row('Retell a classic.', null)::text, 'a page that isn''t live yet gets no link');

select pg_temp.sign_in('00000000-0000-4000-8000-000000000009');
select public.admin_delete_writing_prompt(pg_temp.kept('campaign'));
select is(pg_temp.a_log(pg_temp.kept('campaign'), 'writing_prompt.deleted') #>> '{before_values,ends_on}', public.romania_today()::text,
  'a deleted campaign keeps its days in the audit log');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select count(*)::integer from public.hub_writing_prompts('en') where prompt_kind = 'campaign'), 0,
  'and leaves the hub');

-- A campaign that is over: only a link to it still opens it.
select set_config('role', 'postgres', true);
update public.writing_prompts set starts_on = public.romania_today() - 90, ends_on = public.romania_today() - 40
where id = pg_temp.kept('next campaign');
select pg_temp.sign_in('00000000-0000-4000-8000-000000000001');
select is((select array_agg(row(is_current, ends_on)::text) from public.hub_writing_prompts('en', pg_temp.kept('next campaign'))
           where prompt_kind = 'campaign'),
  array[row(false, public.romania_today() - 40)::text],
  'allowed: a link to a campaign that is over still finds it, as an earlier one');

select * from finish();
rollback;

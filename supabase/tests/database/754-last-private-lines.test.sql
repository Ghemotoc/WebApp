-- Database tests for the last lines that said "private" (S1-E11-133; migration
-- s1_e11_133_last_private_lines). What it proves: three landing pages, the description for search engines
-- and two Help pages say who can't see something, in all ten languages, and the words around them stay.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(8);

-- The ten languages of the site.
create function pg_temp.site_languages() returns text[] language sql immutable as $$
  select array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];
$$;

-- One field of one block that visitors see today, as JSON text.
create function pg_temp.page_words(page_slug text, block_id text, field_name text, language_code text)
returns text language sql as $$
  select (blocks.block -> language_code -> field_name)::text
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
  where pages.slug = page_slug and blocks.block ->> 'id' = block_id;
$$;

-- What search engines show about the Story Atlas page, in one language.
create function pg_temp.search_description(language_code text) returns text language sql as $$
  select live.content -> 'search' -> language_code ->> 'description'
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = 'story-atlas';
$$;

-- The text of one Help page that visitors read today, in one language.
create function pg_temp.help_text(page_key text, wanted_language text) returns text language sql as $$
  select live.content ->> 'body' from public.cms_live_versions('help_page') as live
  where live.entry_key = page_key and live.language_code = wanted_language;
$$;

-- "Other members", the way each language says it, with a capital or without one. The list keeps one form
-- that is in every sentence of a language.
create function pg_temp.names_other_members(words text) returns boolean language sql immutable as $$
  select words ~* '(other members|ceilalți membri|andra medlemmar|andre medlemmer|andere Mitglieder|autres membres|demás miembros|altri membri|outros membros)';
$$;

/* ---------- The landing pages ---------- */

select ok(strpos(pg_temp.page_words('write', 'write-atlas', 'body', 'en'),
  'Other members can''t see it until a part is turned on for readers.') > 0,
  'Write says who can''t see a plan');
select ok(strpos(pg_temp.page_words('story-atlas', 'story-atlas-questions', 'items', 'en'),
  'A single character or place can stay hidden from readers.') > 0,
  'the answer about readers says hidden from readers');
select is(
  (select count(*)::integer from unnest(pg_temp.site_languages()) as languages (code)
   cross join (values ('write', 'write-atlas', 'body'), ('story-atlas', 'story-atlas-share', 'body'),
     ('cookbooks', 'cookbooks-questions', 'items')) as places (page_slug, block_id, field_name)
   where pg_temp.names_other_members(pg_temp.page_words(page_slug, block_id, field_name, code))),
  30, 'three pages say it in all ten languages');
select is(
  (select count(distinct jsonb_array_length(pg_temp.page_words('story-atlas', 'story-atlas-questions', 'items', code)::jsonb))::integer
   from unnest(pg_temp.site_languages()) as languages (code)),
  1, 'every language keeps the same number of questions');
select is(
  (select count(*)::integer from unnest(pg_temp.site_languages()) as languages (code)
   where pg_temp.names_other_members(pg_temp.search_description(code))
     and char_length(pg_temp.search_description(code)) <= 160),
  10, 'search engines get the same words, short enough to show whole');

/* ---------- Help ---------- */

select ok(strpos(pg_temp.help_text('how-to-story-atlas', 'en'),
  'Other members can''t see the plan until an area is turned on under **Readers**') > 0,
  'the page about Story Atlas names the place to turn an area on');
select ok(strpos(pg_temp.help_text('how-to-choose-who-reads', 'en'),
  'other members can''t read it, even with chapters out.') > 0,
  'the line about Private says who can''t read the story');
select is(
  (select count(*)::integer from unnest(pg_temp.site_languages()) as languages (code)
   cross join unnest(array['how-to-story-atlas', 'how-to-choose-who-reads']) as pages (page_key)
   where pg_temp.names_other_members(pg_temp.help_text(page_key, code))),
  20, 'the two Help pages say it in all ten languages');

select * from finish();
rollback;

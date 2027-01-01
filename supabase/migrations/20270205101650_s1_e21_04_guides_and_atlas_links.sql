/*
 * Migration: the Story Atlas page, the Wizard of Oz page and the writing guides lead to each other
 * (S1-E21-04; epic S1-E21).
 *
 * Why: a reader of one page didn't find the next one that helps. Robert, 1 January 2027: "Yes, this
 * should be done earlier."
 * What it does:
 * - on /c/story-atlas, "How to build a character" opens that guide, not the list of every guide;
 * - on /c/retell-the-wonderful-wizard-of-oz, a sentence after the link to a guide leads to /prompts;
 * - in ten guides, the words "Story Atlas" in the step about the plan lead to /c/story-atlas;
 * - in the guide "Finding a story idea", one new sentence leads to /prompts (words: Grace and Robin).
 * - the editor's check of links knows the address /prompts, which it refused until now.
 * All in every language of the site. Each page and guide gets a new version from today, and the
 * version before it stays in the history. Words that staff changed stay as they are. Running it again changes nothing.
 * No table changes, and no rule about who may see or change something.
 * Who reads the result: src/features/landing-pages/, through landing_page(), and the guides' pages,
 * through published_guides().
 */

/*
 * pg_temp.publish_changed_page: publishes, from today, a live page with one block changed.
 * A temporary function, gone at the end of this file.
 * Inputs: page_slug (the address after /c/), block_id, field_name (the text to change) and new_texts,
 * an object with the whole new text by language code; a language left out keeps its text.
 * Errors: raises check_violation when the page would not pass Publish in the editor.
 */
create function pg_temp.publish_changed_page(page_slug text, block_id text, field_name text, new_texts jsonb)
returns void
language plpgsql
as $$
declare
  live_page record;
  new_content jsonb;
  block_place integer;
  language_code text;
  content_problems text[];
begin
  -- Step 1: the live version and the block's place in it. No such page or block: nothing to do.
  select pages.id, pages.page_type, live.content, (blocks.place - 1)::integer as place into live_page
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') with ordinality as blocks (block, place)
  where pages.slug = page_slug and pages.archived_at is null and blocks.block ->> 'id' = block_id;
  if live_page.id is null then
    raise warning 'The page % has no block %, so it stays as it is.', page_slug, block_id;
    return;
  end if;
  new_content := live_page.content;
  block_place := live_page.place;
  -- Step 2: the new text of each language.
  for language_code in select jsonb_object_keys(new_texts) loop
    new_content := jsonb_set(new_content, array['blocks', block_place::text, language_code, field_name],
      new_texts -> language_code, false);
  end loop;
  if new_content = live_page.content then
    return;
  end if;
  -- Step 3: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems(live_page.page_type, new_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The % page has problems: %', page_slug, content_problems using errcode = 'check_violation';
  end if;
  insert into public.landing_page_versions (page_id, content, status, show_from, published_at)
  values (live_page.id, new_content, 'published', public.romania_today(), clock_timestamp());
end;
$$;

/*
 * pg_temp.live_texts: one text of a live page's block, by language code.
 * A temporary function, gone at the end of this file. Returns no row for a language without the text.
 */
create function pg_temp.live_texts(page_slug text, block_id text, field_name text)
returns table (language_code text, words text)
language sql
as $$
  select languages.code, blocks.block -> languages.code ->> field_name
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
  cross join lateral unnest(public.interface_language_codes()) as languages (code)
  where pages.slug = page_slug and blocks.block ->> 'id' = block_id
    and blocks.block -> languages.code ->> field_name is not null;
$$;

/* ---------- 1. The Story Atlas page leads to the guide ---------- */

-- Only the line that ends in the plain address of the guides; a line that staff pointed elsewhere stays.
select pg_temp.publish_changed_page('story-atlas', 'story-atlas-more', 'links', (
  select coalesce(jsonb_object_agg(texts.language_code, regexp_replace(texts.words, '\| /guides$',
    '| /guides/characters/making-characters-people-care-about', 'n')), '{}'::jsonb)
  from pg_temp.live_texts('story-atlas', 'story-atlas-more', 'links') as texts));

/* ---------- 2. The Wizard of Oz page leads to the prompts ---------- */

-- The sentence goes at the end of the box about the book, straight after the link to a guide. A text
-- that links to the prompts already stays as it is.
select pg_temp.publish_changed_page('retell-the-wonderful-wizard-of-oz', 'book', 'body', (
  select coalesce(jsonb_object_agg(texts.language_code, texts.words || ' ' || added.sentence), '{}'::jsonb)
  from pg_temp.live_texts('retell-the-wonderful-wizard-of-oz', 'book', 'body') as texts
  join (values
    ('en', 'For more ideas, go to [Writing prompts](/prompts).'),
    ('ro', 'Pentru alte idei, mergi la [Teme de scris](/prompts).'),
    ('sv', 'Fler idéer hittar du bland [skrivövningarna](/prompts).'),
    ('nb', 'Flere ideer finner du blant [skriveøvelsene](/prompts).'),
    ('da', 'Flere idéer finder du blandt [skriveidéerne](/prompts).'),
    ('de', 'Weitere Ideen gibt es bei den [Schreibimpulsen](/prompts).'),
    ('fr', 'Pour d’autres pistes, va voir les [idées d’écriture](/prompts).'),
    ('es', 'Para más inspiración, ve a [Ideas para escribir](/prompts).'),
    ('it', 'Per altre idee, vai agli [spunti di scrittura](/prompts).'),
    ('pt', 'Para mais inspiração, vá para [Ideias para escrever](/prompts).')
  ) as added (language_code, sentence) on added.language_code = texts.language_code
  where strpos(texts.words, '(/prompts)') = 0));

/* ---------- 3. A guide or help page may link to the prompts ---------- */

/**
 * The links in a website text that lead nowhere on the site, so Publish can refuse them.
 * New here: /prompts, the writing prompts page (S1-E21-01), is one of the site's addresses.
 *
 * @param markdown - the text
 * @param market - the country of the text, or null for the shared one
 * @param field_name - the field the text stands in, named in each problem
 * @returns one "field:broken_link:address" for each link; empty when they all lead somewhere
 */
create or replace function public.cms_link_problems(markdown text, market text, field_name text)
returns text[] language sql stable security definer set search_path = '' as $$
  select coalesce(array_agg(field_name || ':broken_link:' || links.address), array[]::text[])
  from (
    select (regexp_matches(coalesce(markdown, ''), '\]\((/[^)\s]*)\)', 'g'))[1] as address
  ) as links
  where case
    -- A help page must exist as a shared page or in the same country, live or drafted.
    when links.address ~ '^/help/[a-z0-9-]+$' then not exists (
      select 1 from public.cms_versions as versions
      where versions.content_kind = 'help_page'
        and (versions.market_code is null or versions.market_code = market)
        and versions.entry_key = substring(links.address from '^/help/([a-z0-9-]+)$')
    )
    -- A landing page must exist and not be archived (CONTESTS-13a2c).
    when links.address ~ '^/c/[a-z0-9-]+/?$' then not exists (
      select 1 from public.landing_pages as pages
      where pages.slug = substring(links.address from '^/c/([a-z0-9-]+)')
        and pages.archived_at is null
    )
    -- A guide must exist, live or drafted (GUIDES-1).
    when links.address ~ '^/guides/[a-z0-9-]+/[a-z0-9-]+/?$' then not exists (
      select 1 from public.cms_versions as versions
      where versions.content_kind = 'guide'
        and versions.entry_key = substring(links.address from '^/guides/[a-z0-9-]+/([a-z0-9-]+)')
    )
    -- Otherwise the path must start with one of the app's public addresses.
    else links.address !~ '^/(help|guides(/[a-z0-9-]+)?|legal(/[a-z-]+)?|discover|hub|forums(/[a-z0-9-]+)?|sign-up|sign-in|contact|report|write|prompts|settings|moderator-mail|my-reports|s/[a-z0-9-]+|u/[A-Za-z0-9._-]+)?/?(#[a-z0-9-]+)?$'
  end;
$$;

/* ---------- 4. Ten guides lead to the Story Atlas page ---------- */

/*
 * pg_temp.publish_guide_step: publishes, from today, the newest version of one guide in one language
 * with a new text in one step.
 * A temporary function, gone at the end of this file. A guide that staff changed or took down stays.
 * Inputs: guide_slug, guide_language, step_number (counted from 1), old_words (the first place where
 * they stand changes) and new_words.
 * Errors: raises check_violation when the guide would not pass Publish in the editor.
 */
create function pg_temp.publish_guide_step(guide_slug text, guide_language text, step_number integer,
  old_words text, new_words text)
returns void
language plpgsql
as $$
declare
  newest public.cms_versions;
  step_path text[] := array['steps', (step_number - 1)::text, 'body'];
  step_body text;
  words_place integer;
  content_problems text[];
begin
  -- Step 1: the newest published version, also one that only shows from a later day.
  select versions.* into newest from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = guide_slug
    and versions.language_code = guide_language and versions.market_code is null
    and versions.status = 'published'
  order by versions.show_from desc, versions.published_at desc
  limit 1;
  if newest.id is null or newest.user_id is not null or newest.is_removal then
    raise warning 'The guide % in % is not ours to change, so it stays as it is.', guide_slug, guide_language;
    return;
  end if;
  -- Step 2: the step's text. With the link in it already there is nothing to do.
  step_body := newest.content #>> step_path;
  if strpos(step_body, new_words) > 0 then
    return;
  end if;
  words_place := strpos(step_body, old_words);
  if coalesce(words_place, 0) = 0 then
    raise warning 'Step % of the guide % in % has other words now.', step_number, guide_slug, guide_language;
    return;
  end if;
  newest.content := jsonb_set(newest.content, step_path, to_jsonb(
    overlay(step_body placing new_words from words_place for length(old_words))), false);
  -- Step 3: the same checks as Publish in the editor.
  content_problems := public.cms_content_problems(newest);
  if cardinality(content_problems) > 0 then
    raise exception 'The guide % in % has problems: %', guide_slug, guide_language, content_problems
      using errcode = 'check_violation';
  end if;
  insert into public.cms_versions
    (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
  values (newest.content_kind, newest.entry_key, newest.market_code, newest.language_code, newest.content,
    'published', greatest(newest.show_from, public.romania_today()), clock_timestamp());
end;
$$;

-- The guides and the step that names the plan. Romanian calls it "Atlasul poveștii".
select pg_temp.publish_guide_step(guides.slug, languages.code, guides.step_number, plan.name,
  '[' || plan.name || '](/c/story-atlas)')
from (values
  ('making-characters-people-care-about', 3),
  ('goals-conflict-and-stakes', 8),
  ('writing-villains', 8),
  ('keeping-a-character-consistent', 5),
  ('writing-dialogue', 7),
  ('point-of-view', 8),
  ('story-structure-in-three-parts', 8),
  ('endings-that-land', 2),
  ('how-to-start-a-story', 2),
  ('your-first-chapter', 2)
) as guides (slug, step_number)
cross join unnest(public.interface_language_codes()) as languages (code)
cross join lateral (
  select case when languages.code = 'ro' then 'Atlasul poveștii' else 'Story Atlas' end as name
) as plan;

/* ---------- 5. "Finding a story idea" leads to the prompts ---------- */

-- Step 8 is about prompts. The sentence goes at the end of its first paragraph, so the words that
-- change are the first empty line.
select pg_temp.publish_guide_step('finding-a-story-idea', added.language_code, 8, E'\n\n',
  ' ' || added.sentence || E'\n\n')
from (values
  ('en', 'There is one waiting on the [writing prompts](/prompts) page, and you can read it without an account.'),
  ('ro', 'Te așteaptă una la [Teme de scris](/prompts) și o poți citi fără cont.'),
  ('sv', 'Det väntar en bland [skrivövningarna](/prompts), och du kan läsa den utan konto.'),
  ('nb', 'Det venter en blant [skriveøvelsene](/prompts), og du kan lese den uten konto.'),
  ('da', 'Der venter en blandt [skriveidéerne](/prompts), og du kan læse den uden en konto.'),
  ('de', 'Bei den [Schreibimpulsen](/prompts) wartet einer auf dich, und du kannst ihn ohne Konto lesen.'),
  ('fr', 'Il y en a une qui t’attend parmi les [idées d’écriture](/prompts), et tu peux la lire sans compte.'),
  ('es', 'Hay una esperándote en [Ideas para escribir](/prompts), y puedes leerla sin tener cuenta.'),
  ('it', 'Ce n’è uno che ti aspetta tra gli [spunti di scrittura](/prompts), e puoi leggerlo senza account.'),
  ('pt', 'Há uma esperando por você em [Ideias para escrever](/prompts), e dá para ler sem ter conta.')
) as added (language_code, sentence);

drop function pg_temp.publish_guide_step(text, text, integer, text, text);
drop function pg_temp.live_texts(text, text, text);
drop function pg_temp.publish_changed_page(text, text, text, jsonb);

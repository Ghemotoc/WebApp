/*
 * Migration: the Oz page, its writing prompt and one guide use the book's full title (S1-E11-109;
 * epic S1-E11).
 *
 * Why: "The Wizard of Oz" is the name of the 1939 film. The full title, The Wonderful Wizard of Oz,
 * makes clear that we mean the book, which is free for everyone (LEGAL thread, 24 Dec 2026, 16:42 UTC).
 * What it does:
 * - the campaign page moves to /c/retell-the-wonderful-wizard-of-oz. Nobody has seen the old address,
 *   because the page shows from 4 January 2027, so the old one is simply not found. The campaign's
 *   prompt keeps its link: the database moves campaign_slug along (on update cascade);
 * - the English page and prompt use the full title and the book's own name, the Tin Woodman;
 * - the English guide "Story structure in three parts" uses the full title above the text too;
 * - in Romanian, German and French the page's link to a guide gets that guide's new title (S1-E18-17).
 * What it leaves alone: the other languages keep the usual title of the book, because their page names
 * L. Frank Baum and 1900. Anything that staff changed stays as they left it, with a warning in the log.
 * Running it again changes nothing. No table or rule changes.
 * Who reads the result: src/features/landing-pages/ (the page), src/features/hub/ (the prompt) and
 * published_guides() (the guide).
 */

/*
 * pg_temp.with_new_words: puts new words in the place of old ones, pair by pair.
 * A temporary function, gone at the end of this file.
 * Inputs: old_text and word_pairs, a list of [old words, new words]. Returns the text with the new
 * words. Words that aren't there are skipped.
 */
create function pg_temp.with_new_words(old_text text, word_pairs text[])
returns text
language plpgsql
as $$
declare
  word_pair text[];
  new_text text := old_text;
begin
  foreach word_pair slice 1 in array word_pairs loop
    new_text := replace(new_text, word_pair[1], word_pair[2]);
  end loop;
  return new_text;
end;
$$;

/* ---------- 1. The page: its address and its words ---------- */

do $$
declare
  oz_page public.landing_pages;
  new_content jsonb;
  content_problems text[];
begin
  select pages.* into oz_page from public.landing_pages as pages
  where pages.slug = 'retell-the-wizard-of-oz';
  -- Step 1: no page at the old address means that this file ran before.
  if oz_page.id is null then
    return;
  end if;
  -- Step 2: a page that staff changed or took down stays theirs, address included.
  if oz_page.user_id is not null or oz_page.archived_at is not null or (
    select count(*) <> 1 or bool_or(versions.user_id is not null)
    from public.landing_page_versions as versions where versions.page_id = oz_page.id) then
    raise warning 'Staff changed the page about Oz, so its address and words stay as they are.';
    return;
  end if;
  -- Step 3: the new words. No text in another language holds the English ones.
  select pg_temp.with_new_words(versions.content::text, array[
    ['for a Wizard of Oz retelling', 'for a new version of Oz'],
    ['Retell The Wizard of Oz', 'Retell The Wonderful Wizard of Oz'],
    ['where the Tin Man takes the shape', 'where the Tin Woodman takes the shape'],
    ['[Primul capitol în 5 pași](/guides/start/your-first-chapter)',
      '[Cum începi o poveste](/guides/start/how-to-start-a-story)'],
    ['[So beginnst du eine Geschichte]', '[Eine Geschichte anfangen]'],
    ['[Comment commencer une histoire]', '[Commencer une histoire]']])::jsonb
  into new_content
  from public.landing_page_versions as versions where versions.page_id = oz_page.id;
  -- Step 4: the same checks as Publish in the editor; nothing goes live with a problem.
  content_problems := public.landing_page_problems(oz_page.page_type, new_content);
  if cardinality(content_problems) > 0 then
    raise exception 'The page about Oz has problems: %', content_problems
      using errcode = 'check_violation';
  end if;
  -- Step 5: the version changes in place, because no visitor has read the old one yet.
  update public.landing_page_versions set content = new_content where page_id = oz_page.id;
  update public.landing_pages set slug = 'retell-the-wonderful-wizard-of-oz' where id = oz_page.id;
end;
$$;

/* ---------- 2. The campaign's prompt ---------- */

-- Only the words that the site loaded itself (S1-E11-104). A prompt that staff edited has their name
-- on it and stays.
update public.writing_prompts as prompts
set prompt_en = pg_temp.with_new_words(prompts.prompt_en, array[
  ['Reimagine The Wizard of Oz', 'Reimagine The Wonderful Wizard of Oz'],
  ['and the Tin Man took the shape', 'and the Tin Woodman took the shape']])
where prompts.prompt_kind = 'campaign' and prompts.deleted_at is null
  and prompts.updated_by_user_id is null
  and prompts.prompt_en like 'Reimagine The Wizard of Oz%';

/* ---------- 3. The guide "Story structure in three parts", in English ---------- */

-- A new version of the newest English text, from the same day. The version before it stays in the
-- history. A text that staff changed keeps their words, and a second run finds nothing to correct.
insert into public.cms_versions
  (content_kind, entry_key, market_code, language_code, content, status, show_from, published_at)
select newest.content_kind, newest.entry_key, newest.market_code, newest.language_code,
  pg_temp.with_new_words(newest.content::text, array[
    ['How The Wizard of Oz is built', 'How The Wonderful Wizard of Oz is built'],
    ['with The Wizard of Oz as an example', 'with The Wonderful Wizard of Oz as an example']])::jsonb,
  'published', greatest(newest.show_from, public.romania_today()), clock_timestamp()
from (
  select versions.*
  from public.cms_versions as versions
  where versions.content_kind = 'guide' and versions.entry_key = 'story-structure-in-three-parts'
    and versions.language_code = 'en' and versions.market_code is null
    and versions.status = 'published'
  order by versions.show_from desc, versions.published_at desc
  limit 1
) as newest
where newest.user_id is null and not newest.is_removal
  and strpos(newest.content::text, 'The Wizard of Oz') > 0;

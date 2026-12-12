-- CLASSICS-ALPHABET: each language keeps the letters of its own alphabet (Robert, 12 Dec 2026,
-- 10:46 UTC: "We should always use the characters from the individual alphabet").
--
-- Why: normalise_romanian_letters() turns ş and ţ (cedilla) into ș and ț (comma below), which is
-- right for Romanian (CLAUDE.md rule 4) but wrong for Turkish, Azerbaijani, Gagauz, Kurdish and
-- the other languages whose alphabets use the cedilla letters. The classics loader ran every title
-- and chapter through it, so about 50 Turkish and Azerbaijani classics no longer match their
-- sources word for word (Robert, 30 Nov 2026: a classic is an exact copy of its source).
--
-- What it changes:
--   uses_romanian_letters(language_code)   true for Romanian (ro, ron, rum, and the retired
--                                          Moldovan codes mo, mol) and for no language at all
--                                          (the interface opens in Romanian), false otherwise;
--   normalise_letters_for(text, language)  the Romanian swap only where uses_romanian_letters();
--   check_chapter_text_for_language(body, language)
--                                          the chapter check with the swap only for Romanian; the
--                                          one-argument check_chapter_text(body) stays exactly as
--                                          it is, so every writer's save works as before;
--   classic_upsert_story()                 a classic's title keeps its own alphabet's letters.
--                                          Copied from 20270205100232_translate1_02_classic_editions.sql;
--                                          only the clean_title line changed.
-- Who calls it: scripts/classics/load-classic.sql and scripts/classics/tag-classic.sql (the "Load
-- classics" workflow), and Staff › Classics through admin_save_classic_work().
-- What it calls next: normalise_romanian_letters(), has_html_tag() and has_unsafe_link().
-- Personal data: none. A writer's own story still gets the Romanian swap everywhere; making the
-- writing screens follow the story's language too is a follow-up for the website builder.

/* ---------- Which languages use the Romanian letters ---------- */

/**
 * uses_romanian_letters: whether text in a language should have ş/ţ turned into ș/ț.
 * Input: a language code (BCP 47 or ISO 639-3, as stories.language_code holds), or null.
 * Returns: true for Romanian (ro, ron, rum, mo, mol) and for null; false for any other language.
 * Errors: none. Where it fits: normalise_letters_for() and check_chapter_text_for_language().
 */
create or replace function public.uses_romanian_letters(language_code text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  -- No language means the Romanian default (the interface opens in Romanian, CLAUDE.md).
  select language_code is null or lower(language_code) in ('ro', 'ron', 'rum', 'mo', 'mol');
$$;

comment on function public.uses_romanian_letters(text) is
  'True for Romanian (and no language): ş/ţ become ș/ț; every other alphabet keeps its letters (CLASSICS-ALPHABET).';
grant execute on function public.uses_romanian_letters(text) to anon, authenticated;

/**
 * normalise_letters_for: the Romanian letter swap, only for Romanian text.
 * Inputs: the text, and its language code (null counts as Romanian).
 * Returns: the text with ş/ţ/Ş/Ţ as ș/ț/Ș/Ț for Romanian; the text unchanged (null as '') for
 *   any other language, so "Şeyh Bedreddin" stays Turkish.
 * Errors: none. Where it fits: classic titles and chapter titles (load-classic.sql,
 *   classic_upsert_story()), and check_chapter_text_for_language().
 */
create or replace function public.normalise_letters_for(input_text text, language_code text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when public.uses_romanian_letters(language_code) then public.normalise_romanian_letters(input_text)
    else coalesce(input_text, '')
  end;
$$;

comment on function public.normalise_letters_for(text, text) is
  'ş/ţ become ș/ț only in Romanian text; other languages keep their own alphabet (CLASSICS-ALPHABET, Robert, 12 Dec 2026).';
grant execute on function public.normalise_letters_for(text, text) to anon, authenticated;

/* ---------- The chapter check, in the chapter's language ---------- */

/**
 * check_chapter_text_for_language: check_chapter_text(body) for text in a known language.
 * What it does: the same three checks (length, no raw HTML, safe links only) with the same
 *   messages, but the Romanian letter swap runs only when the language is Romanian.
 * Inputs: the chapter text and its story's language code.
 * Returns: the text to store. Errors: check_violation, as check_chapter_text(body).
 * Where it fits: the classics loader (scripts/classics/load-classic.sql) calls it for every
 *   chapter; the writers' save functions still call the one-argument version.
 */
create or replace function public.check_chapter_text_for_language(body text, language_code text)
returns text
language plpgsql
stable
set search_path = ''
as $function$
declare
  clean_body text := public.normalise_letters_for(body, language_code);
  longest integer := coalesce((public.setting_value('chapter_max_characters'))::integer, 100000);
begin
  -- Step 1: the length limit (a setting; proposal 100,000 characters).
  if char_length(clean_body) > longest then
    raise exception 'A chapter can have at most % characters (S1-E3-02a).', longest using errcode = 'check_violation';
  end if;
  -- Step 2: no raw HTML (has_html_tag(): a "<" between numbers and escaped text are fine).
  if public.has_html_tag(clean_body) then
    raise exception 'HTML tags are not allowed in a chapter (CLAUDE.md rule 8).' using errcode = 'check_violation';
  end if;
  -- Step 3: link addresses may not be javascript:, data: or vbscript: (has_unsafe_link()).
  if public.has_unsafe_link(clean_body) then
    raise exception 'Only http, https and mailto links are allowed (CLAUDE.md rule 8).' using errcode = 'check_violation';
  end if;
  return clean_body;
end;
$function$;

comment on function public.check_chapter_text_for_language(text, text) is
  'Chapter text checks with the ş/ţ swap only for Romanian; used by the classics loader (CLASSICS-ALPHABET).';
-- Like the one-argument check: only the functions and scripts that save chapters call it.
revoke all on function public.check_chapter_text_for_language(text, text) from public, anon, authenticated;

/* ---------- A classic's title keeps its own letters ---------- */

/**
 * Creates or updates the story row of a classic (S1-E11-16, TRANSLATE-1d, CLASSICS-ALPHABET).
 * What it does: as before; the title gets the Romanian letter swap only when the work is in
 * Romanian, so a Turkish or Azerbaijani title keeps its ş and ţ. A new work whose details name
 * edition_of_story_id becomes an edition of that classic (the trigger stories_a_edition_rules
 * checks it). An existing story keeps its address (slug): only a new story gets one.
 * Inputs: the story's ID (null for a new one), the details, the category.
 * Returns: the story's ID. Errors: no_data_found (not_a_classic) when updating something else;
 * check_violation from the edition rules.
 * Where it fits: step 1 of admin_save_classic_work(), and the classics loader.
 */
create or replace function public.classic_upsert_story(target_story_id uuid, details jsonb, wanted_category_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  -- CLASSICS-ALPHABET: the swap only for Romanian (was normalise_romanian_letters() for every language).
  clean_title text := public.normalise_letters_for(btrim(coalesce(details ->> 'title', '')), details ->> 'language_code');
  saved_story_id uuid := target_story_id;
begin
  if saved_story_id is null then
    -- A new classic: owned by the classics account (owner ids never change), automatic cover.
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating,
      content_note, classic_author_id, completion_status, edition_of_story_id)
    values (public.classics_account_id(), public.story_slug_for(clean_title), clean_title,
      coalesce(details ->> 'blurb', ''), details ->> 'language_code', wanted_category_id,
      (details ->> 'rating')::public.story_rating, coalesce(details ->> 'content_note', ''),
      (details ->> 'author_id')::uuid, 'completed',
      nullif(details ->> 'edition_of_story_id', '')::uuid)
    returning id into saved_story_id;
    return saved_story_id;
  end if;
  update public.stories set title = clean_title, blurb = coalesce(details ->> 'blurb', ''),
    language_code = details ->> 'language_code', category_id = wanted_category_id,
    rating = (details ->> 'rating')::public.story_rating,
    content_note = coalesce(details ->> 'content_note', ''),
    classic_author_id = (details ->> 'author_id')::uuid
  where stories.id = saved_story_id and stories.deleted_at is null
    and exists (select 1 from public.classic_works where classic_works.story_id = stories.id);
  if not found then
    raise exception 'That isn''t a classic.' using errcode = 'no_data_found', hint = 'not_a_classic';
  end if;
  return saved_story_id;
end;
$$;

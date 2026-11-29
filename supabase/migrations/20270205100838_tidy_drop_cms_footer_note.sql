/*
 * Tidy-up (a parked follow-up of the design books bundle, Robert: "all of them"; NIGHT-2's
 * follow-up): the home page's "footer note" is no longer shown anywhere since the design footer
 * (NIGHT-2) took the site's line from the locale files, so staff no longer edit it.
 * - cms_home_page_problems(): as in LOOK-3, without the footer note's length check.
 * - cms_is_fully_translated(): as in LOCALISE-2, and it no longer asks a translation for the
 *   footer note. Without this, the first Romanian version saved without the note would count as
 *   unfinished against the English page that still has it, and visitors would get the whole
 *   English page (found by e2e/epic-s1-e11.spec.ts, journey 2).
 * Saved versions keep whatever note they had: they are history, and the app reads the page without
 * it (src/schemas/websiteContent.ts), so the note simply drops out the next time a version is saved.
 * Who calls it: cms_content_problems(), when staff save or publish a version of the home page.
 */

CREATE OR REPLACE FUNCTION "public"."cms_home_page_problems"("page" "jsonb") RETURNS "text"[]
    LANGUAGE "plpgsql" IMMUTABLE
    SET "search_path" TO ''
    AS $$
declare
  problems text[] := array[]::text[];
  headline text := coalesce(page ->> 'headlineFirst', '') || ' ' || coalesce(page ->> 'headlineSecond', '');
  rights_card jsonb := coalesce(page -> 'rightsCard', '{}'::jsonb);
  position integer;
begin
  -- Step 1: the hero (limits proposed in S1-E11-06: 50, 40 across both lines, 170, 20, 30).
  problems := problems || public.cms_text_problem(page ->> 'eyebrow', 'eyebrow', 50)
    || public.cms_text_problem(page ->> 'headlineFirst', 'headlineFirst', 40)
    || public.cms_text_problem(page ->> 'headlineSecond', 'headlineSecond', 40);
  if char_length(btrim(headline)) > 40 then problems := problems || 'headlineSecond:too_long'::text; end if;
  if position(coalesce(page ->> 'underlinedWord', '') in headline) = 0 or coalesce(page ->> 'underlinedWord', '') = '' then
    problems := problems || 'underlinedWord:not_in_headline'::text;
  end if;
  problems := problems || public.cms_text_problem(page ->> 'lede', 'lede', 170)
    || public.cms_text_problem(page ->> 'primaryButton', 'primaryButton', 20)
    || public.cms_text_problem(page ->> 'secondaryButton', 'secondaryButton', 20);
  -- Step 2: the three short points.
  for position in 0..2 loop
    problems := problems || public.cms_text_problem(page -> 'points' ->> position, 'points.' || position, 30);
  end loop;
  -- Step 3: the "Your rights" card (LOOK-2): all empty hides it, otherwise all three are needed.
  if btrim(coalesce(rights_card ->> 'eyebrow', '') || coalesce(rights_card ->> 'title', '')
       || coalesce(rights_card ->> 'body', '')) <> '' then
    problems := problems
      || public.cms_text_problem(rights_card ->> 'eyebrow', 'rightsCard.eyebrow', 30)
      || public.cms_text_problem(rights_card ->> 'title', 'rightsCard.title', 60)
      || public.cms_text_problem(rights_card ->> 'body', 'rightsCard.body', 60);
  end if;
  -- Step 4: why write here, four cards.
  problems := problems || public.cms_text_problem(page ->> 'whyHeading', 'whyHeading', 60);
  for position in 0..3 loop
    problems := problems
      || public.cms_text_problem(page -> 'whyCards' -> position ->> 'title', 'whyCards.' || position || '.title', 60)
      || public.cms_text_problem(page -> 'whyCards' -> position ->> 'body', 'whyCards.' || position || '.body', 260);
  end loop;
  -- Step 5: the safety block and the questions heading.
  problems := problems || public.cms_text_problem(page ->> 'safetyHeading', 'safetyHeading', 60);
  for position in 0..1 loop
    problems := problems || public.cms_text_problem(page -> 'safetyLines' ->> position, 'safetyLines.' || position, 200);
  end loop;
  problems := problems || public.cms_text_problem(page ->> 'questionsHeading', 'questionsHeading', 60);
  -- Step 6: the four bands (LOOK-3), each optional, in the page's order.
  problems := problems
    || public.cms_band_problems(page -> 'writeBand', 'writeBand', true)
    || public.cms_band_problems(page -> 'communityBand', 'communityBand', false)
    || public.cms_band_problems(page -> 'firstStoryBand', 'firstStoryBand', false)
    || public.cms_band_problems(page -> 'appsBand', 'appsBand', false);
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_home_page_problems(jsonb) is
  'Internal: the home page''s field checks (S1-E11-06), with the optional "Your rights" card (LOOK-2) and four bands (LOOK-3).';

/**
 * cms_is_fully_translated: whether a translation leaves nothing to the English page (LOCALISE-2,
 * unchanged except Step 3).
 *
 * @param translation - the translation's content (or one field of it); null when it is missing
 * @param english_page - the English content of the same entry (or the same field of it); null
 *   when there is none
 * @returns true when every text the English page has written is also written in the translation;
 *   the optional search fields ("search") and the retired footer note ("footerNote") are left out
 * Where it fits: website_content(), to decide between the translation and the whole English page.
 * Raises nothing, whatever shape either side has.
 */
create or replace function public.cms_is_fully_translated(translation jsonb, english_page jsonb)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
begin
  -- Step 1: nothing in English to compare with: nothing is missing.
  if english_page is null or english_page = 'null'::jsonb then return true; end if;
  -- Step 2: an English text asks for a text in the translation, unless the English one is empty.
  if jsonb_typeof(english_page) = 'string' then
    if btrim(english_page #>> '{}') = '' then return true; end if;
    return translation is not null
      and jsonb_typeof(translation) = 'string'
      and btrim(translation #>> '{}') <> '';
  end if;
  -- Step 3: an object is checked field by field. A translation of another shape has no fields.
  -- The search fields ("search", SEO-1b) are optional extras with defaults of their own, and the
  -- footer note ("footerNote") is no longer shown or edited (this tidy-up), though older English
  -- versions still carry it; neither holds a translation back.
  if jsonb_typeof(english_page) = 'object' then
    return not exists (
      select 1
      from jsonb_each(english_page) as fields (name, english_value)
      where fields.name not in ('search', 'footerNote')
        and not public.cms_is_fully_translated(
        case when jsonb_typeof(translation) = 'object' then translation -> fields.name end,
        fields.english_value)
    );
  end if;
  -- Step 4: a list is checked item by item, so a shorter translated list is not complete.
  if jsonb_typeof(english_page) = 'array' then
    return not exists (
      select 1
      from jsonb_array_elements(english_page) with ordinality as items (english_value, place)
      where not public.cms_is_fully_translated(
        case when jsonb_typeof(translation) = 'array' then translation -> (items.place - 1)::int end,
        items.english_value)
    );
  end if;
  -- Step 5: numbers and switches are settings, not words to translate.
  return true;
end;
$$;

comment on function public.cms_is_fully_translated(jsonb, jsonb) is
  'Internal: true when a translation has every text its English page has, leaving out the search fields and the retired footer note (LOCALISE-2, tidy-up).';
revoke execute on function public.cms_is_fully_translated(jsonb, jsonb) from public, anon, authenticated;

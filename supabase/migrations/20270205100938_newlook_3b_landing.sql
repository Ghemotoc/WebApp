/*
 * Migration: the landing page in the new look (NEWLOOK-3b, board A02 of the website new look,
 * approved by Robert on 4 Dec 2026, 19:39 UTC; his order of the page, canvas comment 4 Dec 2026,
 * 12:52 UTC).
 *
 * What it adds:
 *   cms_optional_group_problems()  the checks for one optional group of fields: every field empty
 *                                  hides the group, and once one field has words every field is
 *                                  needed, each within its limit
 *   cms_home_page_problems()       the home page's checks for the new look: the hero (the two
 *                                  headline lines may now share 60 characters, so the board's
 *                                  "Read and write stories / with readers who care." fits), the
 *                                  optional note under the buttons and facts line, the optional
 *                                  "Everything a story needs" tabs, "Start in 3 steps" and "Why
 *                                  readers and writers stay", and the questions heading. The
 *                                  parts the new landing no longer draws (the three short points,
 *                                  "Why write here", the safety lines, the "Your rights" card and
 *                                  the four LOOK-3 bands) are checked only when a page still holds
 *                                  them, so a new page never has to fill them in
 *   cms_is_fully_translated()      leaves those retired home page parts out too, so a translation
 *                                  made after this bundle is not held back by text nobody sees
 *   cms_versions                   version 1 of the shared home page (user_id null) gains the new
 *                                  parts in English and Romanian, where it doesn't have them yet;
 *                                  a version an admin saved is never touched
 *   landing_passage()              for anyone, visitors included: one short passage from the first
 *                                  chapter of a classic rated for all ages, with its title, author
 *                                  and chapter, for the passage panel beside the landing's title
 *
 * Who reads it: the landing page (src/features/website/components/landing/) and the staff Home
 * page editor (src/features/website/components/staff/HomePageEditor.tsx).
 * Rules it follows: website page text comes only from the CMS (CLAUDE.md rule 4; decided
 * 17 Oct 2026, 19:14), with {{productName}} for the product's name (names are settings). The
 * passage panel shows only classics rated for all ages that every country may read, because a
 * visitor's age and country are unknown (rule 18; MARKETS-2). The Romanian copy is a first draft
 * for Robert to read (Definition of Done).
 */

/* ---------- 1. The checks ---------- */

/**
 * cms_optional_group_problems: the checks for one optional group of CMS fields. Internal.
 * Inputs: field_values, the group's texts; field_names, their names in the content
 *   ("steps.items.0.title"); longest, each one's limit, in the same order.
 * Returns: the problems, 'field:problem', in the given order; none when every text is empty.
 * Errors: none. Where it fits: cms_home_page_problems().
 */
create or replace function public.cms_optional_group_problems(
  field_values text[], field_names text[], longest integer[])
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := array[]::text[];
  position integer;
begin
  -- Step 1: an empty group (every field blank) is hidden on the page, so nothing is needed.
  if btrim(coalesce(array_to_string(field_values, ''), '')) = '' then return problems; end if;
  -- Step 2: once one field has words, every field is needed, so a block never shows half written.
  for position in 1..coalesce(array_length(field_names, 1), 0) loop
    problems := problems || public.cms_text_problem(field_values[position], field_names[position], longest[position]);
  end loop;
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_optional_group_problems(text[], text[], integer[]) is
  'Internal: the checks for one optional group of CMS fields: all empty hides it, otherwise every field within its limit (NEWLOOK-3b).';
revoke execute on function public.cms_optional_group_problems(text[], text[], integer[]) from public, anon, authenticated;

/**
 * cms_landing_parts_problems: the checks for "Everything a story needs" (board A02). Internal.
 * Inputs: parts, the storyParts object. Returns: the problems, in the editor's order.
 * Errors: none. Where it fits: cms_home_page_problems().
 */
create or replace function public.cms_landing_parts_problems(parts jsonb)
returns text[]
language sql
immutable
set search_path = ''
as $$
  -- One group: the heading, the line under it and the four parts, each with its tab, heading,
  -- text and link; Write adds the editor's button, Together a note and its answer, Classes a
  -- figure and its words.
  select public.cms_optional_group_problems(
    array[parts ->> 'heading', parts ->> 'lede',
      parts #>> '{write,tab}', parts #>> '{write,heading}', parts #>> '{write,body}', parts #>> '{write,link}', parts #>> '{write,button}',
      parts #>> '{read,tab}', parts #>> '{read,heading}', parts #>> '{read,body}', parts #>> '{read,link}',
      parts #>> '{together,tab}', parts #>> '{together,heading}', parts #>> '{together,body}', parts #>> '{together,link}',
      parts #>> '{together,note}', parts #>> '{together,answer}',
      parts #>> '{classes,tab}', parts #>> '{classes,heading}', parts #>> '{classes,body}', parts #>> '{classes,link}',
      parts #>> '{classes,figure}', parts #>> '{classes,figureLabel}'],
    array['storyParts.heading', 'storyParts.lede',
      'storyParts.write.tab', 'storyParts.write.heading', 'storyParts.write.body', 'storyParts.write.link', 'storyParts.write.button',
      'storyParts.read.tab', 'storyParts.read.heading', 'storyParts.read.body', 'storyParts.read.link',
      'storyParts.together.tab', 'storyParts.together.heading', 'storyParts.together.body', 'storyParts.together.link',
      'storyParts.together.note', 'storyParts.together.answer',
      'storyParts.classes.tab', 'storyParts.classes.heading', 'storyParts.classes.body', 'storyParts.classes.link',
      'storyParts.classes.figure', 'storyParts.classes.figureLabel'],
    array[60, 160, 20, 60, 260, 30, 30, 20, 60, 260, 30, 20, 60, 260, 30, 120, 120, 20, 60, 260, 30, 6, 60]);
$$;

comment on function public.cms_landing_parts_problems(jsonb) is
  'Internal: the checks for the landing''s "Everything a story needs" tabs (NEWLOOK-3b).';
revoke execute on function public.cms_landing_parts_problems(jsonb) from public, anon, authenticated;

/**
 * cms_landing_lists_problems: the checks for "Start in 3 steps" and "Why readers and writers
 * stay" (board A02). Internal.
 * Inputs: page, the home page content. Returns: the problems, in the editor's order.
 * Errors: none. Where it fits: cms_home_page_problems().
 */
create or replace function public.cms_landing_lists_problems(page jsonb)
returns text[]
language sql
immutable
set search_path = ''
as $$
  select
    -- Start in 3 steps: a heading, three steps with a title and a line each, and the button.
    public.cms_optional_group_problems(
      array[page #>> '{steps,heading}',
        page #>> '{steps,items,0,title}', page #>> '{steps,items,0,body}',
        page #>> '{steps,items,1,title}', page #>> '{steps,items,1,body}',
        page #>> '{steps,items,2,title}', page #>> '{steps,items,2,body}',
        page #>> '{steps,button}'],
      array['steps.heading', 'steps.items.0.title', 'steps.items.0.body', 'steps.items.1.title',
        'steps.items.1.body', 'steps.items.2.title', 'steps.items.2.body', 'steps.button'],
      array[60, 60, 200, 60, 200, 60, 200, 30])
    -- Why readers and writers stay: a heading, three cards with a title, a line and a link, and
    -- the note and answer drawn on the middle card.
    || public.cms_optional_group_problems(
      array[page #>> '{stay,heading}',
        page #>> '{stay,cards,0,title}', page #>> '{stay,cards,0,body}', page #>> '{stay,cards,0,link}',
        page #>> '{stay,cards,1,title}', page #>> '{stay,cards,1,body}', page #>> '{stay,cards,1,link}',
        page #>> '{stay,cards,2,title}', page #>> '{stay,cards,2,body}', page #>> '{stay,cards,2,link}',
        page #>> '{stay,note}', page #>> '{stay,answer}'],
      array['stay.heading', 'stay.cards.0.title', 'stay.cards.0.body', 'stay.cards.0.link',
        'stay.cards.1.title', 'stay.cards.1.body', 'stay.cards.1.link', 'stay.cards.2.title',
        'stay.cards.2.body', 'stay.cards.2.link', 'stay.note', 'stay.answer'],
      array[60, 60, 200, 30, 60, 200, 30, 60, 200, 30, 120, 120]);
$$;

comment on function public.cms_landing_lists_problems(jsonb) is
  'Internal: the checks for the landing''s "Start in 3 steps" and "Why readers and writers stay" (NEWLOOK-3b).';
revoke execute on function public.cms_landing_lists_problems(jsonb) from public, anon, authenticated;

/**
 * cms_home_retired_problems: the limits of the parts the new landing no longer draws, checked
 * only while a page still holds them (versions saved before NEWLOOK-3b). Internal.
 * Inputs: page, the content. Returns: the problems. Errors: none.
 * Where it fits: cms_home_page_problems().
 */
create or replace function public.cms_home_retired_problems(page jsonb)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := array[]::text[];
  rights_card jsonb := coalesce(page -> 'rightsCard', '{}'::jsonb);
  position integer;
begin
  -- Step 1: the three short points, the "Why write here" cards and the safety lines, only when
  -- the page has them, with the limits they always had.
  if page ? 'points' then
    for position in 0..2 loop
      if char_length(coalesce(page -> 'points' ->> position, '')) > 30 then
        problems := problems || ('points.' || position || ':too_long');
      end if;
    end loop;
  end if;
  if char_length(coalesce(page ->> 'whyHeading', '')) > 60 then problems := problems || 'whyHeading:too_long'::text; end if;
  if page ? 'whyCards' then
    for position in 0..3 loop
      if char_length(coalesce(page -> 'whyCards' -> position ->> 'title', '')) > 60 then
        problems := problems || ('whyCards.' || position || '.title:too_long');
      end if;
      if char_length(coalesce(page -> 'whyCards' -> position ->> 'body', '')) > 260 then
        problems := problems || ('whyCards.' || position || '.body:too_long');
      end if;
    end loop;
  end if;
  -- Step 2: the "Your rights" card (LOOK-2): all empty hides it, otherwise all three are needed.
  if btrim(coalesce(rights_card ->> 'eyebrow', '') || coalesce(rights_card ->> 'title', '')
       || coalesce(rights_card ->> 'body', '')) <> '' then
    problems := problems
      || public.cms_text_problem(rights_card ->> 'eyebrow', 'rightsCard.eyebrow', 30)
      || public.cms_text_problem(rights_card ->> 'title', 'rightsCard.title', 60)
      || public.cms_text_problem(rights_card ->> 'body', 'rightsCard.body', 60);
  end if;
  -- Step 3: the four bands (LOOK-3), each optional.
  problems := problems
    || public.cms_band_problems(page -> 'writeBand', 'writeBand', true)
    || public.cms_band_problems(page -> 'communityBand', 'communityBand', false)
    || public.cms_band_problems(page -> 'firstStoryBand', 'firstStoryBand', false)
    || public.cms_band_problems(page -> 'appsBand', 'appsBand', false);
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_home_retired_problems(jsonb) is
  'Internal: the limits of the home page parts the new landing no longer draws, while a page still holds them (NEWLOOK-3b).';
revoke execute on function public.cms_home_retired_problems(jsonb) from public, anon, authenticated;

/**
 * cms_home_page_problems: the home page's field checks (S1-E11-06 criterion 5), for the landing
 * in the new look (NEWLOOK-3b, board A02). Internal.
 * Inputs: page, the content. Returns: the problems, 'field:problem', in the editor's order.
 * Errors: none. Where it fits: cms_content_problems() → admin_publish_cms_version().
 */
create or replace function public.cms_home_page_problems(page jsonb)
returns text[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  problems text[] := array[]::text[];
  headline text := coalesce(page ->> 'headlineFirst', '') || ' ' || coalesce(page ->> 'headlineSecond', '');
begin
  -- Step 1: the hero. The two headline lines share 60 characters since the new look (the board's
  -- headline has 45); the word once underlined is no longer checked, since nothing draws it.
  problems := problems || public.cms_text_problem(page ->> 'eyebrow', 'eyebrow', 50)
    || public.cms_text_problem(page ->> 'headlineFirst', 'headlineFirst', 60)
    || public.cms_text_problem(page ->> 'headlineSecond', 'headlineSecond', 60);
  if char_length(btrim(headline)) > 60 then problems := problems || 'headlineSecond:too_long'::text; end if;
  problems := problems || public.cms_text_problem(page ->> 'lede', 'lede', 170)
    || public.cms_text_problem(page ->> 'primaryButton', 'primaryButton', 20)
    || public.cms_text_problem(page ->> 'secondaryButton', 'secondaryButton', 20);
  -- Step 2: the note under the buttons and the facts line, each optional.
  if char_length(coalesce(page ->> 'heroNote', '')) > 160 then problems := problems || 'heroNote:too_long'::text; end if;
  if char_length(coalesce(page ->> 'factsLine', '')) > 160 then problems := problems || 'factsLine:too_long'::text; end if;
  -- Step 3: the optional blocks, in the page's order.
  problems := problems
    || public.cms_landing_parts_problems(coalesce(page -> 'storyParts', '{}'::jsonb))
    || public.cms_landing_lists_problems(page);
  -- Step 4: the questions heading.
  problems := problems || public.cms_text_problem(page ->> 'questionsHeading', 'questionsHeading', 60);
  -- Step 5: the parts the new landing no longer draws, while a page still holds them.
  problems := problems || public.cms_home_retired_problems(page);
  return array_remove(problems, null);
end;
$$;

comment on function public.cms_home_page_problems(jsonb) is
  'Internal: the home page''s field checks (S1-E11-06) for the landing in the new look: the hero, the optional note and facts line, the tabs, three steps and why people stay (NEWLOOK-3b).';
revoke execute on function public.cms_home_page_problems(jsonb) from public, anon, authenticated;

/**
 * cms_is_fully_translated: true when a translation has every text its English page has
 * (LOCALISE-2). Internal. It leaves out the search fields (SEO-1b), the retired footer note, and,
 * on a home page, the parts the new landing no longer draws (NEWLOOK-3b), so text nobody sees
 * never holds a translation back.
 * Inputs: translation, the translated content; english_page, the English content.
 * Returns: true or false. Errors: none. Where it fits: website_content() and the editor.
 */
create or replace function public.cms_is_fully_translated(translation jsonb, english_page jsonb)
returns boolean
language plpgsql
immutable
set search_path = ''
as $$
declare
  -- The home page's retired parts, left out only on a page that is a home page (it has a
  -- headline), so a field of the same name on another kind of page still counts.
  retired_home_parts constant text[] := array['points', 'rightsCard', 'whyHeading', 'whyCards',
    'safetyHeading', 'safetyLines', 'writeBand', 'communityBand', 'firstStoryBand', 'appsBand',
    'underlinedWord'];
  is_home_page boolean := jsonb_typeof(english_page) = 'object' and english_page ? 'headlineFirst';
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
  -- The search fields ("search", SEO-1b) are optional extras with defaults of their own, the
  -- footer note ("footerNote") is no longer shown or edited, and a home page's retired parts
  -- (NEWLOOK-3b) are not drawn; none of them holds a translation back.
  if jsonb_typeof(english_page) = 'object' then
    return not exists (
      select 1
      from jsonb_each(english_page) as fields (name, english_value)
      where fields.name not in ('search', 'footerNote')
        and not (is_home_page and fields.name = any(retired_home_parts))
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
  'Internal: true when a translation has every text its English page has, leaving out the search fields, the retired footer note and a home page''s retired parts (LOCALISE-2, tidy-up, NEWLOOK-3b).';

/* ---------- 2. The copy on version 1 ---------- */

-- Only version 1 (no admin, user_id null), and only where the new parts are missing, so running
-- the migration on a database where staff already wrote their own changes nothing. The hero's
-- words stay as they are: the board's new headline is one edit in Website › Home page.
update public.cms_versions
set content = content || jsonb_build_object(
  'heroNote', 'No card needed. 18 or over for now, from 13 once the age check is ready.',
  'factsLine', 'Free classics · chapter 1 opens without signing in · no ads based on what you read',
  'storyParts', jsonb_build_object(
    'heading', 'Everything a story needs, in one place',
    'lede', 'Press a part of {{productName}} to see what it does.',
    'write', jsonb_build_object(
      'tab', 'Write',
      'heading', 'Write in a calm editor',
      'body', 'The editor beside this is the real one, made smaller. Chapters save as you type. Publish one at a time and keep a draft private.',
      'link', 'Explore writing',
      'button', 'Keep it: join free'),
    'read', jsonb_build_object(
      'tab', 'Read',
      'heading', 'Read for free, chapter by chapter',
      'body', 'New writers and free classics. Chapter 1 opens without signing in.',
      'link', 'Start reading'),
    'together', jsonb_build_object(
      'tab', 'Together',
      'heading', 'Talk about the line that moved you',
      'body', 'Notes sit beside the paragraph they are about. Writers answer in their own colour, and every note can be reported.',
      'link', 'See Together',
      'note', 'I gasped. Who is the forty-first?',
      'answer', 'Keep counting. Friday.'),
    'classes', jsonb_build_object(
      'tab', 'Classes',
      'heading', 'A private space for each class',
      'body', 'Teachers set assignments and competitions and give certificates. Pupils stay private, and class spaces never show adverts.',
      'link', 'For teachers',
      'figure', '10',
      'figureLabel', 'class points to give each week')),
  'steps', jsonb_build_object(
    'heading', 'Start in 3 steps',
    'items', jsonb_build_array(
      jsonb_build_object('title', 'Join free',
        'body', 'With Google, Apple or an email address. 18 or over for now, from 13 once the age check is ready.'),
      jsonb_build_object('title', 'Pick what to love',
        'body', 'A few genres and languages, so the first page fits.'),
      jsonb_build_object('title', 'Read or write chapter one',
        'body', 'Open a story, or start one and keep it private until it is ready.')),
    'button', 'Join free'),
  'stay', jsonb_build_object(
    'heading', 'Why readers and writers stay',
    'cards', jsonb_build_array(
      jsonb_build_object('title', 'Classics, free and complete',
        'body', 'The books met at school, and the stories read aloud at bedtime, waiting to be read again.',
        'link', 'Explore classics'),
      jsonb_build_object('title', 'Kind notes, by the paragraph',
        'body', 'Readers leave a note on the exact line that moved them. Writers decide who can comment.',
        'link', 'How notes work'),
      jsonb_build_object('title', 'Made for classes',
        'body', 'Teachers open a private class space, set a competition and give certificates. Pupils stay private.',
        'link', 'For teachers')),
    'note', 'This line made me stop.',
    'answer', 'Thank you! It was the hardest one to write.'))
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'en'
  and user_id is null and not content ? 'storyParts';

update public.cms_versions
set content = content || jsonb_build_object(
  'heroNote', 'Nu ai nevoie de card. Deocamdată de la 18 ani, de la 13 ani când verificarea vârstei e gata.',
  'factsLine', 'Clasici gratuiți · capitolul 1 se deschide fără cont · nicio reclamă după ce citești',
  'storyParts', jsonb_build_object(
    'heading', 'Tot ce îi trebuie unei povești, într-un singur loc',
    'lede', 'Apasă pe o parte din {{productName}} ca să vezi ce face.',
    'write', jsonb_build_object(
      'tab', 'Scrie',
      'heading', 'Scrie într-un editor liniștit',
      'body', 'Editorul de alături e cel adevărat, doar mai mic. Capitolele se salvează pe măsură ce scrii. Publici câte unul și păstrezi o ciornă privată.',
      'link', 'Descoperă scrisul',
      'button', 'Păstrează: cont gratuit'),
    'read', jsonb_build_object(
      'tab', 'Citește',
      'heading', 'Citește gratuit, capitol cu capitol',
      'body', 'Scriitori noi și clasici gratuiți. Capitolul 1 se deschide fără cont.',
      'link', 'Începe să citești'),
    'together', jsonb_build_object(
      'tab', 'Împreună',
      'heading', 'Vorbește despre rândul care te-a mișcat',
      'body', 'Notițele stau lângă paragraful despre care sunt. Scriitorii răspund în culoarea lor și orice notiță poate fi raportată.',
      'link', 'Vezi Împreună',
      'note', 'Am rămas fără aer. Cine e al patruzeci și unulea?',
      'answer', 'Numără mai departe. Vineri.'),
    'classes', jsonb_build_object(
      'tab', 'Clase',
      'heading', 'Un spațiu privat pentru fiecare clasă',
      'body', 'Profesorii dau teme și concursuri și oferă diplome. Elevii rămân privați, iar spațiile claselor nu au reclame.',
      'link', 'Pentru profesori',
      'figure', '10',
      'figureLabel', 'puncte de clasă de dat în fiecare săptămână')),
  'steps', jsonb_build_object(
    'heading', 'Începe în 3 pași',
    'items', jsonb_build_array(
      jsonb_build_object('title', 'Creează cont gratuit',
        'body', 'Cu Google, Apple sau o adresă de email. Deocamdată de la 18 ani, de la 13 ani când verificarea vârstei e gata.'),
      jsonb_build_object('title', 'Alege ce îți place',
        'body', 'Câteva genuri și limbi, ca prima pagină să ți se potrivească.'),
      jsonb_build_object('title', 'Citește sau scrie primul capitol',
        'body', 'Deschide o poveste sau începe una și păstreaz-o privată până e gata.')),
    'button', 'Creează cont gratuit'),
  'stay', jsonb_build_object(
    'heading', 'De ce rămân cititorii și scriitorii',
    'cards', jsonb_build_array(
      jsonb_build_object('title', 'Clasici, gratuiți și compleți',
        'body', 'Cărțile întâlnite la școală și poveștile citite seara, la culcare, așteaptă să fie citite din nou.',
        'link', 'Descoperă clasicii'),
      jsonb_build_object('title', 'Notițe blânde, pe paragraf',
        'body', 'Cititorii lasă o notiță exact pe rândul care i-a mișcat. Scriitorii hotărăsc cine poate comenta.',
        'link', 'Cum merg notițele'),
      jsonb_build_object('title', 'Făcut pentru clase',
        'body', 'Profesorii deschid un spațiu privat pentru clasă, dau un concurs și oferă diplome. Elevii rămân privați.',
        'link', 'Pentru profesori')),
    'note', 'Rândul ăsta m-a oprit în loc.',
    'answer', 'Mulțumesc! A fost cel mai greu de scris.'))
where content_kind = 'home_page' and entry_key = 'home' and language_code = 'ro'
  and user_id is null and not content ? 'storyParts';

/* ---------- 3. The passage beside the title ---------- */

/**
 * landing_paragraphs: the paragraphs of a chapter's text that read well on their own as a short
 * passage: 12 to 60 words, plain prose (no heading, list, quote, table, picture or link), with
 * the Markdown stars and underscores taken out. Internal.
 * Inputs: chapter_body, the chapter's published text (the Markdown subset, rule 8).
 * Returns: one row per paragraph, in the chapter's order, with its place (1, 2, …).
 * Errors: none. Where it fits: landing_passage().
 */
create or replace function public.landing_paragraphs(chapter_body text)
returns table (place bigint, passage text)
language sql
immutable
set search_path = ''
as $$
  select pieces.place, btrim(regexp_replace(regexp_replace(pieces.piece, '[*_]+', '', 'g'), '\s+', ' ', 'g'))
  from regexp_split_to_table(coalesce(chapter_body, ''), '\n\s*\n') with ordinality as pieces (piece, place)
  -- Step 1: plain prose only: no Markdown block that starts with a sign, and no link or picture.
  where btrim(pieces.piece) !~ '^[#>|!\[\-*+0-9]'
    and pieces.piece !~ '\]\('
    -- Step 2: long enough to say something, short enough to read in a breath.
    and array_length(regexp_split_to_array(btrim(pieces.piece), '\s+'), 1) between 12 and 60;
$$;

comment on function public.landing_paragraphs(text) is
  'Internal: the paragraphs of a chapter that read well alone, 12 to 60 words of plain prose (NEWLOOK-3b).';
revoke execute on function public.landing_paragraphs(text) from public, anon, authenticated;

/**
 * landing_passage: one short passage for the landing's passage panel (board A02), for anyone,
 * visitors included. It comes from the first chapter of a classic in the wanted language (English
 * when that language has none), rated for all ages, readable in every country, not hidden or
 * removed by staff. A different classic from the one named in skip_slug, so "Another passage"
 * moves on.
 * Inputs: wanted_language, the interface language ('ro', 'en', …); skip_slug, the story shown
 *   now, or null.
 * Returns: { passage, story_slug, story_title, author, chapter_code, chapter_title }, or null
 *   when no classic fits (the panel then stays away).
 * Errors: none. Where it fits: src/features/website/api/landingPassage.ts.
 */
create or replace function public.landing_passage(wanted_language text default 'en', skip_slug text default null)
returns jsonb
language sql
volatile
security definer
set search_path = ''
as $$
  with candidates as (
    -- Step 1: up to 30 classics in random order, the wanted language first, then English.
    select stories.id, stories.slug, stories.title, authors.name as author,
      (stories.language_code = wanted_language) as is_wanted
    from public.stories
    join public.classic_authors as authors on authors.id = stories.classic_author_id
    where stories.deleted_at is null and stories.visibility = 'public'
      and stories.first_published_at is not null and stories.rating = 'all_ages'
      and stories.title_hidden_at is null and not stories.class_only and not stories.is_app_only
      and cardinality(stories.hidden_in_countries) = 0
      and stories.language_code in (wanted_language, 'en')
      and stories.slug is distinct from skip_slug
      and not public.is_moderated_away('story', stories.id)
    order by (stories.language_code = wanted_language) desc, random()
    limit 30
  )
  -- Step 2: the first classic whose first published chapter has a paragraph that reads alone;
  -- one of that chapter's first ten such paragraphs, at random.
  select jsonb_build_object(
      'passage', picked.passage,
      'story_slug', candidates.slug,
      'story_title', candidates.title,
      'author', candidates.author,
      'chapter_code', first_chapter.code,
      'chapter_title', coalesce(first_chapter.published_title, ''))
  from candidates
  cross join lateral (
    select chapters.id, chapters.code, chapters.published_title, chapters.published_body
    from public.chapters
    where chapters.story_id = candidates.id and chapters.status = 'published'
      and chapters.deleted_at is null
      and not public.is_moderated_away('chapter', chapters.id)
    order by chapters.position
    limit 1
  ) as first_chapter
  cross join lateral (
    select paragraphs.passage
    from (select * from public.landing_paragraphs(first_chapter.published_body) limit 10) as paragraphs
    order by random()
    limit 1
  ) as picked
  order by candidates.is_wanted desc
  limit 1;
$$;

comment on function public.landing_passage(text, text) is
  'The landing''s passage panel for anyone: a short passage from the first chapter of an all-ages classic every country may read, with its title, author and chapter (NEWLOOK-3b, board A02).';
revoke execute on function public.landing_passage(text, text) from public;
grant execute on function public.landing_passage(text, text) to anon, authenticated;

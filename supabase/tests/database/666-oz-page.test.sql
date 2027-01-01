-- Database test: the page about retelling The Wizard of Oz (S1-E11-101), with
-- the book's full title (S1-E11-109) and a link to the prompts (S1-E21-04).
-- What it proves: the page waits for 1 January 2027 (S1-E11-111), passes Publish, is a campaign page in the plum
-- theme and has every text in every language of the site; Prompt picks is off; and the page, its
-- prompt and the guide on story structure name the book, never the film alone.
-- Test data: the migration's own rows, only read.
begin;

create extension if not exists pgtap with schema extensions;

select plan(14);

/* ---------- 1. The page ---------- */

create temporary table oz_page on commit drop as
  select pages.id, pages.page_type, live.content, live.status,
    (select min(versions.show_from) from public.landing_page_versions as versions
     where versions.page_id = pages.id) as show_from
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = 'retell-the-wonderful-wizard-of-oz';

select is((select row(page_type, status, show_from, content ->> 'theme')::text from oz_page),
  row('campaign', 'published', date '2027-01-01', 'plum')::text,
  'the page is a published campaign page in plum that shows from 1 January 2027');
select is((select public.landing_page_problems(page_type, content) from oz_page), '{}'::text[],
  'it passes Publish in the editor');
select is((select array_agg(blocks.block ->> 'kind' order by blocks.place)
           from oz_page, jsonb_array_elements(content -> 'blocks') with ordinality as blocks (block, place)
           where blocks.block ->> 'kind' <> 'featured'),
  array['hero', 'cards', 'text', 'steps', 'closing'],
  'its blocks are in the order of the layout for prompt pages');
-- One empty Romanian text would show visitors the whole page in English (LOCALISE-2).
select is((select count(*)::integer from oz_page, jsonb_array_elements(content -> 'blocks') as blocks (block)
           cross join lateral jsonb_each_text(blocks.block -> 'en') as english (field, words)
           where btrim(coalesce(blocks.block -> 'ro' ->> english.field, '')) = ''), 0,
  'every English text has a Romanian one');
select is((select array_agg(languages.code || ': ' || missing.words::text)
           from oz_page, unnest(array['sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']) as languages (code),
             lateral (select to_jsonb(public.landing_missing_words(content, languages.code)) as words) as missing
           where missing.words not in ('[]'::jsonb, 'null'::jsonb)), null,
  'and it has every text in the eight languages after them (S1-E18-21)');
select is((select content #>> '{blocks,0,link}' from oz_page), '/hub',
  'its main button, which the steps and the last band repeat, leads to the Writers'' hub');

/* ---------- 2. No promise that nobody keeps yet ---------- */

select is((select is_enabled from public.feature_flags where key = 'prompt_picks'), false,
  'Prompt picks is off, so the hub does not say that three stories are chosen');

/* ---------- 3. The book's title, not the film's (S1-E11-109) ---------- */

select is((select count(*)::integer from public.landing_pages where slug = 'retell-the-wizard-of-oz'), 0,
  'the first address, which nobody saw, is gone');
select is((select array[content::text like '%The Wizard of Oz%', content::text like '%a Wizard of Oz%',
             content::text like '%where the Tin Woodman takes the shape%'] from oz_page),
  array[false, false, true], 'the page has the full title and the Tin Woodman in English');
select is((select array_agg(languages.code)
           from oz_page, unnest(public.interface_language_codes()) as languages (code)
           where not exists (
             select 1 from jsonb_array_elements(content -> 'blocks') as blocks (block)
             where blocks.block -> languages.code ->> 'body' like '%L. Frank Baum%1900%')), null,
  'every language names L. Frank Baum and 1900, so the usual title is clearly the book');
select is((select row(campaign_slug, prompt_en like 'Reimagine The Wonderful Wizard of Oz in%Tin Woodman%')::text
           from public.writing_prompts where prompt_kind = 'campaign' and starts_on = date '2027-01-01'),
  row('retell-the-wonderful-wizard-of-oz', true)::text,
  'the campaign prompt has the full title too, and its link follows the page');
select is((select array[versions.content::text like '%The Wizard of Oz%',
             versions.content ->> 'subtitle' like 'How The Wonderful Wizard of Oz is built%']
           from public.cms_versions as versions
           where versions.content_kind = 'guide' and versions.language_code = 'en'
             and versions.entry_key = 'story-structure-in-three-parts' and versions.status = 'published'
           order by versions.show_from desc, versions.published_at desc limit 1),
  array[false, true], 'the newest English guide on story structure has the full title everywhere');

/* ---------- 4. The way on to the prompts (S1-E21-04) ---------- */

select is((select array_agg(languages.code)
           from oz_page, unnest(public.interface_language_codes()) as languages (code)
           where not exists (
             select 1 from jsonb_array_elements(content -> 'blocks') as blocks (block)
             where regexp_count(blocks.block -> languages.code ->> 'body', '\]\(/prompts\)') = 1)), null,
  'in every language one sentence leads to the prompts');
select is((select count(*)::integer from oz_page, jsonb_array_elements(content -> 'blocks') as blocks (block)
           where blocks.block -> 'en' ->> 'body' like '%(/guides/start/how-to-start-a-story)%(/prompts)%'), 1,
  'after the link to the guide, which is still there');

select * from finish();
rollback;

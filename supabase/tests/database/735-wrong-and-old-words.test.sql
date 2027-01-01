-- Database tests for the corrected lines in Help, on Together and in the home page's stored text
-- (S1-E21-02; migration s1_e21_02_wrong_and_old_words). What it proves: the new lines are live in
-- ten languages, the old ones are gone and the rest of each page stays. Personas: none. Test data:
-- none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

-- The text of one Help page, as visitors read it today.
create function pg_temp.help_body(page_key text, page_language text)
returns text language sql as $$
  select live.content ->> 'body' from public.cms_live_versions('help_page') as live
  where live.entry_key = page_key and live.language_code = page_language;
$$;

-- The answer to "Who moderates?" on the Together page, the last question of its list.
create function pg_temp.moderation_answer(page_language text)
returns text language sql as $$
  select blocks.block -> page_language -> 'items' -> -1 ->> 'answer'
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
  where pages.slug = 'together' and blocks.block ->> 'kind' = 'questions';
$$;

-- Help: the three pages.
select ok(pg_temp.help_body('how-to-change-username-and-avatar', 'en') like '%People find you by username. It has 3%',
  'the username page no longer says that members can be mentioned');
select ok(pg_temp.help_body('how-to-change-username-and-avatar', 'en') like '%press **Use initials**.%',
  'the username page names the avatar button as the page does, in the same new version');
select ok(pg_temp.help_body('how-to-change-username-and-avatar', 'de') like '%findet man dich.%**Initialen verwenden**.%',
  'the German page has both corrections too');
select is((select count(*) from public.cms_live_versions('help_page') as live
    where live.entry_key = 'how-to-covers-and-pictures' and live.content ->> 'body' ilike '%canva%'),
  0::bigint, 'no language of the covers page names Canva while it is off');
select ok(pg_temp.help_body('how-to-covers-and-pictures', 'en') like '%**Upload a picture**%',
  'the covers page keeps its other ways to make a cover');
select ok(pg_temp.help_body('how-to-story-atlas', 'en')
    like '%beside its chapters. Readers see nothing from it until you share a part with them.%',
  'the Story Atlas page says that a part can be shared');
select is((select count(*) from public.cms_live_versions('help_page') as live
    where live.entry_key = 'how-to-story-atlas' and live.content ->> 'body' ~ 'Only you see it\.|Doar tu îl vezi\.|Nur du siehst ihn\.|Solo lo ves tú\.'),
  0::bigint, 'the old first line of the Story Atlas page is gone');

-- Together.
select is(pg_temp.moderation_answer('en'),
  'Our team, and the moderators of each space. A person reads every report. No machine takes down what people write.',
  'Together says what no machine does, and keeps the rest of the answer');
select ok(pg_temp.moderation_answer('ro') like '%Niciun program nu șterge ce scriu oamenii.',
  'Together says the same in Romanian');
select is((select count(distinct pg_temp.moderation_answer(codes.code))
    from unnest(array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt']) as codes (code)
    where pg_temp.moderation_answer(codes.code) !~ 'filtr|filter'),
  10::bigint, 'the new sentence stands in ten languages');

-- The home page.
select is((select count(*) from public.cms_live_versions('home_page') as live
    where live.content ?| array['points', 'whyCards', 'safetyLines', 'writeBand', 'firstStoryBand', 'appsBand', 'footerNote']),
  0::bigint, 'the home page no longer sends the parts that no page draws');
select is((select count(*) from public.cms_live_versions('home_page') as live
    where cardinality(public.cms_home_page_problems(live.content)) > 0),
  0::bigint, 'the home page still passes the checks of the editor in every language');

select * from finish();
rollback;

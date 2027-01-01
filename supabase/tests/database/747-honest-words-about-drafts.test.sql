-- Database tests for the honest words about drafts (S1-E11-128; migration
-- s1_e11_128_honest_words_about_drafts). What it proves: Write, two Help pages and the statement of
-- reasons say who can see a draft, in all ten languages, and the other words stay.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(12);

-- The ten languages of the site.
create function pg_temp.site_languages() returns text[] language sql immutable as $$
  select array['en', 'ro', 'sv', 'nb', 'da', 'de', 'fr', 'es', 'it', 'pt'];
$$;

-- The cards on /c/write that visitors see today, in one language.
create function pg_temp.write_cards(language_code text) returns text language sql as $$
  select blocks.block -> language_code ->> 'cards'
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  cross join lateral jsonb_array_elements(live.content -> 'blocks') as blocks (block)
  where pages.slug = 'write' and blocks.block ->> 'id' = 'write-cards';
$$;

-- The text of one Help page that visitors read today, in one language.
create function pg_temp.help_text(page_key text, wanted_language text) returns text language sql as $$
  select live.content ->> 'body' from public.cms_live_versions('help_page') as live
  where live.entry_key = page_key and live.language_code = wanted_language;
$$;

/* ---------- Write ---------- */

select is(split_part(pg_temp.write_cards('en'), E'\n', 1),
  'Every story on one profile | Under one pen name. Other members can''t see a draft. | cover | The Salt Mine Choir | sky',
  'the card on Write says who can''t see a draft and keeps its other parts');
select is(
  (select count(*)::integer from unnest(pg_temp.site_languages()) as languages (code)
   where pg_temp.write_cards(code) ~ '(stay private|rămân private|är privata|er private|bleiben privat|restent privés|son privados|restano private|são privados)\.'),
  0, 'no language promises on Write that drafts are private');
select is(
  (select count(distinct array_length(string_to_array(pg_temp.write_cards(code), E'\n'), 1))::integer
   from unnest(pg_temp.site_languages()) as languages (code)),
  1, 'every language keeps the same number of cards');

/* ---------- Help ---------- */

select ok(strpos(pg_temp.help_text('getting-started', 'en'),
  E'\n3. Write chapter one. The draft saves as you type, and other members can''t see it until it''s published.\n') > 0,
  'Getting started has the new step three, still a step of the list');
select ok(pg_temp.help_text('how-to-start-a-story', 'en')
  like 'A story starts as a draft, and other members can''t see it until a chapter is published.%',
  'How to start a story opens with the new line');
select ok(pg_temp.help_text('how-to-story-atlas', 'en')
  like 'Story Atlas keeps each story''s plan beside its chapters. Readers see nothing from it until you share%',
  'the page about Story Atlas keeps its honest line from S1-E21-02');
select is(
  (select count(*)::integer from unnest(pg_temp.site_languages()) as languages (code)
   cross join unnest(array['getting-started', 'how-to-start-a-story']) as pages (page_key)
   where pg_temp.help_text(page_key, code)
     ~ '(other members|ceilalți membri|andra medlemmar|andre medlemmer|andere Mitglieder|autres membres|demás miembros|altri membri|outros membros)'
     or pg_temp.help_text(page_key, code)
     ~ '(Other members|Ceilalți membri|Andra medlemmar|Andre medlemmer|Andere Mitglieder|Outros membros)'),
  20, 'both pages say it in all ten languages');

/* ---------- The statement of reasons and the ticket subjects ---------- */

select is(public.adult_work_closed_words('en', false),
  'Readers can''t see this story now. It is rated 18+ (Adult), and only members of 18 and over can publish Adult stories (Terms, Ratings). The site did this automatically, from the date of birth or the age check on the account. Nothing was deleted. To share the story again, change what makes it Adult and then its rating. If this is wrong, you can appeal for six months.',
  'only the first sentence of the statement is new');
select ok(public.adult_work_closed_words('en', true) like 'Readers can''t see this chapter now. It is rated 18+%',
  'the chapter has its own first sentence');
select is(
  (select count(distinct public.adult_work_closed_words(code, is_chapter))::integer
   from unnest(pg_temp.site_languages()) as languages (code) cross join (values (true), (false)) as kinds (is_chapter)),
  20, 'each language has its own statement for a story and for a chapter');
select is(
  (select count(*)::integer from unnest(pg_temp.site_languages()) as languages (code)
   cross join unnest(array['question', 'account', 'data_request', 'bug_report', 'other']) as topics (topic)
   where public.setting_value('contact_topic_subjects') -> code ->> topic is null),
  0, 'each topic of Contact us has a subject in each language');
select is(public.contact_topic_subject('account', 'ro'), 'Problemă cu contul', 'the Romanian subjects stay');

select * from finish();
rollback;

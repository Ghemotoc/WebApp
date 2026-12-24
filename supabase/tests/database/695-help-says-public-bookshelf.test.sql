-- Database tests for the Help line about public bookshelves (story S1-E4-15; migration
-- 20270205101534_s1_e4_15_help_says_public_bookshelf).
-- What it proves: the live Help page names the button "Public" in all ten languages, the old name of
-- the button is gone, and the version before is still in the page's history for staff.
-- Who runs it: CI's database job. Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(4);

-- The new words of the line in each language, with the word before and after them.
create temporary table new_words (entry_key text, language_code text, words text) on commit drop;
insert into new_words (entry_key, language_code, words) values
  ('how-to-use-the-library', 'en',
   $h$private. **Public** shows$h$),
  ('how-to-use-the-library', 'ro',
   $h$privat. **Public** arată$h$),
  ('how-to-use-the-library', 'sv',
   $h$privat. **Offentlig** visar$h$),
  ('how-to-use-the-library', 'nb',
   $h$privat. **Offentlig** viser$h$),
  ('how-to-use-the-library', 'da',
   $h$privat. **Offentlig** viser$h$),
  ('how-to-use-the-library', 'de',
   $h$Bei **Öffentlich** sind$h$),
  ('how-to-use-the-library', 'fr',
   $h$privée. **Publique** montre$h$),
  ('how-to-use-the-library', 'es',
   $h$privada. **Pública** muestra$h$),
  ('how-to-use-the-library', 'it',
   $h$privata. **Pubblica** mostra$h$),
  ('how-to-use-the-library', 'pt',
   $h$privada. **Pública** mostra$h$);

select is((select count(distinct new_words.language_code)::integer from new_words), 10,
  'the line is written in all ten languages');
select is(
  (select string_agg(new_words.language_code, ', ')
   from new_words
   where not exists (select 1 from public.cms_live_versions('help_page') as live
     where live.entry_key = new_words.entry_key and live.language_code = new_words.language_code
       and live.market_code is null and strpos(live.content ->> 'body', new_words.words) > 0)),
  null, 'Help names the button "Public" in every language');
select is(
  (select string_agg(live.entry_key || ' ' || live.language_code, ', ')
   from public.cms_live_versions('help_page') as live
   where live.content ->> 'body' ~ 'Anyone with the link[*][*]|Oricine are linkul[*][*]'),
  null, 'no live Help page names the old button');
select is(
  (select count(distinct earlier.language_code)::integer
   from public.cms_versions as earlier
   where earlier.content_kind = 'help_page' and earlier.entry_key = 'how-to-use-the-library'
     and earlier.market_code is null and earlier.status = 'published'
     and earlier.content ->> 'body' ~ '[*][*](Anyone with the link|Oricine are linkul|Alla som har länken|Alle som har lenken|Alle, der har linket|Alle, die den Link haben|Toute personne qui a le lien|Cualquiera con el enlace|Chiunque abbia il link|Qualquer pessoa com o link)[*][*]'),
  10, 'the version before is still in the history of each language');

select * from finish();
rollback;

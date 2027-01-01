/*
 * S1-E3-34: last names for characters, on the same pages as the first names (S1-E3-28).
 *
 * The table, the lists and the reads took a kind from the start, so only two functions change:
 * character_names_page() says whether the other kind has a page for the same language, and the
 * sitemap lists the pages of both kinds. The names themselves are loaded from a file
 * (.github/workflows/load-names.yml), never by a migration, so every page of last names answers
 * "not found" and nothing leads there until they are loaded.
 * Who calls them: the website's pages with names, server/names-head.ts and sitemap_entries().
 * Both stay readable by everybody, as S1-E3-28 granted them.
 */

/*
 * character_names_page(): everything the main page and a language's page need, in one answer.
 *
 * As S1-E3-28 wrote it, with one more answer: "has_other_kind", true on a language's page when the
 * language has a page for the other kind of names too. Inputs, errors and callers are the same.
 */
create or replace function public.character_names_page(
  wanted_kind text, wanted_language text, name_language text default null)
returns jsonb
language plpgsql volatile set search_path = ''
as $$
declare
  here public.name_languages;
  open_languages jsonb;
  ten_names jsonb;
  list jsonb;
begin
  -- Step 1: every language with a page. None at all means that nothing was loaded yet.
  -- A language with a page for each letter says which letters it has, for "Help me pick".
  select jsonb_agg(jsonb_build_object('slug', spoken.slug, 'code', spoken.code,
      'label', public.name_language_words(spoken, wanted_language) -> 'label',
      'letters', (
        select coalesce(jsonb_agg(pages.letter order by pages.letter_order, pages.letter), '[]'::jsonb)
        from public.character_name_pages as pages
        where pages.kind = wanted_kind and pages.language_slug = spoken.slug
          and pages.page = 1 and pages.letter <> ''))
    -- A to Z as the page's own language sorts: Ö is the last letter in Swedish, Ø comes after Z in
    -- Danish and Norwegian. The names without a language ("We're not sure") have no label: last.
    order by case when wanted_language = 'sv' then here_called.label end collate pg_catalog."sv-x-icu",
      case when wanted_language in ('da', 'nb') then here_called.label end collate pg_catalog."da-x-icu",
      here_called.label collate pg_catalog."und-x-icu")
  into open_languages
  from public.name_languages as spoken
  cross join lateral (select public.name_language_words(spoken, wanted_language) ->> 'label' as label) as here_called
  where public.name_language_is_open(spoken, wanted_kind);
  if open_languages is null then return null; end if;
  -- Step 2: the language of the page, when there is one.
  if name_language is not null then
    select * into here from public.name_languages as spoken
    where spoken.slug = name_language and public.name_language_is_open(spoken, wanted_kind);
    if not found then return null; end if;
    -- Step 3: its list: the names themselves, or for letter pages only the letters that exist.
    select public.character_names_list(wanted_kind, wanted_language, here.slug, first_page.letter, 1)
      - case when here.has_letter_pages then array['names', 'pages'] else '{}'::text[] end
    into list
    from public.character_name_pages as first_page
    where first_page.kind = wanted_kind and first_page.language_slug = here.slug and first_page.page = 1
    order by first_page.letter_order, first_page.letter limit 1;
  end if;
  -- Step 4: ten names by chance, and one for the card: a name that says something, where there is one.
  ten_names := public.random_character_names(wanted_kind, wanted_language, name_language);
  return jsonb_build_object(
    'language', case when here.slug is not null then public.name_language_words(here, wanted_language) end,
    'languages', open_languages,
    'language_count', (select count(*) from jsonb_array_elements(open_languages) as listed
                       where listed ->> 'slug' <> 'not-known'),
    'has_last_names', exists (select 1 from public.name_languages as spoken
                              where public.name_language_is_open(spoken, 'last')),
    -- The switch "First names | Last names" keeps the language where the other kind has its page.
    'has_other_kind', here.slug is not null and public.name_language_is_open(
      here, case wanted_kind when 'last' then 'first' else 'last' end),
    'card', public.random_character_names(wanted_kind, wanted_language, name_language, null, 1) -> 0,
    'names', ten_names,
    'list', list,
    'is_worth_listing', here.slug is null or (
      select coalesce(sum(coalesce((pages.meanings ->> wanted_language)::integer, 0) + pages.uncertain_names), 0) >= 10
      from public.character_name_pages as pages
      where pages.kind = wanted_kind and pages.language_slug = here.slug))
    || (select jsonb_build_object('has_meanings', coalesce(bool_or(pages.meanings ? 'en'), false),
                                  'has_uncertain', coalesce(bool_or(pages.uncertain_names > 0), false))
        from public.character_name_pages as pages
        where pages.kind = wanted_kind and (here.slug is null or pages.language_slug = here.slug));
end;
$$;

/*
 * character_name_sitemap_paths(): the addresses of names that search engines may list.
 *
 * As S1-E3-28 wrote it, for first and last names: each kind has a main page of its own and the same
 * rule for what says enough. Returns: one row for each address and the day it last changed.
 * Errors: none. Flow: sitemap_entries(), step 19.
 */
create or replace function public.character_name_sitemap_paths()
returns table (path text, changed_on date)
language sql stable set search_path = ''
as $$
  with site as (
    select languages.code, case when languages.code = 'en' then '' else '/' || languages.code end as prefix
    from public.languages where public.is_open_interface_language(languages.code)),
  kinds (kind, main_page) as (
    values ('first', '/character-names'), ('last', '/character-last-names')),
  listed as (
    select pages.*, kinds.main_page from public.character_name_pages as pages
    join kinds on kinds.kind = pages.kind
    join public.name_languages as spoken on spoken.slug = pages.language_slug
    where public.name_language_is_open(spoken, pages.kind))
  -- Step 1: the main page of each kind, as soon as it has names.
  select listed.main_page, max(listed.updated_at)::date from listed group by listed.main_page
  union all
  -- Step 2: the page of each language with ten names that say something in this language.
  select site.prefix || listed.main_page || '/' || listed.language_slug, max(listed.updated_at)::date
  from listed cross join site
  group by site.prefix, site.code, listed.main_page, listed.language_slug
  having sum(coalesce((listed.meanings ->> site.code)::integer, 0) + listed.uncertain_names) >= 10
  union all
  -- Step 3: each page of a letter, and each later page of a list without letters.
  select site.prefix || listed.main_page || '/' || listed.language_slug
      || case when listed.letter = '' then '' else '/' || listed.letter end
      || case when listed.page = 1 then '' else '/' || listed.page end,
    listed.updated_at::date
  from listed cross join site
  where (listed.letter <> '' or listed.page > 1)
    and public.name_page_is_worth_listing(
      (select pages from public.character_name_pages as pages
       where (pages.kind, pages.language_slug, pages.letter, pages.page)
         = (listed.kind, listed.language_slug, listed.letter, listed.page)), site.code);
$$;

-- S1-E11-122: a writing guide keeps its translation while the new one is being written.
-- What it is for: the new English guides go live one by one, and the other nine languages follow
-- later (Oscar, 2 January 2027). Each language keeps the guide text it has until then.
-- Before: website_content() compared a translation with the English text of today. A new English guide
-- has more parts, so the whole guide turned to English for readers of the other languages.
-- Now: a guide's translation is compared with the English text of the day it was published itself. A
-- translation that was only half done then still gives way to English. Help pages and the other kinds
-- work as before.
-- Who calls it: guide_cards(), guide_by_address(), published_guides() and every page with staff texts.
-- It changes one function, no table and no row.

create or replace function public.website_content(
  wanted_kind text, visitor_country text default null, wanted_language text default null
)
returns table (
  entry_key text, market_code text, language_code text, content jsonb, show_from date, show_until date
)
language plpgsql stable security definer set search_path = ''
as $$
declare
  country text;
  language text;
begin
  -- Step 1: a country we know, or none; a language we know, or English.
  select markets.country_code into country
  from public.markets where markets.country_code = upper(coalesce(visitor_country, ''));
  select languages.code into language
  from public.languages where languages.code = wanted_language;
  language := coalesce(language, 'en');
  -- Step 2: a notice holds every language in one row; it shows in the wanted language when it has
  -- that text, else in English.
  if wanted_kind = 'notice' then
    return query
    select live.entry_key, live.market_code,
      case when btrim(coalesce(live.content -> 'texts' ->> language, '')) <> '' then language else 'en' end,
      live.content, live.show_from, live.show_until
    from public.cms_live_versions('notice') as live
    where live.market_code is null or live.market_code = country
    order by live.entry_key;
    return;
  end if;
  -- Step 3: every other kind. Per entry: the best row in the wanted language, and the best
  -- English row. The wanted one shows only when it is fully translated; else the English one.
  return query
  with candidates as (
    select live.*
    from public.cms_live_versions(wanted_kind) as live
    where (live.market_code is null or live.market_code = country)
      and live.language_code in (language, 'en')
  ),
  chosen as (
    select distinct on (candidates.entry_key) candidates.*
    from candidates
    order by candidates.entry_key, (candidates.language_code = language) desc, (candidates.market_code is not null) desc
  ),
  english as (
    select distinct on (candidates.entry_key) candidates.*
    from candidates
    where candidates.language_code = 'en'
    order by candidates.entry_key, (candidates.market_code is not null) desc
  ),
  judged as (
    select chosen.entry_key as judged_key,
      chosen.language_code <> 'en'
        and english.entry_key is not null
        and not public.cms_is_fully_translated(chosen.content, coalesce(
          -- S1-E11-122: a guide is compared with the English text of the day its translation was
          -- published, so a newer and longer English guide doesn't push the translation away.
          case when wanted_kind = 'guide' then (
            select earlier.content
            from public.cms_versions as earlier
            where earlier.content_kind = 'guide' and earlier.entry_key = chosen.entry_key
              and earlier.language_code = 'en' and earlier.market_code is not distinct from english.market_code
              and earlier.status = 'published' and not earlier.is_removal
              and earlier.show_from <= chosen.show_from and earlier.published_at <= chosen.published_at
            order by earlier.show_from desc, earlier.published_at desc
            limit 1
          ) end,
          english.content)) as shows_english
    from chosen
    left join english on english.entry_key = chosen.entry_key
  )
  -- Step 4: a guide's review date is for staff only (GUIDES-4 Due for review): it never leaves.
  select shown.entry_key, shown.market_code, shown.language_code,
    case
      when wanted_kind = 'guide' then shown.content - 'reviewBy'
      -- S1-E20-04: a help page carries its group's name, in the language its own words are in.
      when wanted_kind = 'help_page' then public.help_content_with_place(shown.entry_key, shown.content, shown.language_code)
      else shown.content
    end,
    shown.show_from, shown.show_until
  from judged
  join chosen on chosen.entry_key = judged.judged_key
  left join english on english.entry_key = judged.judged_key
  cross join lateral (
    select chosen.entry_key, chosen.market_code, chosen.language_code, chosen.content, chosen.show_from, chosen.show_until
    where not judged.shows_english
    union all
    select english.entry_key, english.market_code, english.language_code, english.content, english.show_from, english.show_until
    where judged.shows_english
  ) as shown
  -- Step 5: help pages stand in the order of their groups (S1-E20-04), everything else by address.
  order by case when wanted_kind = 'help_page' then (
      select help_groups.place * 100 + places.place
      from public.help_page_places as places
      join public.help_groups on help_groups.key = places.group_key
      where places.entry_key = shown.entry_key
    ) end nulls last, shown.entry_key;
end;
$$;

comment on function public.website_content(text, text, text) is
  'The live website content of one kind for a visitor''s country and language: the wanted language before English, the country''s wording before the shared page; a translation with anything missing gives way to the whole English page (S1-E11-06; LOCALISE-1; LOCALISE-2). Help pages carry their group and come in the order of the groups (S1-E20-04). A guide keeps its translation when a newer English one goes live (S1-E11-122).';

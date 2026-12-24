-- Database tests for the Portuguese texts of the website (story S1-E18-12).
-- What it proves:
-- - every genre and mood has a Portuguese name, tags too, and Portugal and Brazil have its help numbers;
-- - every Help page, question, guide area and the home page is complete in Portuguese, with the same links as the
--   English page, so no visitor gets an English page after Portuguese opens;
-- - every page at /c/ (Plans, About us and the others) has every text in Portuguese;
-- - the five legal pages have the version, date and weight of the English ones;
-- - Portuguese is still closed: no address of it is told to search engines.
-- Who runs it: CI's database job. What it checks: migrations 20270205101507 and 20270205101508.
-- Personas: none. Test data: none; reads only.
begin;

create extension if not exists pgtap with schema extensions;

select plan(16);

/* ---------- Names and help numbers ---------- */

select is(
  (select string_agg(kind || ' ' || english, ', ') from public.names_missing_in('pt')
   where not is_waiting and kind <> 'tag'), null,
  'every genre and mood has a Portuguese name');
-- Only the tags that migrations add: the others of the local seed come after the migrations.
select is(
  (select string_agg(english.name || ': ' || portuguese.name, ', ' order by english.name)
   from public.tag_names as english
   join public.tag_names as portuguese
     on portuguese.tag_id = english.tag_id and portuguese.language_code = 'pt'
   where english.language_code = 'en' and english.name in ('Adventure', 'Friendship', 'Love')),
  'Adventure: Aventura, Friendship: Amizade, Love: Amor', 'tags have their Portuguese names');
select is(public.language_countries_without_help('pt'), '{}'::text[],
  'Portugal and Brazil have an emergency number, a child helpline and a hotline');
select is(
  (select string_agg(coalesce(phone_number, link), ', ' order by kind, coalesce(phone_number, link))
   from public.safety_contacts_for('PT') where kind in ('emergency', 'child_helpline')),
  '112, 116 111', 'a reader in Portugal sees the emergency number and the child helpline');
select is(
  (select string_agg(coalesce(phone_number, link), ', ' order by kind, coalesce(phone_number, link))
   from public.safety_contacts_for('BR') where kind in ('emergency', 'child_helpline')),
  '190, 192, 100', 'a reader in Brazil sees the emergency number and the child helpline');

/* ---------- Website pages ---------- */

-- The live shared page of each kind in English beside the Portuguese one.
create temporary table page_pairs on commit drop as
  select english.content_kind, english.entry_key, english.content as english_content,
    portuguese.content as portuguese_content, portuguese.version_row
  from (
    select live.content_kind, live.entry_key, live.content
    from unnest(array['help_page', 'question', 'home_page', 'guide_area']) as kinds (kind)
    cross join lateral public.cms_live_versions(kinds.kind) as live
    where live.market_code is null and live.language_code = 'en') as english
  left join lateral (
    select versions.content, versions as version_row from public.cms_versions as versions
    where versions.status = 'published' and versions.market_code is null
      and versions.language_code = 'pt' and versions.content_kind = english.content_kind
      and versions.entry_key = english.entry_key
    order by versions.show_from desc, versions.published_at desc limit 1) as portuguese on true;

select is(
  (select string_agg(content_kind || ' ' || entry_key, ', ') from page_pairs
   where portuguese_content is null
     or not public.cms_is_fully_translated(portuguese_content, english_content)), null,
  'every Help page, question, guide area and the home page is complete in Portuguese');
select is(
  (select string_agg(entry_key || ' ' || array_to_string(public.cms_content_problems(version_row), ' '), ', ')
   from page_pairs where portuguese_content is not null
     and cardinality(public.cms_content_problems(version_row)) > 0), null,
  'and staff could publish each one as it is');

-- The website shows a page only when its required fields are there, an empty one included. The home
-- page also keeps old parts in English that nothing draws, so its required fields are named here.
select is(
  (select string_agg(entry_key || ' ' || field, ', ') from page_pairs
    cross join lateral jsonb_object_keys(english_content) as fields (field)
   where not portuguese_content ? field
     and (content_kind <> 'home_page' or field in ('eyebrow', 'headlineFirst', 'headlineSecond',
       'lede', 'primaryButton', 'secondaryButton', 'questionsHeading'))), null,
  'and none lacks a field that the website needs');

-- The addresses in a page's links, in the order they come.
create function pg_temp.links_of(page jsonb) returns text language sql as $$
  select string_agg(found[1], ' ' order by place)
  from regexp_matches(coalesce(page ->> 'body', page ->> 'answer', ''), '\]\(([^)]+)\)', 'g')
    with ordinality as links (found, place);
$$;
select is(
  (select string_agg(entry_key, ', ') from page_pairs
   where pg_temp.links_of(portuguese_content) is distinct from pg_temp.links_of(english_content)), null,
  'the links of each page go to the same places as in English');

-- A page at /c/ with one text missing or too long is not complete, and shows in English (S1-E18-21).
select is(
  (select string_agg(distinct pages.slug || ' ' || problems.path, ', ')
   from public.landing_pages as pages
   cross join lateral (
     select live.content from public.landing_page_live_version(pages.id) as live
     union all
     -- The newest version of each later date, such as Plans from 1 February 2027.
     (select distinct on (planned.show_from) planned.content
      from public.landing_page_versions as planned
      where planned.page_id = pages.id and planned.status = 'published'
        and planned.show_from > public.romania_today()
      order by planned.show_from, planned.published_at desc, planned.created_at desc)
   ) as versions
   cross join lateral unnest(public.landing_missing_words(versions.content, 'pt')
     || public.landing_language_problems(versions.content, 'pt')) as problems (path)
   where pages.archived_at is null), null,
  'every page at /c/ is complete in Portuguese');

/* ---------- Forums ---------- */

-- The spaces' forums are left out: the people who run them name them.
select is(
  (select string_agg(forums.slug, ', ') from public.forums
   join public.forum_names as english on english.forum_id = forums.id and english.language_code = 'en'
   left join public.forum_names as portuguese
     on portuguese.forum_id = forums.id and portuguese.language_code = 'pt'
   where forums.space_id is null and forums.deleted_at is null
     and (portuguese.name is null or (english.description <> '') <> (portuguese.description <> '')
       or (english.posting_hint <> '') <> (portuguese.posting_hint <> ''))), null,
  'every forum has its Portuguese name, description and hint');

/* ---------- Legal pages ---------- */

-- Each current English page beside its Portuguese one.
create temporary table legal_pairs on commit drop as
  select documents.slug, english.version_label, english.published_at,
    portuguese.version_label as portuguese_label, portuguese.published_at as portuguese_published_at,
    portuguese.is_material, portuguese.body_markdown
  from public.legal_documents as documents
  join public.legal_document_versions as english
    on english.id = public.latest_legal_version(documents.slug, 'en')
  left join public.legal_document_versions as portuguese
    on portuguese.document_id = documents.id and portuguese.language = 'pt'
    and portuguese.version_label = english.version_label;

select is(
  (select string_agg(slug, ', ') from legal_pairs
   where portuguese_label is null or portuguese_published_at <> published_at or is_material), null,
  'each legal page has the version, date and weight of the English one');
select is((select count(*)::integer from legal_pairs), 5, 'and there are five of them');
select is(
  (select string_agg(slug, ', ') from legal_pairs
   where position('{{productName}}' in body_markdown) = 0 or body_markdown ~* '(yoti|arachnid|adsense)'), null,
  'each one fills in the name from the brand settings, and names no feature that is off');

/* ---------- Still closed ---------- */

select is((select status::text from public.languages where code = 'pt'), 'closed',
  'the texts are in, and Portuguese is still closed');
select is(
  (select count(*)::integer from public.website_places()
   where 'pt' = any (listed_languages)), 0,
  'so search engines aren''t told about it');

select * from finish();
rollback;

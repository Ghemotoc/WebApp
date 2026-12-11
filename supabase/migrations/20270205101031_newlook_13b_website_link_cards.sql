-- NEWLOOK-13b part 3: link preview cards for the website's own pages (board P05; Robert, 11 Dec
-- 2026, 07:01 UTC: "Supabase, on each change").
--
-- What it adds to the link cards of parts 1 and 2:
-- - the site card (also the fallback for any website page without a card of its own), the join
--   card for /sign-up and the invitation card for /join/<code>: one of each in Romanian and
--   English, under the made-up subject IDs of link_card_fixed_subject();
-- - a card for each help page and writing guide version that is live or waiting to go live
--   (the shared page, in Romanian or English), so a version staff schedule is drawn before its
--   day comes;
-- - a card for each landing page version that is live or waiting, in both its languages;
-- - an hourly job that makes the website cards due again, because a version goes live or is
--   replaced on a date rather than on a change; the worker redraws only what changed;
-- - website_link_card() and landing_link_card(), which the page heads read.
-- Website words come from the CMS (P05: "staff change a card by changing the page"): the
-- database hands the worker the version's own fields, and the drawing picks the same words the
-- page's search and share tags use (src/lib/searchWords.ts). The join and invitation cards never
-- say "No card needed" or name an age (public copy rule, Robert, 10 Dec 2026).
-- Who calls it: the link-cards Edge Function (through link_card_worker_claim()), the website head
-- (server/website-head.ts), the landing page head (server/landing-preview.ts) and the sign-up head
-- (server/join-head.ts).

/* ---------- 1. The new kinds ---------- */

alter table public.link_cards drop constraint link_cards_kind_known;
alter table public.link_cards add constraint link_cards_kind_known
  check (subject_kind in ('story', 'writer', 'chapter', 'space', 'thread', 'private_space', 'class',
                          'site', 'help', 'guide', 'landing', 'join', 'invite'));

comment on table public.link_cards is
  'kind: platform. One link preview card a story, writer, chapter, public space, thread, help page or writing guide version or landing page version (per language) has, plus the cards one a language: private space, class, site, join and invitation. The drawn file in the public link-cards bucket, its alt text and whether it is due again (NEWLOOK-13b). Never read by visitors directly: get_link_preview(), profile_search_head(), space_search_head(), website_link_card() and landing_link_card() give the file.';

/**
 * link_card_fixed_language: the language a card one-a-language stands for.
 * Inputs: the subject (link_card_fixed_subject() of 'ro' or 'en'). Returns: 'ro', 'en' or null.
 * Internal.
 */
create or replace function public.link_card_fixed_language(subject uuid)
returns text
language sql
immutable
set search_path = ''
as $$
  select case
    when subject = public.link_card_fixed_subject('ro') then 'ro'
    when subject = public.link_card_fixed_subject('en') then 'en'
  end;
$$;

revoke all on function public.link_card_fixed_language(uuid) from public, anon, authenticated;

/**
 * link_card_landing_subject: the subject ID of a landing page version's card in one language
 * (a landing page holds both its languages in one version, S1-E11-14), worked out from the two.
 * Inputs: the version's ID and 'ro' or 'en'. Returns: the ID (it points at no row). Internal.
 */
create or replace function public.link_card_landing_subject(version_id uuid, card_language text)
returns uuid
language sql
immutable
set search_path = ''
as $$
  select md5('link-card-landing:' || version_id::text || ':' || card_language)::uuid;
$$;

revoke all on function public.link_card_landing_subject(uuid, text) from public, anon, authenticated;

/* ---------- 2. What the website cards may show ---------- */

/**
 * link_card_home_words: the live home page's headline, introduction and search fields in one
 * language (English when that language has none), for the site and join cards.
 * Inputs: 'ro' or 'en'. Returns: the fields, or null when no home page is live. Internal.
 */
create or replace function public.link_card_home_words(card_language text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'headlineFirst', live.content -> 'headlineFirst',
    'headlineSecond', live.content -> 'headlineSecond',
    'lede', live.content -> 'lede',
    'search', live.content -> 'search')
  from public.cms_live_versions('home_page') as live
  where live.entry_key = 'home' and live.market_code is null and live.language_code in (card_language, 'en')
  order by (live.language_code = card_language) desc
  limit 1;
$$;

revoke all on function public.link_card_home_words(text) from public, anon, authenticated;

/**
 * link_card_site_covers: two classics' covers for the site card (board P05 draws two), by the
 * story card's rules: classics in the card's language first, then the earliest loaded, All ages
 * only. Inputs: 'ro' or 'en'. Returns: a list of up to two story card details. Internal.
 */
create or replace function public.link_card_site_covers(card_language text)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(picked.details order by picked.position), '[]'::jsonb)
  from (
    -- Step 1: a short list of candidates in order, so the details are worked out for a few rows
    -- only (thousands of classics are loaded).
    select candidates.position, story_card.details
    from (
      select stories.id, row_number() over (
        order by (stories.language_code = card_language) desc, stories.created_at, stories.id) as position
      from public.stories
      where stories.classic_author_id is not null and stories.deleted_at is null
        and stories.rating = 'all_ages'
      order by (stories.language_code = card_language) desc, stories.created_at, stories.id
      limit 20
    ) as candidates
    -- Step 2: the two first whose story card may be drawn (live, listed, not hidden).
    cross join lateral (select public.link_card_story_details(candidates.id) as details) as story_card
    where story_card.details is not null
    order by candidates.position
    limit 2
  ) as picked;
$$;

revoke all on function public.link_card_site_covers(text) from public, anon, authenticated;

/**
 * link_card_one_a_language_details: what the site, join and invitation cards show.
 * Inputs: kind ('site', 'join' or 'invite') and subject (link_card_fixed_subject() of 'ro' or
 * 'en'). Returns: { kind, language, home?, covers? }, or null for another subject or, for the
 * site and join cards, while no home page is live. Internal.
 */
create or replace function public.link_card_one_a_language_details(kind text, subject uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  card_language text := public.link_card_fixed_language(subject);
  home jsonb;
begin
  if card_language is null then
    return null;
  end if;
  -- The invitation card's words are the card's own (the locale files): it names no offer.
  if kind = 'invite' then
    return jsonb_build_object('kind', kind, 'language', card_language);
  end if;
  home := public.link_card_home_words(card_language);
  if home is null then
    return null;
  end if;
  if kind = 'join' then
    return jsonb_build_object('kind', kind, 'language', card_language, 'home', home);
  end if;
  return jsonb_build_object('kind', kind, 'language', card_language, 'home', home,
    'covers', public.link_card_site_covers(card_language));
end;
$$;

revoke all on function public.link_card_one_a_language_details(text, uuid) from public, anon, authenticated;

/**
 * link_card_cms_version_counts: whether a help page or guide version has a card: the shared page
 * (no country's own wording) in Romanian or English, published, and live today or waiting for
 * its day. Inputs: the version's row. Returns: true or false. Internal.
 */
create or replace function public.link_card_cms_version_counts(version_row public.cms_versions)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select version_row.status = 'published' and version_row.market_code is null
    and not version_row.is_removal and version_row.language_code in ('ro', 'en')
    and (version_row.show_from > public.romania_today()
         or exists (select 1 from public.cms_live_versions(version_row.content_kind) as live
                    where live.id = version_row.id));
$$;

revoke all on function public.link_card_cms_version_counts(public.cms_versions) from public, anon, authenticated;

/**
 * link_card_help_details: what a help page version's card shows (board P05, lilac): its title,
 * the start of its text and its search fields, from which the drawing takes the page's own
 * description. Inputs: the version's ID. Returns: the details, or null when the version has no
 * card. Internal.
 */
create or replace function public.link_card_help_details(version_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  version_row public.cms_versions;
begin
  select * into version_row from public.cms_versions
  where cms_versions.id = version_id and cms_versions.content_kind = 'help_page';
  if not found or not public.link_card_cms_version_counts(version_row) then
    return null;
  end if;
  return jsonb_build_object(
    'kind', 'help',
    'language', version_row.language_code,
    'title', version_row.content -> 'title',
    -- The description needs only the first lines; a long page's whole text never travels.
    'body', left(coalesce(version_row.content ->> 'body', ''), 1200),
    'search', version_row.content -> 'search');
end;
$$;

revoke all on function public.link_card_help_details(uuid) from public, anon, authenticated;

/**
 * link_card_guide_details: what a writing guide version's card shows (board P05, pink): its
 * title, summary, reading minutes, search fields and its area's title in the same language.
 * Inputs: the version's ID. Returns: the details, or null when the version has no card. Internal.
 */
create or replace function public.link_card_guide_details(version_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  version_row public.cms_versions;
  area_title text;
begin
  select * into version_row from public.cms_versions
  where cms_versions.id = version_id and cms_versions.content_kind = 'guide';
  if not found or not public.link_card_cms_version_counts(version_row) then
    return null;
  end if;
  -- The area's title as visitors read it today, only in the guide's own language: a Romanian
  -- card never mixes in an English area name (areas staff haven't translated stay off the card).
  select live.content ->> 'title' into area_title
  from public.cms_live_versions('guide_area') as live
  where live.entry_key = version_row.content ->> 'area' and live.market_code is null
    and live.language_code = version_row.language_code
  limit 1;
  return jsonb_build_object(
    'kind', 'guide',
    'language', version_row.language_code,
    'title', version_row.content -> 'title',
    'summary', version_row.content -> 'summary',
    'minutes', version_row.content -> 'minutes',
    'search', version_row.content -> 'search',
    'area', area_title);
end;
$$;

revoke all on function public.link_card_guide_details(uuid) from public, anon, authenticated;

/**
 * link_card_landing_details: what a landing page version's card shows in one language (board
 * P05, the page's own colour): the page's type, its theme and its hero's words in both languages
 * with the search fields, from which the drawing picks the language's words as the page head
 * does. Only for a page that isn't archived, with a version live today or waiting for its day,
 * not taken down. Inputs: the subject (link_card_landing_subject()). Returns: the details, or
 * null. Internal.
 */
create or replace function public.link_card_landing_details(subject uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  version_row public.landing_page_versions;
  found_version_id uuid;
  card_language text;
  page_type text;
  hero jsonb;
begin
  -- Step 1: which version and language the made-up ID stands for (published versions are few).
  -- PL/pgSQL takes a row variable only on its own in an INTO list, so the row is read after.
  select versions.id, wanted.language into found_version_id, card_language
  from public.landing_page_versions as versions
  cross join unnest(array['ro', 'en']) as wanted(language)
  where versions.status = 'published'
    and public.link_card_landing_subject(versions.id, wanted.language) = subject
  limit 1;
  if card_language is null then
    return null;
  end if;
  select * into version_row from public.landing_page_versions where id = found_version_id;
  -- Step 2: the page is live (or waiting) with this version, and not taken down.
  select pages.page_type into page_type from public.landing_pages as pages
  where pages.id = version_row.page_id and pages.archived_at is null;
  if page_type is null
     or (version_row.take_down_on is not null and version_row.take_down_on <= public.romania_today())
     or not (version_row.show_from > public.romania_today()
             or (public.landing_page_live_version(version_row.page_id)).id = version_row.id) then
    return null;
  end if;
  -- Step 3: the hero block, the one the page's words come from.
  select block into hero
  from jsonb_array_elements(case when jsonb_typeof(version_row.content -> 'blocks') = 'array'
                                 then version_row.content -> 'blocks' else '[]'::jsonb end) as block
  where block ->> 'kind' = 'hero'
  limit 1;
  return jsonb_build_object(
    'kind', 'landing',
    'language', card_language,
    'page_type', page_type,
    'theme', version_row.content -> 'theme',
    'hero', jsonb_build_object(
      'ro', jsonb_build_object('title', hero #> '{ro,title}', 'intro', hero #> '{ro,intro}'),
      'en', jsonb_build_object('title', hero #> '{en,title}', 'intro', hero #> '{en,intro}')),
    'search', version_row.content -> 'search');
end;
$$;

revoke all on function public.link_card_landing_details(uuid) from public, anon, authenticated;

/**
 * link_card_details: as in parts 1 and 2, with the website's kinds.
 * Inputs: kind and subject, as in link_cards. Internal: the worker's claim and save.
 */
create or replace function public.link_card_details(kind text, subject uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case kind
    when 'story' then public.link_card_story_details(subject)
    when 'writer' then public.link_card_writer_details(subject)
    when 'chapter' then public.link_card_chapter_details(subject)
    when 'space' then public.link_card_space_details(subject)
    when 'thread' then public.link_card_thread_details(subject)
    when 'private_space' then public.link_card_fixed_details(kind, subject)
    when 'class' then public.link_card_fixed_details(kind, subject)
    when 'site' then public.link_card_one_a_language_details(kind, subject)
    when 'join' then public.link_card_one_a_language_details(kind, subject)
    when 'invite' then public.link_card_one_a_language_details(kind, subject)
    when 'help' then public.link_card_help_details(subject)
    when 'guide' then public.link_card_guide_details(subject)
    when 'landing' then public.link_card_landing_details(subject)
  end;
$$;

/* ---------- 3. Marking the website cards due ---------- */

/**
 * link_card_mark_website_change: after a website version is saved, gives a published help page
 * or guide version its card and makes its entry's other cards due (one of them may be replaced
 * from its day); a home page change makes the site and join cards due, a guide area's the guide
 * cards (they name their area). Trigger on cms_versions. Returns: nothing.
 */
create or replace function public.link_card_mark_website_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  card_kind text := case new.content_kind when 'help_page' then 'help' when 'guide' then 'guide' end;
begin
  if card_kind is not null then
    -- Step 1: a version that has a card gets one, due at once.
    if public.link_card_cms_version_counts(new) then
      insert into public.link_cards (subject_kind, subject_id) values (card_kind, new.id)
      on conflict on constraint link_cards_one_per_subject do update set stale = true;
    end if;
    -- Step 2: every card of the same entry is due again.
    update public.link_cards set stale = true
    where link_cards.subject_kind = card_kind and not link_cards.stale
      and link_cards.subject_id in (select versions.id from public.cms_versions as versions
                                    where versions.content_kind = new.content_kind
                                      and versions.entry_key = new.entry_key);
  elsif new.content_kind = 'home_page' then
    update public.link_cards set stale = true
    where link_cards.subject_kind in ('site', 'join') and not link_cards.stale;
  elsif new.content_kind = 'guide_area' then
    update public.link_cards set stale = true
    where link_cards.subject_kind = 'guide' and not link_cards.stale;
  end if;
  return null;
end;
$$;

revoke all on function public.link_card_mark_website_change() from public, anon, authenticated;

create trigger link_card_on_website_change
after insert or update of status, content, show_from, show_until, is_removal, market_code, language_code
on public.cms_versions
for each row execute function public.link_card_mark_website_change();

/**
 * link_card_mark_landing_change: after a landing page or one of its versions changes, gives a
 * published version its two cards (Romanian and English) and makes every card of the page due.
 * Trigger on landing_page_versions and landing_pages. Returns: nothing.
 */
create or replace function public.link_card_mark_landing_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  changed_page_id uuid;
begin
  -- Step 1: which page; a published version gets its two cards.
  if tg_table_name = 'landing_page_versions' then
    changed_page_id := new.page_id;
    if new.status = 'published' then
      insert into public.link_cards (subject_kind, subject_id)
      values ('landing', public.link_card_landing_subject(new.id, 'ro')),
             ('landing', public.link_card_landing_subject(new.id, 'en'))
      on conflict on constraint link_cards_one_per_subject do update set stale = true;
    end if;
  else
    changed_page_id := new.id;
  end if;
  -- Step 2: every card of the page is due again (archiving withdraws them).
  update public.link_cards set stale = true
  where link_cards.subject_kind = 'landing' and not link_cards.stale
    and link_cards.subject_id in (
      select public.link_card_landing_subject(versions.id, wanted.language)
      from public.landing_page_versions as versions
      cross join unnest(array['ro', 'en']) as wanted(language)
      where versions.page_id = changed_page_id);
  return null;
end;
$$;

revoke all on function public.link_card_mark_landing_change() from public, anon, authenticated;

create trigger link_card_on_landing_version_change
after insert or update of status, content, show_from, take_down_on
on public.landing_page_versions
for each row execute function public.link_card_mark_landing_change();

create trigger link_card_on_landing_page_change
after update of archived_at, page_type
on public.landing_pages
for each row execute function public.link_card_mark_landing_change();

/**
 * link_card_mark_website_due: makes the drawn website cards due again, for the hourly job. A
 * version goes live or is replaced on a date, not on a change, so nothing else would notice;
 * the worker redraws only a card whose details changed and withdraws one whose version was
 * replaced. Cards without a file wait for a change instead. Returns: how many were marked.
 */
create or replace function public.link_card_mark_website_due()
returns integer
language sql
security definer
set search_path = ''
as $$
  with marked as (
    update public.link_cards set stale = true
    where link_cards.subject_kind in ('site', 'join', 'help', 'guide', 'landing')
      and not link_cards.stale
      and (link_cards.file_path is not null or link_cards.subject_kind in ('site', 'join'))
    returning 1
  )
  select count(*)::integer from marked;
$$;

comment on function public.link_card_mark_website_due() is
  'Makes the drawn website link cards due again each hour, as versions go live or are replaced on a date (NEWLOOK-13b).';
revoke all on function public.link_card_mark_website_due() from public, anon, authenticated;

-- Seven minutes past each hour, away from the other jobs' round times. Naming the job makes this
-- safe to run again: cron.schedule replaces a job of the same name.
select cron.schedule('mark-website-link-cards', '7 * * * *', 'select public.link_card_mark_website_due()');

/* ---------- 4. Pointing pages at the website cards ---------- */

/**
 * website_link_card: the drawn card a website page's links show: the site card for the home page
 * (and as the fallback), the help page's or guide's own card, or the join or invitation card.
 * Romanian at a Romanian address, English at any other (the card words exist in those two).
 * Inputs: wanted_kind ('home_page', 'help_page', 'guide', 'join' or 'invite'), wanted_key (the
 * help page's or guide's address key), wanted_language (the address's language). Returns:
 * { path, alt } or null while none is drawn. Where it fits: server/website-head.ts and
 * server/join-head.ts; visitors may call it (it gives only a public file and its alt text).
 */
create or replace function public.website_link_card(
  wanted_kind text,
  wanted_key text default null,
  wanted_language text default 'ro'
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  card_language text := case when wanted_language = 'ro' then 'ro' else 'en' end;
  site_card jsonb := public.link_card_of('site', public.link_card_fixed_subject(card_language));
  card jsonb;
begin
  if wanted_kind in ('join', 'invite') then
    return public.link_card_of(wanted_kind, public.link_card_fixed_subject(card_language));
  end if;
  if wanted_kind in ('help_page', 'guide') then
    -- The version visitors read today, in the card's language or English.
    select public.link_card_of(case wanted_kind when 'help_page' then 'help' else 'guide' end, live.id)
    into card
    from public.cms_live_versions(wanted_kind) as live
    where live.entry_key = wanted_key and live.market_code is null
      and live.language_code in (card_language, 'en')
    order by (live.language_code = card_language) desc
    limit 1;
  end if;
  -- P05: the site card is the home page's and every other page's fallback.
  return coalesce(card, site_card);
end;
$$;

comment on function public.website_link_card(text, text, text) is
  'The drawn link card of a website page (the site card as fallback), the join card or the invitation card, as { path, alt } (NEWLOOK-13b, board P05).';
revoke all on function public.website_link_card(text, text, text) from public;
grant execute on function public.website_link_card(text, text, text) to anon, authenticated;

/**
 * landing_link_card: the drawn card of a landing page's live version in one language.
 * Inputs: page_slug (as in landing_page()), wanted_language (the address's language: Romanian at
 * a Romanian address, English at any other). Returns: { path, alt } or null while none is drawn.
 * Where it fits: server/landing-preview.ts; visitors may call it.
 */
create or replace function public.landing_link_card(page_slug text, wanted_language text default 'ro')
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.link_card_of('landing', public.link_card_landing_subject(live.id,
           case when wanted_language = 'ro' then 'ro' else 'en' end))
  from public.landing_pages as pages
  cross join lateral public.landing_page_live_version(pages.id) as live
  where pages.slug = lower(btrim(page_slug)) and pages.archived_at is null and live.id is not null
    and (live.take_down_on is null or live.take_down_on > public.romania_today());
$$;

comment on function public.landing_link_card(text, text) is
  'The drawn link card of a landing page''s live version in one language, as { path, alt } (NEWLOOK-13b, board P05).';
revoke all on function public.landing_link_card(text, text) from public;
grant execute on function public.landing_link_card(text, text) to anon, authenticated;

/* ---------- 5. The cards that exist today ---------- */

-- The cards one a language, every help page and guide version with a card, and every landing
-- page version live or waiting, in both languages: due at once.
insert into public.link_cards (subject_kind, subject_id)
select kinds.kind, public.link_card_fixed_subject(languages.language)
from unnest(array['site', 'join', 'invite']) as kinds(kind)
cross join unnest(array['ro', 'en']) as languages(language)
on conflict on constraint link_cards_one_per_subject do nothing;

insert into public.link_cards (subject_kind, subject_id)
select case versions.content_kind when 'help_page' then 'help' else 'guide' end, versions.id
from public.cms_versions as versions
where versions.content_kind in ('help_page', 'guide') and public.link_card_cms_version_counts(versions)
on conflict on constraint link_cards_one_per_subject do nothing;

insert into public.link_cards (subject_kind, subject_id)
select 'landing', public.link_card_landing_subject(versions.id, languages.language)
from public.landing_page_versions as versions
join public.landing_pages as pages on pages.id = versions.page_id
cross join unnest(array['ro', 'en']) as languages(language)
where versions.status = 'published' and pages.archived_at is null
  and (versions.take_down_on is null or versions.take_down_on > public.romania_today())
  and (versions.show_from > public.romania_today()
       or (public.landing_page_live_version(pages.id)).id = versions.id)
on conflict on constraint link_cards_one_per_subject do nothing;

-- Migration: Help in six groups, and three pages that staff pick for the note (story S1-E20-04).
--
-- What was wrong: 24 of the 33 links on Help stood in one box called "How-to guides", so nobody
-- could see where a question belongs.
-- What it does:
--   1. help_groups: the six groups with their names in ten languages, in the order they show.
--   2. help_page_places: which group each help page belongs to and its place in it, and the three
--      pages in the note beside the search. A page is placed once, for every language.
--   3. website_content(): a help page leaves with its group's name as its section, and in the order
--      of the groups. The website and the apps read the same answer, so the apps get the six groups
--      without an update. A page that nobody placed keeps its own section and comes last.
--   4. Three functions for the staff editor: read the places, place a page, choose the three pages.
--
-- No help page's address or text changes. Nothing about a reader is counted or stored.
-- The names of Read, Write and Together are the ones in the menu of each language.
-- Who decided: Robert, 31 Dec 2026, 18:06 UTC (board R3-HelpRows).
-- Rollback: put website_content() of 20270205101647 back, then drop the functions and both tables.
-- Tested in: supabase/tests/database/763-help-in-six-groups.test.sql.

/* ---------- 1. The six groups ---------- */

create table public.help_groups (
  key text primary key check (key ~ '^[a-z_]{1,30}$'),
  place smallint not null unique check (place between 1 and 6),
  names jsonb not null check (btrim(coalesce(names ->> 'en', '')) <> '')
);
comment on table public.help_groups is
  'kind: platform. The six groups of the Help page with their names by language, in the order they show (S1-E20-04). Read only through functions; changed by a migration.';

insert into public.help_groups (key, place, names) values
  ('start', 1, '{"en": "Start here", "ro": "Începe de aici", "sv": "Börja här", "nb": "Begynn her", "da": "Begynd her", "de": "Hier geht es los", "fr": "Pour commencer", "es": "Para empezar", "it": "Per iniziare", "pt": "Comece aqui"}'),
  ('account', 2, '{"en": "Account", "ro": "Cont", "sv": "Konto", "nb": "Konto", "da": "Konto", "de": "Konto", "fr": "Compte", "es": "Cuenta", "it": "Account", "pt": "Conta"}'),
  ('read', 3, '{"en": "Read", "ro": "Citește", "sv": "Läs", "nb": "Les", "da": "Læs", "de": "Lesen", "fr": "Lire", "es": "Leer", "it": "Leggi", "pt": "Ler"}'),
  ('write', 4, '{"en": "Write", "ro": "Scrie", "sv": "Skriv", "nb": "Skriv", "da": "Skriv", "de": "Schreiben", "fr": "Écrire", "es": "Escribir", "it": "Scrivi", "pt": "Escrever"}'),
  ('together', 5, '{"en": "Together", "ro": "Împreună", "sv": "Tillsammans", "nb": "Sammen", "da": "Sammen", "de": "Gemeinsam", "fr": "Ensemble", "es": "Comunidad", "it": "Insieme", "pt": "Comunidade"}'),
  ('safety', 6, '{"en": "Safety and rules", "ro": "Siguranță și reguli", "sv": "Trygghet och regler", "nb": "Trygghet og regler", "da": "Sikkerhed og regler", "de": "Sicherheit und Regeln", "fr": "Sécurité et règles", "es": "Seguridad y normas", "it": "Sicurezza e regole", "pt": "Segurança e regras"}');

/* ---------- 2. Where each help page stands ---------- */

create table public.help_page_places (
  entry_key text primary key check (entry_key ~ '^[a-z0-9][a-z0-9-]{0,59}$'),
  group_key text not null references public.help_groups (key),
  place smallint not null default 99 check (place between 1 and 99),
  note_place smallint unique check (note_place between 1 and 3)
);
create index help_page_places_group_fk_idx on public.help_page_places (group_key);
comment on table public.help_page_places is
  'kind: platform. The group of each help page, its place in the group and, for three pages, the place in the note on Help (S1-E20-04). Read and changed only through functions, by staff who may edit the website.';
comment on column public.help_page_places.entry_key is
  'The address of the help page (/help/<entry_key>), the same in every language.';
comment on column public.help_page_places.note_place is
  '1 to 3 for the pages that staff chose for the note beside the search, null for the rest. Chosen by hand: nothing about a reader is counted.';

insert into public.help_page_places (entry_key, group_key, place) values
  ('getting-started', 'start', 1),
  ('join-as-a-teenager', 'start', 2),
  ('how-to-log-in', 'start', 3),
  ('plans-and-free-pro', 'start', 4),
  ('how-to-change-username-and-avatar', 'account', 1),
  ('inbox-and-notifications', 'account', 2),
  ('night-mode-and-contrast', 'account', 3),
  ('how-to-block-someone', 'account', 4),
  ('how-to-download-data', 'account', 5),
  ('how-to-delete-account', 'account', 6),
  ('how-to-use-the-library', 'read', 1),
  ('how-to-reading-settings', 'read', 2),
  ('how-to-ratings-and-labels', 'read', 3),
  ('how-to-follow-writers', 'read', 4),
  ('how-to-comments-and-reactions', 'read', 5),
  ('how-to-start-a-story', 'write', 1),
  ('how-to-schedule-chapters', 'write', 2),
  ('how-to-covers-and-pictures', 'write', 3),
  ('how-to-choose-who-reads', 'write', 4),
  ('how-to-story-atlas', 'write', 5),
  ('how-to-write-poems-plays-and-translations', 'write', 6),
  ('writers-rights', 'write', 7),
  ('how-to-forums-and-spaces', 'together', 1),
  ('how-to-messages', 'together', 2),
  ('how-to-class-space', 'together', 3),
  ('how-to-run-class-competitions', 'together', 4),
  ('how-to-report-something', 'safety', 1),
  ('reporting-and-safety', 'safety', 2),
  ('warnings-limits-and-appeals', 'safety', 3),
  ('rules-walkthrough-1-kindness', 'safety', 4),
  ('rules-walkthrough-2-privacy', 'safety', 5),
  ('rules-walkthrough-3-ratings', 'safety', 6),
  ('rules-walkthrough-4-report', 'safety', 7);

alter table public.help_groups enable row level security;
alter table public.help_page_places enable row level security;
revoke all on public.help_groups, public.help_page_places from public, anon, authenticated;
-- The policies below name authenticated, so the grants match them (test 003); they let no row through.
grant select on public.help_groups, public.help_page_places to authenticated;
create policy help_groups_no_client on public.help_groups for select to authenticated using (false);
comment on policy help_groups_no_client on public.help_groups is
  'Allows nobody: readers get the group''s name with each page from website_content(), staff get the list from admin_help_places() (S1-E20-04).';
create policy help_page_places_no_client on public.help_page_places for select to authenticated using (false);
comment on policy help_page_places_no_client on public.help_page_places is
  'Allows nobody: readers get a page''s place from website_content(), staff from admin_help_places() (S1-E20-04).';

/* ---------- 3. What a visitor gets ---------- */

create function public.help_content_with_place(entry_key text, content jsonb, wanted_language text)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  -- A placed page takes its group's name as its section. Any other content leaves as it came in.
  select coalesce((
    select help_content_with_place.content || jsonb_strip_nulls(jsonb_build_object(
      'section', coalesce(help_groups.names ->> help_content_with_place.wanted_language, help_groups.names ->> 'en'),
      'group', help_groups.key,
      'order', help_groups.place * 100 + places.place,
      'notePlace', places.note_place))
    from public.help_page_places as places
    join public.help_groups on help_groups.key = places.group_key
    where places.entry_key = help_content_with_place.entry_key
  ), help_content_with_place.content);
$$;
comment on function public.help_content_with_place(text, jsonb, text) is
  'Internal, for website_content(): a help page with its group, the group''s name as its section, its order and its place in the note (S1-E20-04).';
revoke all on function public.help_content_with_place(text, jsonb, text) from public, anon, authenticated;

create or replace function public.website_content(wanted_kind text, visitor_country text default null::text, wanted_language text default null::text)
returns table(entry_key text, market_code text, language_code text, content jsonb, show_from date, show_until date)
    language plpgsql stable security definer
    set search_path to ''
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
        and not public.cms_is_fully_translated(chosen.content, english.content) as shows_english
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
  'The live website content of one kind for a visitor''s country and language: the wanted language before English, the country''s wording before the shared page; a translation with anything missing gives way to the whole English page (S1-E11-06; LOCALISE-1; LOCALISE-2). Help pages carry their group and come in the order of the groups (S1-E20-04).';

/* ---------- 4. The staff editor ---------- */

create function public.admin_help_places()
returns jsonb
language plpgsql stable security definer set search_path = ''
as $$
begin
  perform public.require_website_staff();
  return jsonb_build_object(
    'groups', (select jsonb_agg(jsonb_build_object('key', help_groups.key, 'names', help_groups.names) order by help_groups.place)
      from public.help_groups),
    'pages', (select coalesce(jsonb_object_agg(places.entry_key, places.group_key), '{}'::jsonb)
      from public.help_page_places as places),
    'note', (select coalesce(jsonb_agg(places.entry_key order by places.note_place), '[]'::jsonb)
      from public.help_page_places as places where places.note_place is not null));
end;
$$;
comment on function public.admin_help_places() is
  'For the staff editor of Help: the six groups, each page''s group and the three pages in the note. Only staff who may edit the website (S1-E20-04).';

create function public.admin_set_help_group(page_key text, new_group text)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  old_group text;
begin
  perform public.require_website_staff();
  -- Step 1: only one of the six groups, and only a help page that exists (a draft counts).
  if not exists (select 1 from public.help_groups where help_groups.key = new_group) then
    raise exception 'Choose one of the six groups.' using errcode = 'check_violation', hint = 'unknown_group';
  end if;
  if not exists (select 1 from public.cms_versions as versions
    where versions.content_kind = 'help_page' and versions.entry_key = page_key) then
    raise exception 'There is no help page at that address.' using errcode = 'no_data_found';
  end if;
  select places.group_key into old_group from public.help_page_places as places where places.entry_key = page_key;
  if old_group is not distinct from new_group then return; end if;
  -- Step 2: a page that moves goes to the end of its new group.
  insert into public.help_page_places (entry_key, group_key) values (page_key, new_group)
  on conflict (entry_key) do update set group_key = excluded.group_key, place = excluded.place;
  perform public.log_staff_action('website.help_group_set', 'help_page_places', page_key, null, null,
    jsonb_build_object('group', old_group), jsonb_build_object('group', new_group));
end;
$$;
comment on function public.admin_set_help_group(text, text) is
  'Puts a help page in one of the six groups, for every language. Only staff who may edit the website; logged (S1-E20-04).';

create function public.admin_set_help_note(page_keys text[])
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  old_keys jsonb;
  wanted text[] := coalesce(page_keys, array[]::text[]);
begin
  perform public.require_website_staff();
  -- Step 1: three different pages that are live, or none, which hides the note.
  if cardinality(wanted) not in (0, 3)
    or (select count(distinct key) from unnest(wanted) as listed (key)) <> cardinality(wanted) then
    raise exception 'Choose three different pages, or none.' using errcode = 'check_violation', hint = 'three_or_none';
  end if;
  if exists (select 1 from unnest(wanted) as listed (key) where not exists (
    select 1 from public.cms_live_versions('help_page') as live
    join public.help_page_places as places on places.entry_key = live.entry_key
    where live.entry_key = listed.key and live.market_code is null and live.language_code = 'en')) then
    raise exception 'Choose pages that are live and in a group.' using errcode = 'check_violation', hint = 'page_not_live';
  end if;
  -- Step 2: empty the note, then fill it in the order given.
  select coalesce(jsonb_agg(places.entry_key order by places.note_place), '[]'::jsonb) into old_keys
  from public.help_page_places as places where places.note_place is not null;
  update public.help_page_places set note_place = null where note_place is not null;
  update public.help_page_places as places set note_place = listed.place
  from unnest(wanted) with ordinality as listed (key, place)
  where places.entry_key = listed.key;
  perform public.log_staff_action('website.help_note_set', 'help_page_places', null, null, null,
    jsonb_build_object('pages', old_keys), jsonb_build_object('pages', to_jsonb(wanted)));
end;
$$;
comment on function public.admin_set_help_note(text[]) is
  'Chooses the three help pages in the note beside the search, or none. Only staff who may edit the website; logged (S1-E20-04).';

revoke all on function public.admin_help_places() from public, anon;
revoke all on function public.admin_set_help_group(text, text) from public, anon;
revoke all on function public.admin_set_help_note(text[]) from public, anon;
grant execute on function public.admin_help_places() to authenticated;
grant execute on function public.admin_set_help_group(text, text) to authenticated;
grant execute on function public.admin_set_help_note(text[]) to authenticated;

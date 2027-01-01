/*
 * S1-E3-28: names for characters (Robert, 31 Dec 2026, 20:34 UTC: "Yes, start the name generator.";
 * 20:42 UTC: "I want all names, not just 50 names.").
 *
 * A public page shows real first names from many languages, with what they mean when we know it.
 * This migration makes the tables and the functions; it holds no names. The workflow "Load names"
 * loads them (scripts/names/load-names.sql, which ends with refresh_character_names()), and the
 * meanings follow in batches without a release (Oscar, 31 Dec 2026).
 *
 * What is kept about a name: its spelling, the languages it is used in, and the meaning of the word
 * in our own words with the source we read. Never a person, a family, a place or how many people
 * have it (Laura and Vera, 31 Dec 2026). A name is not personal data here: it belongs to nobody.
 * What is kept about a visitor: nothing. Nobody saves or counts which names somebody looks at.
 *
 * First names and last names share the tables, with a kind (Quinn, 31 Dec 2026). They are two
 * separate lists: no function here ever gives a first name together with a last name, because the
 * pair could be a real person.
 *
 * Flow: the loader -> character_names, character_name_languages, character_name_meanings ->
 * refresh_character_names() -> the letters, the places and character_name_pages -> the page reads
 * character_names_page(), character_names_list() and random_character_names(), and the sitemap
 * reads character_name_sitemap_paths().
 * Tested in: supabase/tests/database/799-character-names.test.sql.
 */

/* ---------- 1. The tables ---------- */

create table public.name_languages (
  -- The word in the address, always English: "swedish", "northern-sami" (Leo, 31 Dec 2026).
  slug text primary key,
  -- The English name of the language, as the loaded list writes it.
  label text not null,
  -- What the pages call the language, in each language of the website: {"de": {"label": "Schwedisch",
  -- "names": "Schwedische Namen", "first_one": ..., "first_many": ..., "last_one": ..., "last_many": ...}}.
  -- Whole phrases from LANGUAGES, because "Swedish names" needs another word form in most
  -- languages (Robin, 1 Jan 2027). A language without them has no page yet.
  words jsonb not null default '{}',
  -- The ISO code ("sv", "trv"), for screen readers and the order of the alphabet; null when unknown.
  code text,
  -- One of the languages of the website ("nb" for Norwegian), or null for any other.
  site_language text unique,
  -- The letters with a page of their own, by their part of the address, in the order of the
  -- language: Swedish ends with {"a-ring", "a-umlaut", "o-umlaut"}. Empty: one list from A to Z.
  alphabet text[] not null default '{}',
  has_letter_pages boolean not null generated always as (cardinality(alphabet) > 0) stored,
  -- The letters of the alphabet beyond A to Z, each with its part of the address:
  -- {"Å": "a-ring"}. A letter that isn't here counts as its plain letter ("É" as E).
  own_letters jsonb not null default '{}',
  -- How many names the language has; refresh_character_names() counts them.
  first_names integer not null default 0,
  last_names integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint name_languages_slug_shape check (slug ~ '^[a-z]+(-[a-z]+)*$'),
  constraint name_languages_own_letters_object check (jsonb_typeof(own_letters) = 'object'),
  constraint name_languages_words_object check (jsonb_typeof(words) = 'object')
);
comment on table public.name_languages is
  'kind: platform. The languages the names for characters come from, with "not-known" for names without one (S1-E3-28).';
comment on column public.name_languages.own_letters is
  'Letters after A to Z that have a page of their own, with their part of the address: {"Å": "a-ring"}.';

create table public.character_names (
  id bigint generated always as identity primary key,
  kind text not null,
  name text not null,
  -- True for a name that stays in the lists but never comes up by chance (Laura, 31 Dec 2026).
  never_random boolean not null default false,
  -- True when good sources disagree about where the name comes from.
  is_origin_uncertain boolean not null default false,
  -- The one good source of the meaning, kept so somebody can check it (Laura, 31 Dec 2026).
  meaning_source text,
  -- "a" to "z", or "other"; refresh_character_names() writes it and the next column.
  letter text not null default 'other',
  has_meaning boolean not null default false,
  -- A place by chance between 0 and 1: ten names by chance are read from here without sorting.
  spot double precision not null default random(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint character_names_once unique (kind, name),
  constraint character_names_kind_known check (kind in ('first', 'last')),
  constraint character_names_name_length check (char_length(name) between 1 and 60 and name = btrim(name)),
  constraint character_names_source_is_link check (meaning_source ~ '^https://')
);
comment on table public.character_names is
  'kind: platform. Real first and last names for characters, spelling only: no person, no place, no number of bearers (S1-E3-28; Laura and Vera, 31 Dec 2026). Written only by the loader.';
comment on column public.character_names.never_random is
  'Stays in the lists, never among the names shown by chance (Laura, 31 Dec 2026).';

create index character_names_by_chance on public.character_names (kind, has_meaning, spot)
  where not never_random;

create table public.character_name_languages (
  name_id bigint not null references public.character_names (id) on delete cascade,
  language_slug text not null references public.name_languages (slug) on delete cascade,
  -- The same as the name's, kept here so a list reads one table.
  kind text not null,
  -- The part of the address of the letter ("a-ring"), or '' in a language with one list.
  letter text not null default '',
  -- The name's place in its list, from 1, in the alphabet of the language.
  place integer not null default 0,
  has_meaning boolean not null default false,
  never_random boolean not null default false,
  spot double precision not null default random(),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (name_id, language_slug)
);
comment on table public.character_name_languages is
  'kind: platform. Which languages a name is used in, with its place in each list (S1-E3-28). refresh_character_names() writes the places.';

create index character_name_languages_in_order
  on public.character_name_languages (language_slug, kind, letter, place);
create index character_name_languages_by_chance
  on public.character_name_languages (language_slug, kind, has_meaning, spot) where not never_random;

create table public.name_meaning_words (
  id bigint generated always as identity primary key,
  -- The words in each language of the website: {"en": "She-wolf", "ro": "Lupoaică"}. English always.
  texts jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint name_meaning_words_has_english check (coalesce(btrim(texts ->> 'en'), '') <> '')
);
-- One row for each English text, so "star" is translated once and many names share it.
create unique index name_meaning_words_once on public.name_meaning_words ((texts ->> 'en'));
comment on table public.name_meaning_words is
  'kind: platform. The short words meanings are put together from, translated once each (S1-E3-28; Oscar, 31 Dec 2026).';

create table public.character_name_meanings (
  name_id bigint not null references public.character_names (id) on delete cascade,
  word_id bigint not null references public.name_meaning_words (id) on delete cascade,
  -- Which of the name's words comes first.
  position smallint not null default 1,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (name_id, word_id)
);
create index character_name_meanings_word on public.character_name_meanings (word_id);
comment on table public.character_name_meanings is
  'kind: platform. What a name means, as one or more shared words (S1-E3-28).';

create table public.character_name_pages (
  kind text not null,
  language_slug text not null references public.name_languages (slug) on delete cascade,
  letter text not null,
  page integer not null,
  -- Where the letter stands in the alphabet of the language.
  letter_order integer not null,
  -- The first letters of the page's first name ("Pan"), the text of the link to it.
  starts_with text not null,
  names integer not null,
  uncertain_names integer not null,
  -- How many names on the page have a meaning in each language of the website: {"en": 24}.
  meanings jsonb not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (kind, language_slug, letter, page)
);
comment on table public.character_name_pages is
  'kind: platform. Every page of 200 names that exists, so a link never leads to an empty page and the sitemap knows which pages say something (S1-E3-28; Leo, 31 Dec 2026).';

/* ---------- 2. Who may read the tables ---------- */

-- Everybody may read the names, signed in or not (Robert, 31 Dec 2026, 22:45 UTC: "open to anybody
-- as well, indexable"). Nobody writes them through the site: only the loader does.
do $$
declare
  table_name text;
begin
  foreach table_name in array array['name_languages', 'character_names', 'character_name_languages',
    'name_meaning_words', 'character_name_meanings', 'character_name_pages'] loop
    execute format('alter table public.%I enable row level security', table_name);
    execute format('grant select on public.%I to anon, authenticated', table_name);
    execute format('create policy %I on public.%I for select to anon, authenticated using (true)',
      table_name || '_select_everyone', table_name);
    execute format('comment on policy %I on public.%I is %L', table_name || '_select_everyone', table_name,
      'Allows everybody to read the names for characters: they are public words and belong to nobody (S1-E3-28).');
    execute format('create trigger %I before update on public.%I for each row execute function public.set_updated_at()',
      table_name || '_set_updated_at', table_name);
  end loop;
end;
$$;

/* ---------- 3. The two numbers the page is built on ---------- */

/*
 * character_names_page_size(): how many names one page of a list holds.
 *
 * Returns: 200 (Leo, 31 Dec 2026). Errors: none. Flow: the refresh and character_names_list().
 */
create function public.character_names_page_size()
returns integer
language sql immutable set search_path = ''
as $$
  select 200;
$$;
comment on function public.character_names_page_size() is
  'How many names one page of a list holds (S1-E3-28).';

/*
 * name_language_minimum(): how many names a language needs for a page of its own.
 *
 * Returns: 20 (Oscar, 31 Dec 2026). A smaller language's names show under "Any language".
 * Errors: none. Flow: character_names_page(), character_names_list().
 */
create function public.name_language_minimum()
returns integer
language sql immutable set search_path = ''
as $$
  select 20;
$$;
comment on function public.name_language_minimum() is
  'How many names a language needs for a page of its own (S1-E3-28).';

/* ---------- 4. After a load: letters, places and pages ---------- */

/*
 * character_name_letter(): which letter page a name belongs to.
 *
 * Inputs: the name, and the letters of the language beyond A to Z ({"Å": "a-ring"}).
 * Returns: the letter's part of the address: "a-ring" for "Åsa" in Swedish, "a" for "Åsa" anywhere
 * else, "e" for "Élise", "other" for a name in another alphabet. Errors: none.
 * Flow: refresh_character_names() only.
 */
create function public.character_name_letter(name text, own_letters jsonb)
returns text
language sql immutable set search_path = ''
as $$
  -- Step 1: the first letter, past signs such as the apostrophe that starts some names.
  with first_letter as (
    select upper(left(regexp_replace(normalize(name, nfc), '^[^[:alpha:]]+|^[ʻʼʾʿ]+', ''), 1)) as sign)
  select coalesce(
    -- Step 2: a letter of the language's own.
    own_letters ->> sign,
    -- Step 3: the plain letter under the accent, or the nearest one for letters without a parent.
    lower(substring(translate(left(normalize(sign, nfd), 1), 'ÆØŁĐÐŒĦ', 'AOLDDOH') from '^[A-Z]$')),
    'other')
  from first_letter;
$$;
comment on function public.character_name_letter(text, jsonb) is
  'Internal: the letter page a name belongs to, by the alphabet of its language (S1-E3-28).';

/*
 * order_character_names(): puts the names of one language in the order of its own alphabet.
 *
 * Input: the language. Returns: nothing. Errors: none; a language Postgres has no order for uses the
 * general one. Flow: refresh_character_names() only.
 */
create function public.order_character_names(wanted_slug text)
returns void
language plpgsql set search_path = ''
as $$
declare
  spoken public.name_languages;
  alphabet text;
begin
  select * into spoken from public.name_languages where slug = wanted_slug;
  -- Step 1: the order of the language ("ro-x-icu" puts Ș after S), else the general one.
  select pg_collation.collname into alphabet from pg_catalog.pg_collation
    where pg_collation.collname = coalesce(spoken.site_language, spoken.code) || '-x-icu';
  -- Step 2: each name's letter, and its place under that letter. Only changed rows are written.
  execute format($order$
    update public.character_name_languages as listed
    set letter = ordered.letter, place = ordered.place
    from (
      select lettered.name_id, lettered.letter, row_number() over (
          partition by lettered.kind, lettered.letter
          order by lettered.name collate pg_catalog.%I, lettered.name) as place
      from (
        select links.name_id, links.kind, names.name,
          case when $2 then public.character_name_letter(names.name, $3) else '' end as letter
        from public.character_name_languages as links
        join public.character_names as names on names.id = links.name_id
        where links.language_slug = $1) as lettered) as ordered
    where listed.name_id = ordered.name_id and listed.language_slug = $1
      and (listed.letter, listed.place) is distinct from (ordered.letter, ordered.place::integer)
  $order$, coalesce(alphabet, 'und-x-icu'))
  using wanted_slug, spoken.has_letter_pages, spoken.own_letters;
end;
$$;
comment on function public.order_character_names(text) is
  'Internal: puts the names of one language in the order of its alphabet, letter by letter (S1-E3-28).';

/*
 * write_character_name_pages(): writes down which pages exist and what each one says.
 *
 * Returns: nothing. Errors: none. Flow: refresh_character_names(), after the names are in order.
 */
create function public.write_character_name_pages()
returns void
language plpgsql set search_path = ''
as $$
begin
  create temporary table fresh_name_pages on commit drop as
  with placed as (
    -- Step 1: each name with its page and the name before it in the list.
    select links.kind, links.language_slug, links.letter, links.place, names.id as name_id, names.name,
      names.is_origin_uncertain,
      (links.place - 1) / public.character_names_page_size() + 1 as page,
      lag(names.name) over (partition by links.kind, links.language_slug, links.letter
                            order by links.place) as name_before
    from public.character_name_languages as links
    join public.character_names as names on names.id = links.name_id),
  meant as (
    -- Step 2: the languages a name's whole meaning is written in.
    select meanings.name_id, languages.code
    from public.character_name_meanings as meanings
    join public.name_meaning_words as words on words.id = meanings.word_id
    cross join lateral jsonb_object_keys(words.texts) as languages (code)
    group by meanings.name_id, languages.code
    having count(*) = (select count(*) from public.character_name_meanings as every_word
                       where every_word.name_id = meanings.name_id)),
  meant_on_page as (
    select links.kind, links.language_slug, links.letter,
      (links.place - 1) / public.character_names_page_size() + 1 as page, meant.code, count(*) as names
    from meant join public.character_name_languages as links on links.name_id = meant.name_id
    group by 1, 2, 3, 4, 5),
  page_meanings as (
    -- Each page's numbers in one value, worked out once. Asked again for every page, this step took
    -- many minutes with 94,000 names.
    select counted.kind, counted.language_slug, counted.letter, counted.page,
      jsonb_object_agg(counted.code, counted.names) as meanings
    from meant_on_page as counted
    group by counted.kind, counted.language_slug, counted.letter, counted.page),
  pages as (
    -- Step 3: the page's first name, cut after the letter that tells it from the name before it.
    select placed.kind, placed.language_slug, placed.letter, placed.page,
      count(*)::integer as names,
      (count(*) filter (where placed.is_origin_uncertain))::integer as uncertain_names,
      (array_agg(placed.name order by placed.place))[1] as first_name,
      (array_agg(placed.name_before order by placed.place))[1] as name_before
    from placed
    group by placed.kind, placed.language_slug, placed.letter, placed.page)
  select pages.*, coalesce(page_meanings.meanings, '{}'::jsonb) as meanings
  from pages left join page_meanings using (kind, language_slug, letter, page);

  -- Step 4: pages that no longer exist go; the others change only when they say something new.
  delete from public.character_name_pages as pages
  where not exists (select 1 from fresh_name_pages as fresh
                    where (fresh.kind, fresh.language_slug, fresh.letter, fresh.page)
                        = (pages.kind, pages.language_slug, pages.letter, pages.page));
  insert into public.character_name_pages as pages
    (kind, language_slug, letter, page, letter_order, starts_with, names, uncertain_names, meanings)
  select fresh.kind, fresh.language_slug, fresh.letter, fresh.page,
    -- The letter's place in the alphabet of the language; names in another alphabet come last.
    coalesce(array_position(spoken.alphabet, fresh.letter), 1000),
    left(fresh.first_name, greatest(2, (
      select coalesce(min(cut.letters), char_length(fresh.first_name))
      from generate_series(1, char_length(fresh.first_name)) as cut (letters)
      where lower(left(fresh.first_name, cut.letters)) is distinct from lower(left(fresh.name_before, cut.letters))))::integer),
    fresh.names, fresh.uncertain_names, fresh.meanings
  from fresh_name_pages as fresh
  join public.name_languages as spoken on spoken.slug = fresh.language_slug
  on conflict (kind, language_slug, letter, page) do update
    set letter_order = excluded.letter_order, starts_with = excluded.starts_with, names = excluded.names,
      uncertain_names = excluded.uncertain_names, meanings = excluded.meanings
    where (pages.letter_order, pages.starts_with, pages.names, pages.uncertain_names, pages.meanings)
      is distinct from (excluded.letter_order, excluded.starts_with, excluded.names,
                        excluded.uncertain_names, excluded.meanings);
  drop table fresh_name_pages;
end;
$$;
comment on function public.write_character_name_pages() is
  'Internal: writes down every page of names that exists, what its link says and how many of its names have a meaning (S1-E3-28).';

/*
 * refresh_character_names(): makes the lists right again after names or meanings were loaded.
 *
 * Returns: nothing. Errors: none. Running it twice changes nothing.
 * Flow: the last line of every load (scripts/names/load-names.sql).
 */
create function public.refresh_character_names()
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  -- Step 1: which names say something: a meaning, or that nobody is certain.
  update public.character_names as names
  set letter = fresh.letter, has_meaning = fresh.has_meaning
  from (
    select every_name.id, public.character_name_letter(every_name.name, '{}') as letter,
      every_name.is_origin_uncertain
        or exists (select 1 from public.character_name_meanings where name_id = every_name.id) as has_meaning
    from public.character_names as every_name) as fresh
  where names.id = fresh.id
    and (names.letter, names.has_meaning) is distinct from (fresh.letter, fresh.has_meaning);
  -- Step 2: the same facts in each language's list.
  update public.character_name_languages as listed
  set kind = names.kind, has_meaning = names.has_meaning, never_random = names.never_random
  from public.character_names as names
  where names.id = listed.name_id
    and (listed.kind, listed.has_meaning, listed.never_random)
      is distinct from (names.kind, names.has_meaning, names.never_random);
  -- Step 3: how many names each language has.
  update public.name_languages as spoken
  set first_names = counted.first_names, last_names = counted.last_names
  from (
    select every_language.slug, count(*) filter (where links.kind = 'first')::integer as first_names,
      count(*) filter (where links.kind = 'last')::integer as last_names
    from public.name_languages as every_language
    left join public.character_name_languages as links on links.language_slug = every_language.slug
    group by every_language.slug) as counted
  where spoken.slug = counted.slug
    and (spoken.first_names, spoken.last_names) is distinct from (counted.first_names, counted.last_names);
  -- Step 4: each list in its own alphabet, then the pages.
  perform public.order_character_names(slug) from public.name_languages;
  perform public.write_character_name_pages();
end;
$$;
comment on function public.refresh_character_names() is
  'Internal: puts the names in order, counts them and writes down the pages that exist; the last step of every load (S1-E3-28).';

/* ---------- 5. What the page reads ---------- */

/*
 * name_language_words(): what a page calls a language of names.
 *
 * Inputs: the language and the language of the page. Returns: {"slug", "code", "label", "names",
 * "first_one", "first_many", "last_one", "last_many"} in the page's language, else in English; only
 * the first two for names without a language. Errors: none. Flow: every function below.
 */
create function public.name_language_words(spoken public.name_languages, wanted_language text)
returns jsonb
language sql immutable set search_path = ''
as $$
  select jsonb_build_object('slug', spoken.slug, 'code', spoken.code)
    || coalesce(spoken.words -> wanted_language, spoken.words -> 'en', '{}'::jsonb);
$$;
comment on function public.name_language_words(public.name_languages, text) is
  'What a page calls a language of names, in the language of the page (S1-E3-28).';

/*
 * character_name_card(): one name as the page shows it.
 *
 * Inputs: the name's id and the language of the page. Returns: {"name", "meaning",
 * "meaning_language", "is_uncertain", "languages": [name_language_words()]}; meaning is null when
 * there is none. A meaning that isn't translated yet comes in English and says so. At most two
 * languages, the website's own first. Errors: none. Flow: every function below.
 */
create function public.character_name_card(wanted_id bigint, wanted_language text)
returns jsonb
language sql stable set search_path = ''
as $$
  select jsonb_build_object(
    'name', names.name,
    -- The words are stored as in a dictionary, so only the line's first letter becomes a capital:
    -- "Bear, brave" (LANGUAGES, 1 Jan 2027).
    'meaning', upper(left(meant.line, 1)) || substr(meant.line, 2),
    'meaning_language', case when meant.is_translated then wanted_language else 'en' end,
    'is_uncertain', names.is_origin_uncertain,
    'languages', coalesce((
      select jsonb_agg(public.name_language_words(spoken, wanted_language)
                       order by spoken.site_language is null, spoken.label)
      from (
        select languages.* from public.character_name_languages as links
        join public.name_languages as languages on languages.slug = links.language_slug
        where links.name_id = names.id and languages.words ? 'en'
        order by languages.site_language is null, languages.label
        limit 2) as spoken), '[]'::jsonb))
  from public.character_names as names
  cross join lateral (
    -- All of a meaning in one language, so two languages never mix in one line.
    select coalesce(bool_and(words.texts ? wanted_language), false) as is_translated,
      case when bool_and(words.texts ? wanted_language)
        then string_agg(words.texts ->> wanted_language, ', ' order by meanings.position, words.id)
        else string_agg(words.texts ->> 'en', ', ' order by meanings.position, words.id) end as line
    from public.character_name_meanings as meanings
    join public.name_meaning_words as words on words.id = meanings.word_id
    where meanings.name_id = names.id) as meant
  where names.id = wanted_id;
$$;
comment on function public.character_name_card(bigint, text) is
  'One name as the page shows it: its meaning in the page''s language, else in English, and up to two languages it is used in (S1-E3-28).';

/*
 * pick_character_names(): a few names by chance, either with a meaning or without one.
 *
 * Inputs: the kind, a language or null for any, a letter or null for any, whether they say something
 * and how many. Returns: their ids. Errors: none.
 * How: it starts at a random point, reads the next 200 names (going round to the beginning) and
 * takes some of those by chance, so it stays quick with hundreds of thousands of names.
 * Flow: random_character_names() only.
 */
create function public.pick_character_names(
  wanted_kind text, wanted_slug text, wanted_letter text, with_meaning boolean, how_many integer)
returns setof bigint
language plpgsql volatile set search_path = ''
as $$
declare
  start_at double precision := random();
begin
  if wanted_slug is null then
    return query
    select near.id from (
      (select names.id from public.character_names as names
       where names.kind = wanted_kind and names.has_meaning = with_meaning and not names.never_random
         and names.spot >= start_at and (wanted_letter is null or names.letter = wanted_letter)
       order by names.spot limit 200)
      union all
      (select names.id from public.character_names as names
       where names.kind = wanted_kind and names.has_meaning = with_meaning and not names.never_random
         and names.spot < start_at and (wanted_letter is null or names.letter = wanted_letter)
       order by names.spot limit 200)) as near
    order by random() limit how_many;
    return;
  end if;
  return query
  select near.name_id from (
    (select links.name_id from public.character_name_languages as links
     where links.language_slug = wanted_slug and links.kind = wanted_kind
       and links.has_meaning = with_meaning and not links.never_random
       and links.spot >= start_at and (wanted_letter is null or links.letter = wanted_letter)
     order by links.spot limit 200)
    union all
    (select links.name_id from public.character_name_languages as links
     where links.language_slug = wanted_slug and links.kind = wanted_kind
       and links.has_meaning = with_meaning and not links.never_random
       and links.spot < start_at and (wanted_letter is null or links.letter = wanted_letter)
     order by links.spot limit 200)) as near
  order by random() limit how_many;
end;
$$;
comment on function public.pick_character_names(text, text, text, boolean, integer) is
  'Internal: a few names by chance, with or without a meaning; never one marked never_random (S1-E3-28).';

/*
 * random_character_names(): names by chance, for the card, "Surprise me", "Help me pick" and
 * "Show new names".
 *
 * Inputs: the kind ('first' or 'last'), the language of the page, a name language or null for any, a
 * letter or null for any, and how many (1 to 10). Names that say something come first and names
 * without a meaning fill up the rest (Oscar, 31 Dec 2026).
 * Returns: an array of character_name_card(); empty when nothing fits. Errors: none.
 * Who may call it: everybody. Nothing about the caller is kept.
 */
create function public.random_character_names(
  wanted_kind text, wanted_language text, name_language text default null,
  name_letter text default null, how_many integer default 10)
returns jsonb
language plpgsql volatile set search_path = ''
as $$
declare
  asked integer := least(greatest(coalesce(how_many, 10), 1), 10);
  picked bigint[];
begin
  -- Step 1: names that say something.
  picked := array(select public.pick_character_names(wanted_kind, name_language, name_letter, true, asked));
  -- Step 2: the rest without a meaning.
  if cardinality(picked) < asked then
    picked := picked || array(select public.pick_character_names(
      wanted_kind, name_language, name_letter, false, asked - cardinality(picked)));
  end if;
  return coalesce((select jsonb_agg(public.character_name_card(chosen.id, wanted_language) order by chosen.position)
                   from unnest(picked) with ordinality as chosen (id, position)), '[]'::jsonb);
end;
$$;
comment on function public.random_character_names(text, text, text, text, integer) is
  'Names by chance for everybody, those with a meaning first; never one marked never_random and never a first name with a last name (S1-E3-28).';

/*
 * name_language_is_open(): does this language have a page for this kind of name?
 *
 * Inputs: the language and the kind. Returns: true from name_language_minimum() names on, once
 * LANGUAGES wrote its words; for names without a language as soon as there is one. Errors: none.
 * Flow: character_names_page() and character_names_list(): the one place this rule is written.
 */
create function public.name_language_is_open(spoken public.name_languages, wanted_kind text)
returns boolean
language sql immutable set search_path = ''
as $$
  select case wanted_kind when 'first' then spoken.first_names when 'last' then spoken.last_names else 0 end
    >= case when spoken.slug = 'not-known' then 1 else public.name_language_minimum() end
    and (spoken.slug = 'not-known' or spoken.words ? 'en');
$$;
comment on function public.name_language_is_open(public.name_languages, text) is
  'Whether a language has enough names of this kind for a page of its own (S1-E3-28).';

/*
 * name_page_is_worth_listing(): does a page of names say enough for search engines?
 *
 * Inputs: the page and a language of the website. Returns: true when 20 of its names have a meaning
 * in that language or say that nobody is certain, or all of them on a shorter page (Leo, 31 Dec
 * 2026). Errors: none.
 * Flow: character_names_list() for the page's own head, character_name_sitemap_paths().
 */
create function public.name_page_is_worth_listing(listed public.character_name_pages, wanted_language text)
returns boolean
language sql immutable set search_path = ''
as $$
  select coalesce((listed.meanings ->> wanted_language)::integer, 0) + listed.uncertain_names
    >= least(20, listed.names);
$$;
comment on function public.name_page_is_worth_listing(public.character_name_pages, text) is
  'Whether a page of names says enough for search engines in one language of the website (S1-E3-28; Leo, 31 Dec 2026).';

/*
 * character_names_list(): one page of a list of names, from A to Z.
 *
 * Inputs: the kind, the language of the page, the name language, the letter ('' in a language with
 * one list) and the page number.
 * Returns: {"language", "letters": ["a", "a-ring"], "letter", "page", "pages": [{"page",
 * "starts_with"}], "names": [character_name_card()], "is_worth_listing", "has_meanings"}; null when there is no such
 * page. is_worth_listing says whether the page names itself to search engines in this language:
 * 20 of its names have a meaning in it, or all of a shorter page (Leo, 31 Dec 2026). has_meanings
 * says whether any name on it has a meaning, so a page never promises meanings that it doesn't have
 * (Oscar, 1 Jan 2027).
 * Who may call it: everybody. Errors: none.
 */
create function public.character_names_list(
  wanted_kind text, wanted_language text, name_language text, name_letter text default '',
  page_number integer default 1)
returns jsonb
language sql stable set search_path = ''
as $$
  select jsonb_build_object(
    'language', public.name_language_words(spoken, wanted_language),
    'letters', (
      select coalesce(jsonb_agg(first_pages.letter order by first_pages.letter_order, first_pages.letter), '[]'::jsonb)
      from public.character_name_pages as first_pages
      where first_pages.kind = here.kind and first_pages.language_slug = here.language_slug
        and first_pages.page = 1 and first_pages.letter <> ''),
    'letter', here.letter,
    'page', here.page,
    'pages', (
      select jsonb_agg(jsonb_build_object('page', other.page, 'starts_with', other.starts_with) order by other.page)
      from public.character_name_pages as other
      where other.kind = here.kind and other.language_slug = here.language_slug and other.letter = here.letter),
    'names', (
      select jsonb_agg(public.character_name_card(links.name_id, wanted_language) - 'languages' order by links.place)
      from public.character_name_languages as links
      where links.language_slug = here.language_slug and links.kind = here.kind and links.letter = here.letter
        and links.place > (here.page - 1) * public.character_names_page_size()
        and links.place <= here.page * public.character_names_page_size()),
    'is_worth_listing', public.name_page_is_worth_listing(here, wanted_language),
    'has_meanings', here.meanings ? 'en')
  from public.character_name_pages as here
  join public.name_languages as spoken on spoken.slug = here.language_slug
  where here.kind = wanted_kind and here.language_slug = name_language and here.letter = name_letter
    and here.page = page_number and public.name_language_is_open(spoken, wanted_kind);
$$;
comment on function public.character_names_list(text, text, text, text, integer) is
  'One page of 200 names from A to Z with the links to its other pages, for everybody; null when there is no such page (S1-E3-28).';

/*
 * character_names_page(): everything the main page and a language's page need, in one answer.
 *
 * Inputs: the kind, the language of the page, and a name language or null for the main page.
 * Returns: {"language": name_language_words() or null, "languages": [{"slug", "code",
 * "label", "letters": ["a", "a-ring"]}] of every language with a page, "language_count", "has_last_names", "card": one
 * name by chance, one that says something where there is one, "names": ten names by chance, "list":
 * character_names_list() for a language with one list, or for its letters the first letter's page
 * without names, "is_worth_listing", "has_meanings", "has_uncertain"}; null when there are no names yet or no such language.
 * is_worth_listing: ten names of the language say something in this language (Leo, 31 Dec 2026); the
 * main page always does. has_meanings and has_uncertain: any name of the language, or any name at all
 * on the main page, has a meaning or an origin that nobody is certain of; the page speaks of them
 * only then (Oscar and Sasha, 1 Jan 2027). Who may call it: everybody. Errors: none.
 */
create function public.character_names_page(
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
comment on function public.character_names_page(text, text, text) is
  'Everything the main page of names or the page of one language shows, for everybody; null before the names are loaded (S1-E3-28).';

/* ---------- 6. Search engines ---------- */

/*
 * character_name_sitemap_paths(): the addresses of names that search engines may list.
 *
 * Returns: one row for each address and the day it last changed: the main page once, at its plain
 * address (server/sitemap.ts adds its copies in the other languages); a language's page and each list
 * page in every open language of the website where it says enough, with "/ro" in front of any
 * language but English. Errors: none. Flow: sitemap_entries(), step 19.
 */
create function public.character_name_sitemap_paths()
returns table (path text, changed_on date)
language sql stable set search_path = ''
as $$
  with site as (
    select languages.code, case when languages.code = 'en' then '' else '/' || languages.code end as prefix
    from public.languages where public.is_open_interface_language(languages.code)),
  listed as (
    select pages.*, spoken.has_letter_pages from public.character_name_pages as pages
    join public.name_languages as spoken on spoken.slug = pages.language_slug
    where pages.kind = 'first' and public.name_language_is_open(spoken, 'first'))
  -- Step 1: the main page, as soon as there are names.
  select '/character-names', max(listed.updated_at)::date from listed having count(*) > 0
  union all
  -- Step 2: the page of each language with ten names that say something in this language.
  select site.prefix || '/character-names/' || listed.language_slug, max(listed.updated_at)::date
  from listed cross join site
  group by site.prefix, site.code, listed.language_slug
  having sum(coalesce((listed.meanings ->> site.code)::integer, 0) + listed.uncertain_names) >= 10
  union all
  -- Step 3: each page of a letter, and each later page of a list without letters.
  select site.prefix || '/character-names/' || listed.language_slug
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
comment on function public.character_name_sitemap_paths() is
  'The addresses of the names for characters that search engines may list, per language of the website (S1-E3-28; Leo, 31 Dec 2026).';

/*
 * sitemap_entries(): the same list as before, with step 19, the names for characters.
 * Who reads it: refresh_sitemap_rows(), every hour. Errors: none.
 */
CREATE OR REPLACE FUNCTION "public"."sitemap_entries"() RETURNS TABLE("path" "text", "changed_on" "date")
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO ''
    AS $$
  with places as (
    -- Each open market in each of its open languages: "/ro/ro", "/ro/en".
    select listed.country_code, spoken.language_code,
      '/' || lower(listed.country_code) || '/' || spoken.language_code as prefix
    from public.website_places() as listed
    cross join unnest(listed.listed_languages) as spoken (language_code)
  )
  (
    -- Step 1: the home page and the help centre at each place, and Discover. The home page and
    -- Discover change every day.
    select places.prefix, public.romania_today() from places
    union all
    select '/discover', public.romania_today()
    union all
    select places.prefix || '/help', null::date from places
    union all
    -- Step 2: each help page a visitor there can read (in that language or in English), unless
    -- staff hid it (S1-E11-37).
    select places.prefix || '/help/' || live.entry_key, max(live.show_from)
    from places
    join public.cms_live_versions('help_page') as live
      on (live.market_code is null or live.market_code = places.country_code)
      and live.language_code in (places.language_code, 'en')
    where (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
    group by places.prefix, live.entry_key
    union all
    -- Step 3: each landing page with a live version, unless staff hid it (S1-E11-38).
    select places.prefix || '/c/' || pages.slug, live.show_from
    from places
    cross join public.landing_pages as pages
    cross join lateral public.landing_page_live_version(pages.id) as live
    where pages.archived_at is null and live.id is not null
      and (live.content -> 'search' -> 'hidden') is distinct from 'true'::jsonb
      -- S1-E18-21: only at the addresses of the languages the page is complete in.
      and places.language_code = any (live.languages)
    union all
    -- Step 4: public stories: published once, public, for everyone (not a class's), readable on
    -- the web, not deleted and not hidden by a moderator. Every rating alike (S1-E11-36).
    select '/s/' || stories.slug, coalesce(stories.last_chapter_published_at, stories.first_published_at)::date
    from public.stories
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- INDEX-16: every rating, Young Adult and Adult included (Robert, 16 Dec 2026, 18:10 UTC),
      -- and only when the writer's switch allows it, never under 16 (Robert, 3 and 16 Dec 2026).
      and public.story_writer_allows_search(stories.classic_author_id, stories.user_id)
      -- COUNTRY-2: a story hidden in some countries keeps its book page here; readers there see
      -- "Sorry, this book isn't available in your country" (Robert, 27 Nov 2026, 22:17 UTC).
    union all
    -- Step 5 (GROWTH-2, narrowed by GROWTH-4): each readable chapter of a public-domain classic
    -- listed in step 4. A writer's chapters stay out of search (Robert, 26 Nov 2026, 19:45 UTC:
    -- "the chapters of user generated content should not be crawlable, just the book page").
    -- 16+ and 18+ chapters show visitors no text, so they stay out too.
    select '/s/' || stories.slug || '/' || chapters.code,
      coalesce(chapters.edited_at, chapters.first_published_at)::date
    from public.stories
    join public.chapters on chapters.story_id = stories.id
    where stories.first_published_at is not null and stories.deleted_at is null
      and stories.visibility = 'public' and not stories.class_only
      and stories.rating not in ('16_plus', '18_plus')
      and not public.story_app_only_applies(stories.is_app_only)
      and not public.is_moderated_away('story', stories.id)
      -- COUNTRY-2: no chapter of a story hidden anywhere is listed, a classic's included.
      and cardinality(stories.hidden_in_countries) = 0
      and stories.classic_author_id is not null
      and public.chapter_is_readable(chapters.id)
    union all
    -- Step 6 (GROWTH-3): the profile of each adult who shows it to everyone and has a story in
    -- step 4 or a public reading list in step 7. Under-18s never appear here (Robert, 26 Nov
    -- 2026, 15:13 UTC: "Profile for adults").
    select '/u/' || profiles.handle, profiles.updated_at::date
    from public.profiles
    where public.profile_is_searchable(profiles.id)
      and (exists (select 1 from public.stories
                   where stories.user_id = profiles.id and public.story_is_searchable(stories.id))
           or exists (select 1 from public.reading_lists
                      where reading_lists.user_id = profiles.id
                        and public.reading_list_is_searchable(reading_lists.id)))
    union all
    -- Step 7 (GROWTH-3): each public reading list of such an adult with a listed story in it.
    select '/library/lists/' || reading_lists.id, reading_lists.updated_at::date
    from public.reading_lists
    where public.reading_list_is_searchable(reading_lists.id)
    union all
    -- Step 8 (GROWTH-3): each category's See all page, once a listed story is in it.
    select '/discover/c/' || categories.slug, public.romania_today()
    from public.categories
    where exists (select 1 from public.stories
                  where stories.category_id = categories.id and public.story_is_searchable(stories.id))
    union all
    -- Step 9 (GROWTH-4): each live thread in a staff forum or in a fully public space (Robert,
    -- 26 Nov 2026, 19:47 and 19:48 UTC: "public forum threads"; "fully public spaces can be
    -- crawlable and indexable"). Private spaces and classes never appear.
    select '/forums/' || forums.slug || '/' || forum_threads.thread_number,
      forum_threads.last_post_at::date
    from public.forum_threads
    join public.forums on forums.id = forum_threads.forum_id and forums.deleted_at is null
    where forum_threads.deleted_at is null
      and not public.is_moderated_away('forum_thread', forum_threads.id)
      and (forums.space_id is null or public.space_is_searchable(forums.space_id))
    union all
    -- Step 10 (GROWTH-4): each fully public space's own page.
    select '/spaces/' || spaces.slug, spaces.updated_at::date
    from public.spaces
    where public.space_is_searchable(spaces.id)
    union all
    -- Step 11 (GUIDES-3): the writing guides, with the Guides home, their areas and their authors.
    select listed.path, listed.changed_on from public.sitemap_guide_entries() as listed
    union all
    -- Step 12 (SEO-FIX-5): each tag page with at least tag_page_story_minimum() listed stories,
    -- under the tag as first written, so a new tag joins by itself once enough stories use it.
    select '/discover/t/' || public.url_path_segment(tags.name), public.romania_today()
    from public.tags
    where tags.status = 'approved'
      and (select count(*) from public.story_tags
           where story_tags.tag_id = tags.id and public.story_is_searchable(story_tags.story_id))
          >= public.tag_page_story_minimum()
    union all
    -- Step 13 (SEO-FIX-5): each legal document with a live version (terms, privacy notice,
    -- community guidelines and the rest), at /legal/<document>, dated by its newest version.
    select '/legal/' || documents.slug, max(versions.published_at)::date
    from public.legal_documents as documents
    join public.legal_document_versions as versions
      on versions.document_id = documents.id and versions.published_at <= now()
    group by documents.slug
    union all
    -- Step 14 (SEO-FIX-6): each genre page for every age with at least tag_page_story_minimum()
    -- listed stories, so a genre staff add later joins by itself once enough stories use it.
    select '/discover/g/' || genres.slug, public.romania_today()
    from public.genres
    where genres.minimum_rating = 'all_ages'
      and (select count(*) from public.stories
           where stories.genre_slugs @> array[genres.slug] and public.story_is_searchable(stories.id))
          >= public.tag_page_story_minimum()
    union all
    -- Step 15 (MOODS-3): each mood page with at least one listed story (Robert, 17 Dec 2026:
    -- "Google lists them when Google wants").
    select '/discover/m/' || moods.slug, public.romania_today()
    from public.moods
    where exists (select 1 from public.stories
                  where stories.mood_slugs @> array[moods.slug]
                    and public.story_is_searchable(stories.id))
    union all
    -- Step 16 (SAVED-1): each saved-search page with at least one listed story.
    select saved.path, public.romania_today()
    from public.saved_search_paths() as saved
    union all
    -- Step 17 (S1-E11-107): the page of every writing prompt, once a prompt has started. It changes
    -- when a new prompt starts.
    select '/prompts', max(prompts.starts_on)
    from public.writing_prompts as prompts
    where prompts.deleted_at is null and prompts.starts_on <= public.romania_today()
    having count(*) > 0
    union all
    -- Step 18 (S1-E5-17): the page of every classic writer with enough works for a visitor. Google
    -- reads mostly from the United States, so a page that is missing there is not listed.
    select '/authors/' || authors.slug, greatest(authors.updated_at, kept.newest_work_at)::date
    from public.classic_author_totals as kept
    join public.classic_authors as authors on authors.id = kept.author_id
    where kept.country_code = '' and kept.lowest_rating in ('all_ages', '13_plus')
      and not exists (
        select 1 from public.classic_author_totals as american
        where american.author_id = kept.author_id and american.country_code = 'US'
          and (american.lowest_rating is null or american.lowest_rating not in ('all_ages', '13_plus')))
    union all
    -- Step 19 (S1-E3-28): the names for characters, each page in the languages it says enough in.
    select names.path, names.changed_on from public.character_name_sitemap_paths() as names
  );
$$;

/* ---------- 7. Who may call the functions ---------- */

-- Only the loader and the sitemap use these.
revoke all on function public.character_name_letter(text, jsonb), public.order_character_names(text),
  public.write_character_name_pages(), public.refresh_character_names(),
  public.character_name_sitemap_paths() from public, anon, authenticated;
-- Everybody may ask for names, signed in or not. These functions read public tables and keep nothing.
revoke all on function public.character_names_page_size(), public.name_language_minimum(),
  public.name_language_words(public.name_languages, text), public.character_name_card(bigint, text),
  public.pick_character_names(text, text, text, boolean, integer),
  public.random_character_names(text, text, text, text, integer),
  public.name_language_is_open(public.name_languages, text),
  public.name_page_is_worth_listing(public.character_name_pages, text),
  public.character_names_list(text, text, text, text, integer),
  public.character_names_page(text, text, text) from public;
grant execute on function public.character_names_page_size(), public.name_language_minimum(),
  public.name_language_words(public.name_languages, text), public.character_name_card(bigint, text),
  public.pick_character_names(text, text, text, boolean, integer),
  public.random_character_names(text, text, text, text, integer),
  public.name_language_is_open(public.name_languages, text),
  public.name_page_is_worth_listing(public.character_name_pages, text),
  public.character_names_list(text, text, text, text, integer),
  public.character_names_page(text, text, text) to anon, authenticated;

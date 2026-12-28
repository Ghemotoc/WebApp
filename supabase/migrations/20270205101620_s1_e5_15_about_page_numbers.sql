-- S1-E5-15: live numbers at the end of the About us page (Robert, 22 Dec 2026, 20:58 to 21:07 UTC).
--
-- What it is for: the last section of /c/about shows six cards: members, the countries where most
-- members are, works by members, languages to read, classic authors and classic works.
--
-- How it works:
--   pg_cron count-about-page-numbers (every 10 minutes) -> count_about_page_numbers()
--        counts everything once and keeps one line in about_page_numbers_kept
--   the About us page -> about_page_numbers() reads that line, nothing else
--
-- A visitor never starts a count, so the page stays quick with the whole library and many readers.
--
-- Rules it follows:
--   - totals only: no name, no ID and no date of a person is stored or passed on;
--   - a country is kept only from 5 members up, so a small group of people is never pointed at. The
--     smaller ones are left out before the line is written, not when it is read;
--   - who counts as a member and which works count comes from counted_members() and
--     counted_member_works(), as on Staff > Metrics, so both pages show the same.
-- Tests: 719-about-page-numbers.test.sql.

/* ---------- 1. The one stored line ---------- */

create table public.about_page_numbers_kept (
  -- True in the only line there is: a second one would break the key.
  is_only_line boolean not null default true,
  members bigint not null,
  -- [{"country": "SE", "members": 12}, ...]: five at most, the largest first, none below 5 members.
  countries jsonb not null,
  member_works bigint not null,
  languages bigint not null,
  classic_authors bigint not null,
  classic_works bigint not null,
  counted_at timestamptz not null default now(),
  constraint about_page_numbers_kept_pkey primary key (is_only_line),
  constraint about_page_numbers_kept_one_line check (is_only_line)
);

comment on table public.about_page_numbers_kept is
  'kind: platform. The totals of the About us page, one line, written again every 10 minutes; never about a person (S1-E5-15).';

alter table public.about_page_numbers_kept enable row level security;

-- Who: nobody. Why: the numbers leave only through about_page_numbers().
create policy about_page_numbers_kept_no_client on public.about_page_numbers_kept
  for select to service_role using (false);

comment on policy about_page_numbers_kept_no_client on public.about_page_numbers_kept is
  'Allows nobody: the numbers leave only through about_page_numbers() (S1-E5-15).';

revoke all on table public.about_page_numbers_kept from public, anon, authenticated;

/* ---------- 2. The parts that need more than a count ---------- */

/**
 * about_page_countries: the countries where most members are.
 * Returns: a list of country codes with their number of members, the largest first, 5 at most.
 * A country with fewer than 5 members is left out, and so is a member without a country: neither
 * is named or added up anywhere. The Privacy notice says that we count members per country.
 * Who calls it: count_about_page_numbers().
 */
create or replace function public.about_page_countries()
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('country', largest.country_code, 'members', largest.total)
                            order by largest.total desc, largest.country_code), '[]'::jsonb)
  from (
    select profiles.country_code, count(*) as total
    from public.counted_members() as members
    join public.profiles on profiles.id = members.member_id
    where profiles.country_code is not null
    group by profiles.country_code
    -- The lower limit: from 5 members up.
    having count(*) >= 5
    order by count(*) desc, profiles.country_code
    limit 5
  ) as largest;
$$;

comment on function public.about_page_countries() is
  'Internal: the 5 countries with most members, only those with 5 members or more, totals only (S1-E5-15).';

/**
 * about_page_classic_works: how many different classic works are open to read.
 * Returns: the number of works. A translation is left out: a text with a translator, or in another
 * language than the one it was written in. Editions of one work count once.
 * It reads story_row_entries, the short lines of every open story (S1-E5-26), so counting the whole
 * library takes a moment and not minutes.
 * Who calls it: count_about_page_numbers().
 */
create or replace function public.about_page_classic_works()
returns bigint
language sql stable security definer set search_path = ''
as $$
  select count(distinct entries.first_edition_id)
  from public.story_row_entries as entries
  left join public.classic_works as works on works.story_id = entries.story_id
  where entries.is_classic
    and works.translator_name is null
    -- A classic without details yet is taken as an original.
    and (works.story_id is null
         or public.is_language_of_original(entries.language_code, works.original_language));
$$;

comment on function public.about_page_classic_works() is
  'Internal: classic works open to read, each once, without translations (S1-E5-15).';

/* ---------- 3. The job that counts ---------- */

/**
 * count_about_page_numbers: counts the six numbers and replaces the stored line.
 * Who calls it: the pg_cron job below, and this file once, so the page has numbers from the start.
 * What can go wrong: a count that fails leaves the older line in place, and after a day
 * about_page_numbers() stops showing it.
 */
create or replace function public.count_about_page_numbers()
returns void
language sql security definer set search_path = ''
as $$
  insert into public.about_page_numbers_kept as kept
    (is_only_line, members, countries, member_works, languages, classic_authors, classic_works, counted_at)
  values (
    true,
    (select count(*) from public.counted_members()),
    public.about_page_countries(),
    (select count(*) from public.counted_member_works()),
    -- "pt-BR" is Portuguese: the part before the hyphen counts, so a language counts once.
    (select count(distinct split_part(lower(entries.language_code), '-', 1))
     from public.story_row_entries as entries),
    -- "Anonymous" and other collections are no author.
    (select count(distinct stories.classic_author_id)
     from public.story_row_entries as entries
     join public.stories on stories.id = entries.story_id
     join public.classic_authors as authors on authors.id = stories.classic_author_id
     where entries.is_classic and not authors.is_collection),
    public.about_page_classic_works(),
    now())
  on conflict (is_only_line) do update set
    members = excluded.members, countries = excluded.countries, member_works = excluded.member_works,
    languages = excluded.languages, classic_authors = excluded.classic_authors,
    classic_works = excluded.classic_works, counted_at = excluded.counted_at;
$$;

comment on function public.count_about_page_numbers() is
  'Internal: counts the About us numbers and replaces the stored line; pg_cron runs it every 10 minutes (S1-E5-15).';

/* ---------- 4. What the page reads ---------- */

/**
 * about_page_numbers: the numbers of the About us page.
 * Returns: {"members", "countries", "member_works", "languages", "classic_authors",
 * "classic_works"}, or null when there is nothing right to show: no count yet, a count older than a
 * day, or a number that is 0. The page then leaves the section out.
 * Who may call it: everyone, signed in or not, because it is a public page and these are totals.
 */
create or replace function public.about_page_numbers()
returns jsonb
language sql stable security definer set search_path = ''
as $$
  select jsonb_build_object(
    'members', kept.members,
    'countries', kept.countries,
    'member_works', kept.member_works,
    'languages', kept.languages,
    'classic_authors', kept.classic_authors,
    'classic_works', kept.classic_works)
  from public.about_page_numbers_kept as kept
  where kept.counted_at > now() - interval '1 day'
    and least(kept.members, kept.member_works, kept.languages,
              kept.classic_authors, kept.classic_works) > 0;
$$;

comment on function public.about_page_numbers() is
  'The totals at the end of the About us page, for everyone: stored numbers only, countries from 5 members up; null when there is nothing right to show (S1-E5-15).';

/* ---------- 5. Who may call what ---------- */

revoke all on function public.about_page_countries() from public, anon, authenticated;
revoke all on function public.about_page_classic_works() from public, anon, authenticated;
revoke all on function public.count_about_page_numbers() from public, anon, authenticated;
revoke all on function public.about_page_numbers() from public;
grant execute on function public.about_page_numbers() to anon, authenticated;

/* ---------- 6. The first count, then every 10 minutes ---------- */

select public.count_about_page_numbers();
-- At minutes 6, 16, 26 and so on, after the job that writes story_row_entries.
select cron.schedule('count-about-page-numbers', '6-59/10 * * * *',
  'select public.count_about_page_numbers();');

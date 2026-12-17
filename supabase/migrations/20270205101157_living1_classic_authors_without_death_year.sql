/*
 * Migration: a classic's author may have no year of death (story LIVING-1; Robert's decision
 * card, 16 Dec 2026, 19:44 UTC, in the classics loader thread: every fully official national
 * anthem goes on the platform, and a modern anthem credits its real lyricist as the author).
 *
 * Why: classic_authors.died_year was required, because every classic so far was public domain
 * by its author's death. An anthem's lyricist may still be alive, or not known at all
 * ("Unknown lyricist"), so the year is now left empty for them.
 * Who calls it: Supabase applies it on main. What reads the column next: the loader
 * (scripts/classics/load-classic.sql, which writes "author_died": null as an empty year),
 * Staff › Classics (prints the name with no "(died …)") and classic_free_markets(), which
 * answers null ("can't say") for the life-plus-70 markets without the author's year.
 *
 * What it does:
 *   1. died_year accepts null. The check on the year (−3000 to 2100, never 0) still holds for
 *      every year that is given.
 *   2. admin_add_classic_author() keeps one name to one year and counts "no year" as a value of
 *      its own: a name listed with no year can't be added again with a year, nor the other way
 *      round (it compared with <>, which says nothing when one side is null).
 * Safe to run twice: dropping a not-null that is already gone and replacing a function are
 * both no-ops the second time.
 */

-- Step 1: the year becomes optional.
alter table public.classic_authors alter column died_year drop not null;

comment on column public.classic_authors.died_year is
  'The year the author died, negative before Christ; null for a living or unknown author, such as a modern anthem''s lyricist (LIVING-1, Robert, 16 Dec 2026).';

/**
 * admin_add_classic_author: finds or adds a classic's author for Staff › Classics and the
 * research-list import (S1-E11-16).
 *
 * Inputs: author_name (spaces tidied, ş and ţ fixed), died (the year of death, or null when
 * the author is alive or unknown, LIVING-1).
 * Returns: the author's id.
 * Errors: 42501 for anyone who isn't classics staff; check_violation author_died_year_differs
 * when the name is already listed with another year, null counting as its own value; the
 * table's checks refuse a blank name or an impossible year.
 */
create or replace function public.admin_add_classic_author(author_name text, died integer)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  clean_name text := public.normalise_romanian_letters(regexp_replace(btrim(coalesce(author_name, '')), '\s+', ' ', 'g'));
  existing public.classic_authors;
  new_id uuid;
begin
  perform public.require_classics_staff();
  -- Step 1: the same name (ignoring case) is the same author, if the year agrees. "No year"
  -- agrees only with "no year" (LIVING-1), so is distinct from, not <>.
  select * into existing from public.classic_authors where lower(classic_authors.name) = lower(clean_name);
  if found then
    if existing.died_year is distinct from died then
      raise exception 'This author is already listed with another year of death.'
        using errcode = 'check_violation', hint = 'author_died_year_differs';
    end if;
    return existing.id;
  end if;
  -- Step 2: a new author; the table's checks refuse a blank name or an impossible year.
  insert into public.classic_authors (name, died_year) values (clean_name, died) returning id into new_id;
  perform public.log_staff_action('classics.author_added', 'classic_authors', new_id::text, null, null,
    null, jsonb_build_object('name', clean_name, 'died_year', died));
  return new_id;
end;
$$;

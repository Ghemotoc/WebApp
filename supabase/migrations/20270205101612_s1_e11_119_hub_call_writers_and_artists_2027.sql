/*
 * Migration: one call for submissions on the Writers' hub, the Writers' & Artists' Short Story
 * Competition 2027 (story S1-E11-119; NEWS thread, 28 Dec 2026).
 *
 * Why a migration: it needs nobody to type it in on the staff page. Staff change or delete it at
 * /staff/hub like any other call (GAPS-12d).
 * Facts, read on the organiser's page on 28 Dec 2026: free, open to all ages and nationalities, a
 * short story for adult readers of at most 2,000 words on the theme of celebration, one entry each,
 * a free account on the organiser's site is needed, entries close before midnight on 12 February
 * 2027, and the winner gets a place on a residential writing week.
 * Why is_paid is false: the prize is a course place, not a fee for the work.
 * Who runs it: Supabase's GitHub integration when main changes. Running it again adds nothing.
 */
insert into public.submission_calls
  (title_ro, title_en, details_ro, details_en, link_url, closes_on, is_paid)
select
  'Concursul de povestiri Writers’ & Artists’ 2027',
  'Writers’ & Artists’ Short Story Competition 2027',
  'O povestire pentru cititori adulți, de cel mult 2.000 de cuvinte, pe tema „celebration” (sărbătoare). Înscrierea e gratuită, la orice vârstă, cu o singură povestire. Premiul e un loc la o săptămână de scriere Arvon.',
  'A short story for adult readers, up to 2,000 words, on the theme of celebration. Free to enter at any age, one story each. The prize is a place on an Arvon writing week.',
  'https://www.writersandartists.co.uk/competitions/writers-artists-short-story-competition-2027',
  date '2027-02-12', false
where not exists (
  select 1 from public.submission_calls
  where submission_calls.link_url = 'https://www.writersandartists.co.uk/competitions/writers-artists-short-story-competition-2027'
);

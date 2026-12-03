/*
 * Migration: rewrites the About us page's "Who can join?" answer for open sign-up (bundle
 * SIGNUP-2; Robert, 2 Dec 2026, and 3 Dec 2026, 16:33 UTC: "Everybody from any country can join
 * without joining the waiting list").
 *
 * Why: open sign-up (PR #780, migration ..._open_signup_pro.sql) turned the invitation and the
 * waiting list off, but the About us page (ABOUT-1) still said only people with an invitation
 * can join and pointed everyone else to the waiting list.
 * What changes, in English and Romanian, in the questions block only:
 *   - en: "For now, people with an invitation. Everyone else can join the waiting list." becomes
 *         "Anyone 18 or over, from any country, with no invitation.", and the link
 *         "Join the waiting list" becomes "Join";
 *   - ro: the same two swaps in Romanian.
 * 18 or over because adults_only stays on until the age check and parental consent exist.
 * Only the seeded version changes (user_id null: never saved by an admin), and only where the
 * exact seeded words are still there, so wording staff already wrote in Staff › Website stays.
 * Running it twice, or on a database where the words are gone, changes nothing.
 * Who reads the result: the About us page (/about) through the published landing page views.
 */

/**
 * pg_temp.swap_about_words: replaces one exact piece of text in the seeded About us versions.
 * A temporary function, gone when the migration's session ends. "create or replace", because
 * every migration runs in the same database session.
 * Inputs: the words as seeded and the new words. Neither holds a quote mark or a backslash,
 * so editing the JSON as text keeps it valid.
 * Errors: none of its own; a version with no match is left alone.
 */
create or replace function pg_temp.swap_about_words(seeded_words text, new_words text)
returns void
language sql
as $$
  update public.landing_page_versions about_version
  set content = replace(about_version.content::text, seeded_words, new_words)::jsonb,
      updated_at = now()
  from public.landing_pages about_page
  where about_page.id = about_version.page_id
    and about_page.slug = 'about'
    and about_version.user_id is null
    and strpos(about_version.content::text, seeded_words) > 0;
$$;

-- English: the answer, then its link.
select pg_temp.swap_about_words(
  'For now, people with an invitation. Everyone else can join the waiting list.',
  'Anyone 18 or over, from any country, with no invitation.'
);
select pg_temp.swap_about_words('[Join the waiting list](/sign-up)', '[Join](/sign-up)');

-- Romanian: the answer, then its link, with ș and ț.
select pg_temp.swap_about_words(
  'Deocamdată, cei care au o invitație. Ceilalți se pot trece pe lista de așteptare.',
  'Oricine are 18 ani sau peste, din orice țară, fără invitație.'
);
select pg_temp.swap_about_words('[Intră pe lista de așteptare](/sign-up)', '[Înscrie-te](/sign-up)');

drop function pg_temp.swap_about_words(text, text);

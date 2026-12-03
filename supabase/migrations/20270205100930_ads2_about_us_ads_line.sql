/*
 * Migration: rewrites the About us page's ads line (bundle ADS-2; Robert, 2 Dec 2026: ads are
 * never personalised, anywhere, and the old "no ads for anyone under 16" promise is dropped).
 *
 * Why: the 2 Dec 2026 decision shows non-personalised ads to logged-out visitors, free and Pro
 * members and under-16s alike, and never in class spaces or for Premium members. The About us
 * page (ABOUT-1) still promised "No ads at all in class spaces or for anyone under 16", which is
 * no longer true, so the public copy must stop saying it.
 * What changes, in English and Romanian, on the "No tracking ads" card only:
 *   - en: "...No ads at all in class spaces or for anyone under 16." becomes
 *         "...Ads are never personalised, and there are none in class spaces."
 *   - ro: the same sentence in Romanian.
 * Only the seeded version changes (user_id null: never saved by an admin), and only where the
 * exact seeded sentence is still there, so wording staff already wrote in Staff › Website stays.
 * Running it twice, or on a database where the sentence is gone, changes nothing.
 * Not changed here: the ad-serving rule itself (network_ads_barred(), S1-E12-04) still keeps ads
 * from under-16s; changing what is served is a separate builder story.
 * Who reads the result: the About us page (/about) through the published landing page views.
 */

/**
 * pg_temp.swap_about_sentence: replaces one exact sentence in the seeded About us versions.
 * A temporary function, gone when the migration's session ends.
 * Inputs: the sentence as seeded and the new sentence. Neither holds a quote mark or a
 * backslash, so editing the JSON as text keeps it valid.
 * Errors: none of its own; a version with no match is left alone.
 */
create or replace function pg_temp.swap_about_sentence(seeded_sentence text, new_sentence text)
returns void
language sql
as $$
  update public.landing_page_versions version
  set content = replace(version.content::text, seeded_sentence, new_sentence)::jsonb,
      updated_at = now()
  from public.landing_pages page
  where page.id = version.page_id
    and page.slug = 'about'
    and version.user_id is null
    and strpos(version.content::text, seeded_sentence) > 0;
$$;

-- English: the card's second sentence.
select pg_temp.swap_about_sentence(
  'No ads at all in class spaces or for anyone under 16.',
  'Ads are never personalised, and there are none in class spaces.'
);

-- Romanian: the same sentence, with ș and ț.
select pg_temp.swap_about_sentence(
  'Fără reclame în spațiile claselor sau pentru cei sub 16 ani.',
  'Reclamele nu sunt niciodată personalizate și nu apar în spațiile claselor.'
);

drop function pg_temp.swap_about_sentence(text, text);

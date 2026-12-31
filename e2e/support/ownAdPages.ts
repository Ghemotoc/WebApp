/**
 * Rests our own contest and campaign pages while a browser test looks at network ads.
 *
 * Why: an open contest or campaign page is one of our own ads, and our own ads come before the
 * network's (fill_ad_slot(), story S1-E12-05). A page that opens on a planned day, like the Oz page
 * on 1 January 2027, would otherwise change what such a test sees from that day on.
 * Who uses it: e2e/ad-network.spec.ts, e2e/epic-s1-e12.spec.ts and any later spec that expects a
 * network ad.
 * Where it goes: the specs run this SQL through runSql() in ./database.
 */

/** The day that marks a page as rested by a test, so only those pages are opened again. */
const restedByTest = "timestamp '2000-01-01 00:00:00' at time zone 'UTC'";

/** SQL that puts every open contest and campaign page away. Run it in the test's set-up. */
export const restOwnAdPagesSql = `
  update public.landing_pages set archived_at = ${restedByTest}
  where archived_at is null and page_type in ('contest', 'campaign');`;

/** SQL that opens exactly those pages again. Run it in the test's clean-up. */
export const reopenOwnAdPagesSql = `
  update public.landing_pages set archived_at = null where archived_at = ${restedByTest};`;

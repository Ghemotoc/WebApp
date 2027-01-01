/**
 * The Writers' hub and the Resources page in a real browser (bundle G9 WRITING, part a; Robert,
 * 9 Nov 2026, 12:09 and 12:11 UTC).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - signed in, the logo leads to /hub, the signed-in home: its heading, the contests block, the
 *   writing guides staff picked for Home (GUIDES-5) and the tools; the Writers' hub lists the
 *   guides picked for it, with "Guides" opening the Guides home (HUBMATCH-4);
 * - an open contest's card shows the landing page's picture with its alt text and how many
 *   entries count, without a sideways scroll at phone width (GAPS-12a);
 * - the avatar menu has Resources, which lists the twenty-one how-to guides from the CMS and the
 *   writers' rights page, and a guide opens as its help page;
 * - signed out, /hub, its contests and its learning path offer Join free and Log in, and both come
 *   back to the same page (S1-E21-01);
 * - the Contests heading's "Contests and results" link opens /hub/contests, with the open contests
 *   and the published results; signed out it shows the results and the two ways in (NEWLOOK-3c, S1-E21-01);
 * - both pages have no serious axe issue and no sideways scroll at 390, 768 and 1440 px, in light
 *   and night, Romanian and English (CLAUDE.md rules 9 and 21), and no doodle is drawn.
 * Test data: a throwaway account of its own, because the axe views change the account's language
 * and other specs rely on the seed personas' languages; removed afterwards. The guides are the
 * help pages the G9a migration publishes; the picked writing guides are the launch guides the
 * GUIDES-6 migration publishes. Which contests are open depends on what other specs
 * set up, so the first test checks the contests block is there, not what it lists (the database
 * test 317-writers-hub covers the list). The cover test makes its own contest in SQL for
 * adult_writer, with a picture the admin persona uploads; removed afterwards.
 */
import { randomUUID } from 'node:crypto';

import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView } from './support/accessibility';
import { memberHomeAddressPattern } from './support/homeAddress';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { makeTestClient, signInPersona, useSessionInBrowser } from './support/personas';
import { createTestAccount, removeTestAccount } from './support/testAccounts';

const password = 'writers hub secret passphrase';
const stamp = Date.now();
const account = { email: `writers-hub-${stamp}@example.com`, handle: `hub.${stamp}` };

/** A 1 by 1 pixel PNG, small enough to upload in a moment. */
const tinyPng = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
  'base64',
);

const writerId = '00000000-0000-4000-8000-000000000001';

/** Removes the cover test's contest, its landing page and its picture, and puts settings back. */
const coverCleanUpSql = `
  delete from public.contest_entries where contest_id in (select contests.id from public.contests
    join public.landing_pages on landing_pages.id = contests.landing_page_id where landing_pages.slug = 'hub-cover-e2e');
  delete from public.contests where landing_page_id in (select id from public.landing_pages where slug = 'hub-cover-e2e');
  delete from public.landing_page_versions where page_id in (select id from public.landing_pages where slug = 'hub-cover-e2e');
  delete from public.picture_checks where kind = 'landing_picture'
    and path like (select id::text from public.landing_pages where slug = 'hub-cover-e2e') || '/%';
  delete from public.landing_pages where slug = 'hub-cover-e2e';
  update public.feature_flags set is_enabled = false where key = 'picture_uploads';
  update public.profiles set locale = 'ro' where id = '${writerId}';`;

/**
 * Makes an open contest for adults in Romania whose live landing page has an approved picture
 * in its hero, and one entry that counts.
 */
async function seedContestWithCover(): Promise<void> {
  // Step 1: the landing page, with uploads on so the admin can add its picture.
  runSql(`${coverCleanUpSql}
    update public.feature_flags set is_enabled = true where key = 'picture_uploads';
    insert into public.landing_pages (slug, page_type) values ('hub-cover-e2e', 'contest');`);
  const pageId = runSql(`select id from public.landing_pages where slug = 'hub-cover-e2e';`).trim();
  // Step 2: the admin uploads the file and registers it, as the editor does.
  const { client } = await signInPersona('admin');
  const path = `${pageId}/${randomUUID()}.png`;
  const upload = await client.storage
    .from('landing-pictures')
    .upload(path, tinyPng, { contentType: 'image/png' });
  if (upload.error !== null) throw new Error(`Could not upload: ${upload.error.message}`);
  const registered = await client.rpc('register_landing_picture', { target_path: path });
  if (registered.error !== null) throw new Error(`Could not register: ${registered.error.message}`);
  // Step 3: a moderator approves it (by SQL; the queue has its own tests), the page goes live
  // with it, and the contest opens with one entry.
  runSql(`
    update public.picture_checks set status = 'approved' where id = '${String(registered.data)}';
    insert into public.landing_page_versions (page_id, status, content, show_from, published_at)
    values ('${pageId}', 'published', jsonb_build_object('theme', 'gold', 'blocks', jsonb_build_array(
      jsonb_build_object('id', 'h', 'kind', 'hero', 'picture_id', '${String(registered.data)}',
        'ro', '{"title": "Povești de iarnă", "intro": "", "alt": "O fereastră ninsă"}'::jsonb,
        'en', '{"title": "Winter stories", "intro": "", "alt": "A snowy window"}'::jsonb))),
      public.romania_today(), now());
    insert into public.contests (landing_page_id, name_ro, name_en, entries_open_on, entries_close_on,
      results_on, age_groups, market_codes, language_codes, what_counts_ro, what_counts_en, word_limit,
      prize_ro, prize_en, prize_delivered_by, judges, opened_at)
    values ('${pageId}', 'Povești de iarnă', 'Winter stories', public.romania_today() - 1,
      public.romania_today() + 10, public.romania_today() + 20, '{18_plus}', '{RO}', '{ro,en}',
      'O povestire', 'A short story', 3000, 'O carte', 'A book', 'The organiser', 'The team', now());
    insert into public.contest_entries (user_id, contest_id, story_id)
    select '${writerId}', contests.id, '00000000-0000-4000-9000-000000000001'
    from public.contests where landing_page_id = '${pageId}';
    update public.profiles set locale = 'en' where id = '${writerId}';`);
}

/** A browser signed in as the throwaway account. */
async function openSignedIn(browser: Browser): Promise<Page> {
  // Step 1: sign in through the API, as the other specs do, so no form is involved.
  const client = makeTestClient();
  const { data, error } = await client.auth.signInWithPassword({ email: account.email, password });
  if (error !== null || data.session === null)
    throw new Error(`Could not sign in: ${error?.message}`);
  // Step 2: hand the session to a fresh browser context.
  const context = await browser.newContext();
  await useSessionInBrowser(context, data.session);
  return context.newPage();
}

/** What each page of the hub says to a visitor, in Romanian, as the browser opens (S1-E21-01). */
const visitorPages = [
  { address: '/hub', line: 'Concursuri, ghiduri și unelte de scris pentru membri.' },
  { address: '/hub/contests', line: 'Membrii văd aici concursurile deschise.' },
  { address: '/hub/path?day=3', line: 'Membrii pot urma aici cele șapte zile.' },
] as const;

test.describe('the Writers’ hub and Resources (G9a)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    createTestAccount(account.email, password, account.handle);
  });
  test.afterAll(() => {
    removeTestAccount(account.email);
  });

  test('signed in, the logo opens Home, which points to the hub with its guides and tools', async ({
    browser,
  }) => {
    const page = await openSignedIn(browser);
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/discover');
    // Step 1: the logo in the top bar leads to the member's own Home at "/" (user story 1.1).
    await page.getByRole('banner').getByRole('link').first().click();
    await expect(page).toHaveURL(memberHomeAddressPattern);
    // NEWLOOK-3 (board A01): the greeting names the part of the day.
    await expect(
      page.getByRole('heading', { level: 1, name: /^Good (morning|afternoon|evening)/ }),
    ).toBeVisible();
    // Step 2: a new writer has no draft, so the yellow Writing card offers "Start a story".
    const writing = page.getByRole('region', { name: 'Nothing in progress' });
    await expect(writing.getByRole('link', { name: 'Start a story' })).toHaveAttribute(
      'href',
      '/write/new',
    );
    // Step 3: the side column points to the Writers' hub, with this week's prompt.
    const hubCard = page.getByRole('region', { name: 'Writers’ hub' });
    await expect(hubCard.getByRole('link', { name: 'Open', exact: true })).toHaveAttribute(
      'href',
      '/hub',
    );
    await expect(hubCard.getByText('Prompt of the week')).toBeVisible();
    // Step 4: the tools live on the Writers' hub at /hub (board A03), not on Home; its "Writing
    // guides" lists the hub's picks and "Guides" opens the Guides home (GUIDES-5, HUBMATCH-4).
    await page.goto('/hub');
    const hubGuides = page.getByRole('region', { name: 'Writing guides' });
    await expect(
      hubGuides.getByRole('link', { name: 'How to come up with a story idea' }),
    ).toBeVisible();
    await expect(hubGuides.getByRole('link', { name: 'Guides', exact: true })).toHaveAttribute(
      'href',
      /\/guides$/,
    );
    // The footer has a Story Atlas link too (NEWLOOK-2), so the check stays inside the page.
    await expect(page.locator('#main').getByRole('link', { name: /Story Atlas/ })).toHaveAttribute(
      'href',
      '/plan',
    );
    await expectNoDoodles(page);
    await page.context().close();
  });

  test('an open contest is on the hub and its picture on its own page', async ({ browser }) => {
    await seedContestWithCover();
    try {
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      await page.setViewportSize({ width: 390, height: 900 });
      // NEWLOOK-3 (boards A01 and A03): Home no longer draws contest cards; the hub lists the
      // open contests in words, and the picture stays on the contest's own page.
      await page.goto('/hub');
      await expect(page.getByText(/^(Winter stories|Povești de iarnă)$/).first()).toBeVisible();
      await page.goto('/c/hub-cover-e2e');
      const cover = page.getByRole('img', { name: /A snowy window|O fereastră ninsă/ }).first();
      await expect(cover).toBeVisible();
      await expect.poll(() => cover.evaluate((img: HTMLImageElement) => img.naturalWidth)).toBe(1);
      // Nothing scrolls sideways at phone width on the hub.
      await page.goto('/hub');
      const overflow = await page.evaluate(
        () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
      );
      expect(overflow).toBeLessThanOrEqual(0);
      await context.close();
    } finally {
      runSql(coverCleanUpSql);
    }
  });

  test('the hub shows the writer’s last 7 days in four numbers', async ({ browser }) => {
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
    const page = await context.newPage();
    await page.setViewportSize({ width: 390, height: 900 });
    await page.goto('/hub');
    const week = page.getByRole('region', { name: 'Săptămâna aceasta' });
    await expect(week).toBeVisible();
    // The seed writer reads in Romanian. Each number sits over its words, or "fewer than 5" when
    // it comes from under 5 people. The words are board A03's (NEWLOOK-3c): notes and followers
    // may carry a second count ("comentarii, 18 pe paragrafe", "urmăritori, 147 în total");
    // new followers carry a plus sign ("+9").
    const labels = [
      /^capitole publicate$/,
      /^lecturi noi$/,
      /^comentarii(, .+ pe paragrafe)?$/,
      /^urmăritori(, .+ în total)?$/,
    ];
    const terms = week.locator('dt');
    await expect(terms).toHaveCount(labels.length);
    for (const [index, label] of labels.entries()) {
      await expect(terms.nth(index)).toHaveText(label);
      await expect(week.locator('dd').nth(index)).toHaveText(/^(\+?\d[\d,.]*|mai puțin de 5)$/);
    }
    // Board A03 has no "in the last 7 days" line any more.
    await expect(week.getByText('în ultimele 7 zile')).toHaveCount(0);
    await expect(week.getByRole('link', { name: 'Toate cifrele' })).toHaveAttribute(
      'href',
      '/write/stats',
    );
    // Nothing scrolls sideways at phone width with the card in.
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(overflow).toBeLessThanOrEqual(0);
    await context.close();
  });

  test('the avatar menu opens Resources, which lists every guide and opens one', async ({
    browser,
  }) => {
    const page = await openSignedIn(browser);
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/hub');
    // Step 1: Resources sits in the avatar menu.
    await page.getByRole('button', { name: 'Account and settings' }).click();
    await page.locator('#account-menu-panel').getByRole('link', { name: 'Resources' }).click();
    await expect(page).toHaveURL(/\/resources$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Resources' })).toBeVisible();
    // Step 2: writers' rights links to its own page; the guides list holds all
    // twenty-one: the first fifteen and the six of 23 Dec 2026 (S1-E11-12, HELP-NEW-1).
    await expect(page.getByRole('link', { name: 'Read writers’ rights in full' })).toHaveAttribute(
      'href',
      '/help/writers-rights',
    );
    const guideLinks = page.locator('a[href^="/help/how-to-"]');
    await expect(guideLinks).toHaveCount(21);
    // Step 3: a guide opens as its help page, with numbered steps.
    await page.getByRole('link', { name: /Block someone/ }).click();
    await expect(page).toHaveURL(/\/help\/how-to-block-someone$/);
    await expect(page.getByRole('main').locator('ol li').first()).toBeVisible();
    await expectNoDoodles(page);
    await page.context().close();
  });

  for (const { address, line } of visitorPages) {
    test(`signed out, ${address} offers Join free and Log in`, async ({ page }) => {
      await page.goto(address);
      const main = page.getByRole('main');
      await expect(main.getByText(line)).toBeVisible();
      // Both come back to the page the visitor was on.
      const next = encodeURIComponent(address);
      await expect(main.getByRole('link', { name: 'Înscrie-te gratuit' })).toHaveAttribute(
        'href',
        `/sign-up?next=${next}`,
      );
      await expect(main.getByRole('link', { name: 'Conectează-te' })).toHaveAttribute(
        'href',
        `/sign-in?next=${next}`,
      );
    });
  }

  test('the hub’s Contests and results link opens every contest and the results', async ({
    browser,
  }) => {
    // Board A03 (NEWLOOK-3c): the link at the right of the Contests heading. The account reads
    // Romanian here: the account's own language wins over the browser's, and the earlier tests
    // leave it in English, so set it rather than depend on the order the tests ran in.
    runSql(`update public.profiles set locale = 'ro' where handle = '${account.handle}';`);
    const page = await openSignedIn(browser);
    // Errors the page throws, so a broken render says why instead of only timing out.
    const pageErrors: string[] = [];
    page.on('pageerror', (error) => pageErrors.push(error.message));
    await page.goto('/hub');
    const contests = page.getByRole('region', { name: 'Concursuri', exact: true });
    await expect(contests)
      .toBeVisible()
      .catch((error: Error) => {
        throw new Error(`${error.message}\nPage errors: ${pageErrors.join(' | ') || 'none'}`);
      });
    await contests.getByRole('link', { name: 'Concursuri și rezultate' }).click();
    await expect(page).toHaveURL(/\/hub\/contests$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Concursuri și rezultate' }))
      .toBeVisible()
      .catch((error: Error) => {
        throw new Error(`${error.message}\nPage errors: ${pageErrors.join(' | ') || 'none'}`);
      });
    await expect(page.getByRole('heading', { name: 'Deschise pentru înscrieri' })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Rezultate', exact: true })).toBeVisible();
    await expectNoDoodles(page);
    await page.context().close();
  });

  test('signed out, Contests and results shows the results and no open contests', async ({
    page,
  }) => {
    await page.goto('/hub/contests');
    await expect(page.getByRole('heading', { name: 'Rezultate', exact: true })).toBeVisible();
    await expect(page.getByRole('heading', { name: 'Deschise pentru înscrieri' })).toHaveCount(0);
  });

  for (const view of everyView(['/hub', '/resources', '/hub/contests'])) {
    test(`no serious axe issue on ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      // The account's language wins over the browser's once the page reads it, so the view's
      // language goes on the account too; otherwise a Romanian view could switch to English.
      runSql(
        `update public.profiles set locale = '${view.language}' where handle = '${account.handle}';`,
      );
      const page = await openSignedIn(browser);
      await checkScreen(page, view);
      await page.context().close();
    });
  }
});

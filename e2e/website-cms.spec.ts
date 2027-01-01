/**
 * The website CMS and the public home page in a real browser (stories S1-E11-06, S1-E11-10,
 * S1-E11-12 and S1-E5-08).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor sees the CMS home page (hero with its age line, questions) and opens a question;
 * - an admin changes the English line under the headline, sees the counter, publishes, and a
 *   visitor reading in English sees it; the publish is in the audit log (S1-E11-06);
 * - an empty field stops the publish with the field named (criterion 5);
 * - an admin publishes a notice; it shows on every page, and closing it hides it on that
 *   device, in a new tab too (S1-E11-10);
 * - a notice for members shows to a signed-in member only, across the whole page (NOTICE-1);
 * - Help lists the seeded pages and opens one (S1-E11-12);
 * - a moderator who types the address is told the page isn't theirs;
 * - the home page, Help and Staff › Website pass axe at 390, 768 and 1440 px.
 * Test data: the seeded version 1. Everything this spec publishes is deleted afterwards, so the
 * seeded copy is live again for the other specs.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** Opens an address in a language, as a persona or as a visitor. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName | null,
  address: string,
  language: 'en' | 'ro' = 'en',
): Promise<Page> {
  const context = await browser.newContext();
  if (persona !== null) {
    runSql(`update public.profiles set locale = '${language}' where handle = '${persona}';`);
    await useSessionInBrowser(context, (await signInPersona(persona)).session);
  }
  await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
    LANGUAGE_STORAGE_KEY,
    language,
  ] as const);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('Website CMS (S1-E11-06, S1-E11-10, S1-E11-12, S1-E5-08)', () => {
  test.describe.configure({ mode: 'serial' });
  test.afterAll(() => {
    runSql(`
      delete from public.cms_versions where user_id is not null;
      update public.profiles set locale = 'ro' where handle in ('admin', 'owner', 'moderator');`);
  });

  test('a visitor reads the home page from the CMS', async ({ browser }) => {
    const page = await openAs(browser, null, '/', 'ro');
    await expect(page.getByRole('heading', { level: 1 })).toHaveText(
      'Citește mai mult. Scrie mai mult. Discută cu lumea.',
    );
    // The note under the buttons comes from the CMS too; the safety lines it replaced are no
    // longer drawn on the landing (NEWLOOK-3b, board A02). HEADLINE-1 (…101044) made it
    // "Gratuit la citit și scris." and S1-E11-85 "Cititul și scrisul sunt gratuite.". AGEFREE-2
    // (…101045) made the "Start in 3 steps" first step say the minimum age differs by country,
    // since public copy names no fixed age.
    await expect(page.getByText('Cititul și scrisul sunt gratuite.').first()).toBeVisible();
    await expect(
      page.getByText('Vârsta minimă diferă de la o țară la alta.', { exact: false }).first(),
    ).toBeVisible();
    // The questions open one at a time. LANDING-FIX-1a (…101129) halved the answer, and
    // COPY-SKILLS-2 (…101257) made it a quotable answer that names what it is.
    await page.getByText('Ce e un spațiu de clasă?').click();
    await expect(
      page.getByText('Un spațiu de clasă e un spațiu privat pentru o singură clasă.', {
        exact: false,
      }),
    ).toBeVisible();
  });

  test('an admin publishes a new line and visitors see it, logged', async ({ browser }) => {
    const page = await openAs(browser, 'admin', '/staff/website');
    await expect(page.getByRole('heading', { level: 1, name: 'Website' })).toBeVisible();
    // The shared page opens in English, the main language (LOCALISE-1).
    await expect(page.getByRole('radio', { name: 'English' })).toBeChecked();
    const lede = page.getByRole('textbox', { name: 'Line under the headline' });
    await expect(lede).toHaveValue(/^Write and publish stories/);
    // Step 1: an empty field stops the publish, named.
    await lede.fill('');
    await page.getByRole('button', { name: 'Publish' }).click();
    await expect(page.getByText('Fix these fields before publishing')).toBeVisible();
    await expect(page.getByText('Line under the headline: Fill this in.')).toBeVisible();
    // Step 2: a new line, with its counter, goes live today.
    await lede.fill('Share a chapter today and meet your readers.');
    await expect(page.getByText('44 of 170 characters')).toBeVisible();
    await page.getByRole('button', { name: 'Publish' }).click();
    await expect(page.getByText(/Published\. It goes live on/)).toBeVisible();

    const visitor = await openAs(browser, null, '/', 'en');
    await expect(visitor.getByText('Share a chapter today and meet your readers.')).toBeVisible();
    expect(
      runSql(`select count(*) from public.audit_log where action = 'website.published'
              and after_values -> 'content' ->> 'lede' = 'Share a chapter today and meet your readers.'`),
    ).toBe('1');
  });

  test('an admin publishes a notice and a visitor can close it', async ({ browser }) => {
    const page = await openAs(browser, 'admin', '/staff/website/notices');
    await page.getByRole('button', { name: 'New notice' }).click();
    await page
      .getByRole('textbox', { name: 'Text in Română' })
      .fill('Avem rafturi noi în Descoperă.');
    await page
      .getByRole('textbox', { name: 'Text in English' })
      .fill('There are new shelves on Discover.');
    await page.getByRole('textbox', { name: 'Link (optional)' }).fill('/discover');
    await page.getByRole('button', { name: 'Publish' }).click();
    await expect(page.getByText(/Published\. It goes live on/)).toBeVisible();

    const visitor = await openAs(browser, null, '/legal/terms', 'en');
    // exact: Terms 1.0 has a section "7. Copyright and plagiarism notices", a region whose name
    // also contains "notice".
    const notice = visitor.getByRole('region', { name: 'Notice', exact: true });
    await expect(notice.getByText('There are new shelves on Discover.')).toBeVisible();
    await notice.getByRole('button', { name: 'Close this notice' }).click();
    await expect(notice).toHaveCount(0);
    await visitor.goto('/contact');
    await expect(visitor.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(visitor.getByRole('region', { name: 'Notice', exact: true })).toHaveCount(0);
    // A new tab is how people come back later: the notice stays closed there too.
    const newTab = await visitor.context().newPage();
    await newTab.goto('/contact');
    await newTab.waitForLoadState('networkidle');
    await expect(newTab.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(newTab.getByRole('region', { name: 'Notice', exact: true })).toHaveCount(0);
  });

  test('a notice for members shows to a member only, across the whole page', async ({
    browser,
  }) => {
    // Step 1: the earlier test's notice would show to visitors; take it down first.
    runSql(
      `delete from public.cms_versions where content_kind = 'notice' and user_id is not null;`,
    );
    // Step 2: an admin publishes a long notice for signed-in members only.
    const words =
      'Am actualizat Nota de confidențialitate. Putem arăta acum câți membri are o țară, doar pentru țările cu minimum cinci.';
    const page = await openAs(browser, 'admin', '/staff/website/notices');
    await page.getByRole('button', { name: 'New notice' }).click();
    await page.getByRole('textbox', { name: 'Text in Română' }).fill(words);
    await page.getByRole('textbox', { name: 'Text in English' }).fill('A notice for members.');
    await page.getByRole('textbox', { name: 'Link (optional)' }).fill('/legal/privacy');
    await page.getByLabel('Shown to').selectOption({ label: 'Signed-in members only' });
    await page.getByRole('button', { name: 'Publish' }).click();
    await expect(page.getByText(/Published\. It goes live on/)).toBeVisible();

    // Step 3: a visitor's page has read the notices and shows none. The notices come inside the page
    // (S1-E4-12) or, when the server left them out, in the page's own request: either one counts.
    const visitorContext = await browser.newContext({ locale: 'ro-RO' });
    const visitor = await visitorContext.newPage();
    const noticeAnswers: string[] = [];
    visitor.on('response', async (response) => {
      const asksNotices = (response.request().postData() ?? '').includes('"notice"');
      if (!response.url().includes('/rpc/website_content') || !asksNotices) return;
      noticeAnswers.push(await response.text());
    });
    const helpPage = await visitor.goto('/ro/help');
    noticeAnswers.push((await helpPage?.text()) ?? '');
    await expect.poll(() => noticeAnswers.join('\n')).toContain('Am actualizat Nota');
    await expect(visitor.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(visitor.getByRole('region', { name: 'Anunț', exact: true })).toHaveCount(0);

    // Step 4: a member sees it at every width: centred, the close button at the right edge.
    const member = await openAs(browser, 'adult_writer', '/ro/help', 'ro');
    const notice = member.getByRole('region', { name: 'Anunț', exact: true });
    for (const width of [390, 768, 1440]) {
      await member.setViewportSize({ width, height: 900 });
      await expect(notice.getByText(words)).toBeVisible();
      const [strip, text, close] = await Promise.all([
        notice.boundingBox(),
        notice.getByText(words).boundingBox(),
        notice.getByRole('button').boundingBox(),
      ]);
      if (strip === null || text === null || close === null) throw new Error('Nothing is drawn');
      expect(strip.width).toBe(width);
      expect(width - (close.x + close.width)).toBeLessThanOrEqual(24);
      expect(text.x + text.width).toBeLessThanOrEqual(close.x);
      // From a desktop width the words fit on one line; the 66 character limit made them two.
      if (width === 1440) expect(text.height).toBeLessThan(30);
    }
  });

  test('Help lists the help pages and opens one', async ({ browser }) => {
    const page = await openAs(browser, null, '/help', 'en');
    await expect(page.getByRole('heading', { level: 1, name: 'How can we help?' })).toBeVisible();
    await page.getByRole('link', { name: 'Reporting and safety' }).click();
    await expect(
      page.getByRole('heading', { level: 1, name: 'Reporting and safety' }),
    ).toBeVisible();
    await expect(
      page.getByRole('link', { name: 'report something without an account' }),
    ).toHaveAttribute('href', '/report');
  });

  test('Help search narrows the groups and questions, and one question opens at a time', async ({
    browser,
  }) => {
    const page = await openAs(browser, null, '/help', 'en');
    // The questions carry FAQPage data for search engines (G5b).
    const structuredData = await page.locator('script[type="application/ld+json"]').textContent();
    expect(JSON.parse(structuredData ?? '{}')).toMatchObject({ '@type': 'FAQPage' });
    // Opening a second question closes the first (an exclusive accordion).
    const questions = page.locator('details[name="help-questions"]');
    await questions.nth(0).locator('summary').click();
    await questions.nth(1).locator('summary').click();
    await expect(questions.nth(0)).not.toHaveAttribute('open', '');
    await expect(questions.nth(1)).toHaveAttribute('open', '');
    // Searching keeps only what matches; accents and capitals don't matter.
    // Nothing changes until Search is pressed (S1-E5-28).
    const helpField = page.getByRole('searchbox', { name: 'Search help' });
    await helpField.pressSequentially('REPORTING');
    await expect(page.getByRole('link', { name: 'Reading settings' })).toBeVisible();
    await page.getByRole('search').getByRole('button', { name: 'Search' }).click();
    await expect(page.getByRole('link', { name: 'Reading settings' })).toHaveCount(0);
    // "Getting started" has the word in its text only, so the page with it in the title is first.
    const foundPages = page.getByRole('main').locator('a[href^="/help/"]');
    await expect(foundPages.first()).toHaveText('Reporting and safety');
    await expect(page.getByRole('link', { name: 'Getting started' })).toBeVisible();
    await helpField.fill('zzzz nothing');
    await helpField.press('Enter');
    await expect(page.getByText('No match. Try other words, or ask us below.')).toBeVisible();
    // Emptying the field brings the whole page back at once.
    await helpField.fill('');
    await expect(page.getByRole('link', { name: 'Getting started' })).toBeVisible();
  });

  test('Help finds a page by a word in its text, in English and Romanian (S1-E5-30)', async ({
    browser,
  }) => {
    const searches = [
      { address: '/help', languageCode: 'en', word: 'password' },
      { address: '/ro/help', languageCode: 'ro', word: 'parola' },
    ] as const;
    for (const { address, languageCode, word } of searches) {
      const page = await openAs(browser, null, address, languageCode);
      const field = page.getByRole('main').getByRole('searchbox');
      await field.fill(word);
      await field.press('Enter');
      await expect(page.locator('a[href$="/help/how-to-log-in"]')).toBeVisible();
      await expect(page.locator('a[href$="/help/how-to-story-atlas"]')).toHaveCount(0);
      await page.close();
    }
  });

  test('a moderator is told the page is not theirs', async ({ browser }) => {
    const page = await openAs(browser, 'moderator', '/staff/website');
    await expect(page.getByText('Only the owner and admins can edit the website.')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Publish' })).toHaveCount(0);
  });

  test('the old Seasonal looks address opens the Home page tab', async ({ browser }) => {
    // The Seasonal looks tab went with the seasonal themes (flat themes bundle, part 3).
    const page = await openAs(browser, 'admin', '/staff/website/seasonal');
    await expect(page).toHaveURL(/\/staff\/website$/);
    await expect(page.getByRole('link', { name: 'Home page' })).toHaveAttribute(
      'aria-current',
      'page',
    );
    await expect(page.getByRole('link', { name: /Seasonal/ })).toHaveCount(0);
  });

  for (const view of everyView(['/', '/help', '/help/getting-started'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }

  for (const view of everyView(['/staff/website'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'owner';`);
      await useSessionInBrowser(page.context(), (await signInPersona('owner')).session);
      await checkScreen(page, view);
    });
  }
});

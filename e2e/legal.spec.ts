/**
 * The Legal centre in a real browser (stories S1-E14-01 and S1-E14-10).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (the local Supabase is started first).
 * What it proves:
 * - a signed-out visitor reaches the terms, privacy notice and guidelines from the footer, in
 *   Romanian and in English, with no "Draft" label, version history or drafting notes (AUDIT-1;
 *   Robert, 9 Dec 2026);
 * - each page's one main heading is the document's name, also in the tab (S1-E14-19);
 * - every approved word shows, also without JavaScript, in the address's own language, and the
 *   cookies address opens the cookies section (S1-E14-10);
 * - after a new important version of the terms, adult_writer sees "We've updated our Terms", can
 *   still read, accepts, and the notice goes;
 * - axe finds no serious issue and nothing scrolls sideways at 390, 768 and 1440 px.
 * Test data: seed personas only. The new version is added with SQL and removed afterwards.
 * Run it on its own when the suite is split across parallel runs on one database: while the new
 * version exists every signed-in persona sees the notice, so other specs fail at random.
 */
import { type Page } from '@playwright/test';
import { expect, test } from './support/test';
import { chooseFooterLanguage } from './support/footerLanguage';

import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

test('a signed-out visitor opens the terms from the footer, in Romanian, with no draft label', async ({
  page,
}) => {
  // LANG-1: the plain address is English, so the Romanian journey starts at /ro.
  await page.goto('/ro');
  // NEWLOOK-2: the footer's Legal column starts with Terms, which opens the Legal centre.
  await page.getByRole('contentinfo').getByRole('link', { name: 'Termeni', exact: true }).click();

  await expect(page).toHaveURL(/\/legal\/terms$/);
  // S1-E14-19: the document's own name is the one main heading; "Legal" only names the side column.
  await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1);
  await expect(
    page
      .getByRole('navigation', { name: 'Documente legale' })
      .getByRole('link', { name: 'Termeni' }),
  ).toHaveAttribute('aria-current', 'page');
  await expect(
    page.getByRole('heading', { level: 1, name: 'Termeni de utilizare' }),
  ).toHaveAttribute('lang', 'ro');
  await expect(page.getByText('Versiunea', { exact: false }).first()).toBeVisible();
  // Robert, 9 Dec 2026: no draft label or "unchecked translation" note, and no version history.
  // The terms themselves use "ciornă" for a writer's unpublished story, so the test looks for the
  // labels that were removed, not for the word.
  await expect(page.getByText(/^Ciornă\b/)).toHaveCount(0);
  await expect(page.getByText(/un avocat român o verifică înainte de lansare/)).toHaveCount(0);
  await expect(page.getByText(/Traducerea în română este o ciornă/)).toHaveCount(0);
  // AUDIT-1: the "after the test" drafting labels no longer show to readers.
  await expect(page.getByText('După testul cu invitație')).toHaveCount(0);
  await expect(page.getByRole('heading', { name: 'Istoricul versiunilor' })).toHaveCount(0);
});

/**
 * Opens the "Full text" of the section that holds the words, then checks the words show. A
 * section's full text starts closed (bundle 10, board J08), so this is what a reader does.
 */
async function expectFullTextShows(page: Page, words: RegExp) {
  const section = page.locator('details').filter({ hasText: words }).first();
  await section.locator('summary').click();
  await expect(section.getByText(words)).toBeVisible();
}

test('each document opens from the list of documents, and English is one choice away', async ({
  page,
}) => {
  await page.goto('/legal/terms');
  await chooseFooterLanguage(page, 'English');
  await expect(page.getByRole('heading', { level: 1, name: 'Terms of use' })).toBeVisible();

  const documents = page.getByRole('navigation', { name: 'Legal documents' });
  await documents.getByRole('link', { name: 'Privacy notice' }).click();
  await expect(page.getByRole('heading', { level: 1, name: 'Privacy notice' })).toBeVisible();
  // The corrected provider list (decided 17 Oct 2026, 19:43). Each section's full text sits
  // behind its "Full text" summary since bundle 10 (board J08), so the reader opens it first.
  await expectFullTextShows(
    page,
    /Supabase \(our database, sign-in and file storage\), in the EU \(Ireland\)/,
  );

  await documents.getByRole('link', { name: 'Community guidelines' }).click();
  await expect(page.getByRole('heading', { level: 1, name: 'Community guidelines' })).toBeVisible();
  // The minors-in-fiction rule (decided 17 Oct 2026, 10:36; the words of guidelines 1.1, S1-E14-12).
  await expectFullTextShows(page, /no story may describe a sexual act involving anyone under 18/);
});

test.describe('every approved word, in the address’s own language (S1-E14-10)', () => {
  /** The unnumbered part that opens a document, and the document's first numbered section. */
  const openingParts = [
    { path: '/legal/terms', language: 'en-GB', opening: 'What we believe' },
    { path: '/ro/legal/terms', language: 'ro-RO', opening: 'Ce credem' },
    { path: '/legal/guidelines', language: 'en-GB', opening: 'Why we have rules' },
    { path: '/ro/legal/guidelines', language: 'ro-RO', opening: 'De ce avem reguli' },
  ];

  for (const { path, language, opening } of openingParts) {
    test(`${path} shows "${opening}" before section 1, with and without JavaScript`, async ({
      browser,
      request,
    }) => {
      // Step 1: the first HTML, which a crawler and a browser without JavaScript read.
      const html = await (await request.get(path)).text();
      expect(html).toContain(`<html lang="${language.slice(0, 2)}">`);
      expect(html).toContain(opening);
      expect(html).not.toContain('{{');
      expect(html).not.toMatch(/Proposed additional sections|Secțiuni suplimentare propuse/);
      // Step 2: the page itself; the sections' headings are the second level.
      const context = await browser.newContext({ locale: language });
      const page = await context.newPage();
      await page.goto(path);
      const headings = page.getByRole('main').getByRole('heading', { level: 2 });
      await expect(headings.filter({ hasText: opening })).toBeVisible();
      const titles = await headings.allInnerTexts();
      const firstNumbered = titles.findIndex((title) => title.startsWith('1. '));
      expect(titles.indexOf(opening)).toBeGreaterThanOrEqual(0);
      expect(titles.indexOf(opening)).toBeLessThan(firstNumbered);
      await context.close();
    });
  }

  test('a visitor whose browser reads Romanian ends on the Romanian text', async ({ page }) => {
    await page.goto('/legal/terms');
    await expect(page).toHaveURL(/\/ro\/legal\/terms$/);
    await expect(
      page.getByRole('heading', { level: 1, name: 'Termeni de utilizare' }),
    ).toHaveAttribute('lang', 'ro');
  });

  test('the tab keeps the server’s title, and the canonical link names the Romanian page (S1-E14-19)', async ({
    page,
    request,
  }) => {
    // Step 1: the title the server writes into the Romanian page's first HTML.
    const html = await (await request.get('/ro/legal/privacy')).text();
    const serverTitle = /<title[^>]*>([^<]*)<\/title>/.exec(html)?.[1] ?? '';
    expect(serverTitle).toContain('Notă de confidențialitate');
    // Step 2: a Romanian browser asks for the English address and is sent to the Romanian one.
    await page.goto('/legal/privacy');
    await expect(page).toHaveURL(/\/ro\/legal\/privacy$/);
    await expect(
      page.getByRole('heading', { level: 1, name: 'Notă de confidențialitate' }),
    ).toBeVisible();
    await expect(page).toHaveTitle(serverTitle);
    await expect(page.locator('link[rel="canonical"]')).toHaveAttribute(
      'href',
      /\/ro\/legal\/privacy$/,
    );
  });

  test('the cookies address opens the cookies section of the privacy notice', async ({
    browser,
  }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    const page = await context.newPage();
    await page.goto('/legal/cookies');
    await expect(page).toHaveURL(/\/legal\/privacy#section-7$/);
    await expect(page.locator('#section-7')).toBeInViewport();
    await context.close();
  });
});

test.describe('after a new important version of the terms', () => {
  test.beforeEach(() => {
    runSql(`
      insert into public.legal_document_versions
        (document_id, version_label, language, title, body_markdown, is_material, published_at, change_summary)
      select id, 'e2e-0.2', 'en', 'Terms of use', '## In short\n\n- Test version.', true,
        now() - interval '1 second', 'A test change'
      from public.legal_documents where slug = 'terms';`);
  });

  test.afterEach(() => {
    runSql(`
      delete from public.consents where legal_document_version_id in
        (select id from public.legal_document_versions where version_label = 'e2e-0.2');
      delete from public.legal_document_versions where version_label = 'e2e-0.2';`);
  });

  test('adult_writer sees the notice, can still read, accepts, and the notice goes', async ({
    browser,
  }) => {
    const { session } = await signInPersona('adult_writer');
    const context = await browser.newContext();
    await useSessionInBrowser(context, session);
    const page = await context.newPage();

    // Open a signed-in page that stays put: "/" forwards to /ro, and a click made during
    // that forward is lost (it made this test flaky in CI, 24 Nov 2026).
    await page.goto('/hub');
    const notice = page.getByRole('region', { name: 'Am actualizat Termenii' });
    await expect(notice).toBeVisible();
    await expect(notice.getByText(/A test change/)).toBeVisible();

    // Reading never stops: the new version opens from the notice.
    await notice.getByRole('link', { name: 'Citește ce s-a schimbat' }).click();
    await expect(page).toHaveURL(/\/legal\/terms$/);

    await page.getByRole('button', { name: 'Accept și continui' }).click();
    await expect(page.getByRole('region', { name: 'Am actualizat Termenii' })).toHaveCount(0);
    expect(runSql(`select account_state('00000000-0000-4000-8000-000000000001')`)).toBe('active');
    await context.close();
  });
});

for (const view of everyView([
  '/legal/terms',
  '/legal/privacy',
  '/legal/guidelines',
  '/legal/contact',
])) {
  test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
    page,
  }) => {
    await checkScreen(page, view);
  });
}

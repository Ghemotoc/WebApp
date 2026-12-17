/**
 * The Legal centre in a real browser (story S1-E14-01).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (the local Supabase is started first).
 * What it proves:
 * - a signed-out visitor reaches the terms, privacy notice and guidelines from the footer, in
 *   Romanian and in English, with no "Draft" label, version history or drafting notes (AUDIT-1;
 *   Robert, 9 Dec 2026);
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
  // NEWLOOK-12b (board J08): "Legal" heads the side column; the document's own title is for
  // screen readers, because the list's current link shows it on screen.
  await expect(page.getByRole('heading', { level: 1, name: 'Informații legale' })).toBeVisible();
  await expect(
    page
      .getByRole('navigation', { name: 'Documente legale' })
      .getByRole('link', { name: 'Termeni' }),
  ).toHaveAttribute('aria-current', 'page');
  await expect(
    page.getByRole('heading', { level: 2, name: 'Termeni de utilizare' }),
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
  await expect(page.getByRole('heading', { level: 2, name: 'Terms of use' })).toBeVisible();

  const documents = page.getByRole('navigation', { name: 'Legal documents' });
  await documents.getByRole('link', { name: 'Privacy notice' }).click();
  await expect(page.getByRole('heading', { level: 2, name: 'Privacy notice' })).toBeVisible();
  // The corrected provider list (decided 17 Oct 2026, 19:43). Each section's full text sits
  // behind its "Full text" summary since bundle 10 (board J08), so the reader opens it first.
  await expectFullTextShows(
    page,
    /Supabase \(our database, sign-in and file storage\), in the EU \(Ireland\)/,
  );

  await documents.getByRole('link', { name: 'Community guidelines' }).click();
  await expect(page.getByRole('heading', { level: 2, name: 'Community guidelines' })).toBeVisible();
  // The minors-in-fiction rule (decided 17 Oct 2026, 10:36).
  await expectFullTextShows(
    page,
    /no story may describe sexual activity involving anyone under 18/,
  );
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

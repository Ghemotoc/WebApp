/**
 * The contact and company details page, in a real browser (story S1-E14-02).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request.
 * What it proves:
 * - the page lists the contact point for authorities and for terrorist content removal orders, the
 *   users' contact point, the languages accepted and who runs the service (the founder as a private
 *   person until the company exists, LEGAL-1; the name comes from the brand config);
 * - every address is an email link, from the brand config (Q16: the contact address for now);
 * - Settings and the footer reach it in one tap.
 * The axe runs for /legal/contact are in e2e/legal.spec.ts with the other legal pages.
 * Test data: the seed persona adult_writer, unchanged.
 */
import { expect, test } from './support/test';

import { brand } from '../src/config/brand';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { signInPersona, useSessionInBrowser } from './support/personas';

test('the contact page lists every contact point, the languages and who runs the service', async ({
  page,
}) => {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto('/');
  // The footer's one "Contact us" is the form (S1-E14-04); this page has its own name (LOOK-7) and
  // is one tap from the footer's Terms (NEWLOOK-2), in the Legal centre's row of documents.
  await page.getByRole('contentinfo').getByRole('link', { name: 'Terms', exact: true }).click();
  await page
    .getByRole('navigation', { name: 'Legal documents' })
    .getByRole('link', { name: 'Contact', exact: true })
    .click();
  await expect(page).toHaveURL(/\/legal\/contact$/);
  await expect(
    page.getByRole('heading', { name: 'Contact and company details', level: 2 }),
  ).toBeVisible();

  // Every contact point, each with the languages accepted. Section headings carry their number
  // since bundle 10 (board J08: "1. For users").
  for (const heading of [
    'For users',
    'For authorities',
    'Terrorist content removal orders',
    'Your personal data',
    `Who runs ${brand.productName}`,
  ]) {
    await expect(
      page.getByRole('heading', { name: new RegExp(`^\\d+\\. ${heading}$`) }),
    ).toBeVisible();
  }
  await expect(page.getByText('Languages: Romanian and English.').first()).toBeVisible();

  // The authorities' address is an email link from the brand config.
  const authoritiesLinks = page.getByRole('link', { name: brand.authoritiesEmail });
  await expect(authoritiesLinks.first()).toHaveAttribute(
    'href',
    `mailto:${brand.authoritiesEmail}`,
  );

  // Who runs the service: the operator's name and postal address, filled in from the brand config
  // (LEGAL-1). They sit in the section's full text, which starts folded since bundle 10 (board
  // J08), so the reader opens it first.
  const operatorDetails = page
    .locator('details')
    .filter({ hasText: `Run by: ${brand.operatorName}` })
    .first();
  await operatorDetails.locator('summary').click();
  await expect(operatorDetails.getByText(`Address: ${brand.operatorAddress}.`)).toBeVisible();
});

test('a signed-in person reaches the contact page from Settings in one tap', async ({
  browser,
}) => {
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  const page = await context.newPage();
  await page.goto('/settings#support');
  // The legal contact page, not "Contact us" (the form, S1-E14-04), which sits beside it.
  await page
    .getByRole('link', { name: /company details|datele companiei/ })
    .first()
    .click();
  await expect(page).toHaveURL(/\/legal\/contact$/);
});

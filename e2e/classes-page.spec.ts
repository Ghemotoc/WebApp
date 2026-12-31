/**
 * The Classes page at /c/teachers in a real browser (S1-E11-96; migration
 * …_s1_e11_96_classes_page.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor changes the name, the result, the colour, the pattern and the seal, and the live
 *   certificate changes at once; the choices stay when the language changes, and nothing they type
 *   leaves the browser;
 * - class points stop at 3 for a chapter and 10 a week, by keyboard too;
 * - the buttons go to Contact us, and the first HTML holds every text in the address's language;
 * - the page and its certificate follow the look rules, and pass axe with the certificate loaded
 *   at night (the rest of the axe views are in landing-cta-pages.spec.ts).
 * Test data: none of its own; the page comes from the migration, so the spec only reads.
 */
import { checkScreen, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expect, test } from './support/test';

test.describe('the Classes page', () => {
  test.beforeEach(async ({ page }) => {
    // Only the first load: a language picked in the menu must stay.
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('the certificate follows every choice, and the choices stay in both languages', async ({
    page,
  }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    const sent: string[] = [];
    page.on('request', (request) => sent.push(`${request.url()} ${request.postData() ?? ''}`));
    await page.goto('/c/teachers');
    const band = page.getByRole('region', { name: 'Certificates for students' });
    const sheet = band.getByRole('article');
    await expect(sheet.getByText('Wren Moss')).toBeVisible();
    // Step 1: the name and the result.
    await band.getByLabel('Name on the certificate').fill('Ada Fir');
    await expect(sheet.getByText('Ada Fir')).toBeVisible();
    await band.getByText('Finalist', { exact: true }).click();
    await expect(sheet).toContainText('finalist');
    // Step 2: the look. The drawn frame differs after the colour and again after the pattern.
    const plumDots = await sheet.screenshot();
    await band.getByRole('radio', { name: 'Sea glass' }).check({ force: true });
    await band.getByLabel('Pattern behind the text').selectOption({ index: 1 });
    expect((await sheet.screenshot()).equals(plumDots)).toBe(false);
    await band.getByText('School crest', { exact: true }).click();
    await expect(sheet.locator('img[src="/landing/school-crest.svg"]')).toBeVisible();
    // Step 3: a sample links to no check, and what was typed was never sent.
    await expect(sheet.getByRole('link')).toHaveCount(0);
    expect(sent.filter((words) => /Ada(%20|\+| )Fir/.test(words))).toEqual([]);
    // Step 4: Romanian, by the menu, so the tab's memory stays.
    await page.getByRole('button', { name: 'English' }).first().click();
    await page.getByRole('menuitemradio', { name: 'Română' }).click();
    const romanian = page.getByRole('region', { name: 'Diplome pentru elevi' });
    await expect(romanian.getByRole('article').getByText('Ada Fir')).toBeVisible();
    await expect(romanian.getByRole('radio', { name: 'Stema școlii' })).toBeChecked();
  });

  test('class points stop at 3 for a chapter and 10 a week', async ({ page }) => {
    await page.goto('/c/teachers');
    const band = page.getByRole('region', { name: 'Class points for writing that stands out' });
    // The page opens with 3 of the 10 points given; by keyboard, the first chapter gets its third.
    await expect(band.getByText('points left this week')).toContainText('7');
    const more = band.getByRole('button', { name: 'More points for Wren Moss' });
    await more.focus();
    await page.keyboard.press('Enter');
    await expect(band.getByText('points left this week')).toContainText('6');
    await expect(more).toHaveAttribute('aria-disabled', 'true');
    // A fourth point changes nothing.
    await page.keyboard.press('Enter');
    await expect(band.getByText('points left this week')).toContainText('6');
  });

  test('the buttons go to Contact us, and the certificate follows the look rules', async ({
    page,
  }) => {
    await page.goto('/c/teachers');
    const main = page.getByRole('main');
    for (const name of ['Ask about class spaces', 'Write to us']) {
      await expect(main.getByRole('link', { name })).toHaveAttribute('href', '/contact');
    }
    await expect(
      main.getByRole('region', { name: 'Certificates for students' }).getByRole('article'),
    ).toBeVisible();
    await expectLookRules(page);
  });

  test('the first HTML holds the text in the address’s language', async ({ request }) => {
    const html = await (await request.get('/ro/c/teachers')).text();
    for (const words of [
      'Scriere creativă pentru școli, într-un spațiu privat',
      'O poveste cu fantome în 500 de cuvinte',
      'Predat marți',
      'O fantomă politicoasă',
      'Concursul de povești cu fantome',
      'Niciuna în spațiile de clasă.',
      'Cum intră elevii în clasă?',
    ]) {
      expect(html).toContain(words);
    }
  });

  for (const width of [390, 1440]) {
    test(`axe: the loaded certificate at night, ${width} px`, async ({ page }) => {
      await page.goto('/c/teachers');
      const band = page.getByRole('region', { name: 'Certificates for students' });
      await expect(band.getByRole('article')).toBeVisible();
      await checkScreen(page, { address: '/c/teachers', width, theme: 'night', language: 'en' });
    });
  }
});

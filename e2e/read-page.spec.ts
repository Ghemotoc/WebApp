/**
 * The Read page at /c/read in a real browser (S1-E11-94; migration …_s1_e11_94_read_page.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the bookmark moves to the pressed line, and the passage follows the paper, the typeface and the
 *   text size; the picks stay when the language changes and never reach the saved settings;
 * - the first words of a classic show in the language that is picked, by keyboard too;
 * - the buttons go to Discover, the chapter, Classics and Sign up;
 * - the first HTML holds the page's text in the address's language;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en.
 * Test data: none of its own; the page comes from the migration, so the spec only reads.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expect, test } from './support/test';

test.describe('the Read page', () => {
  test.beforeEach(async ({ page }) => {
    // Only the first load: a language picked in the menu must stay.
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('the passage follows the bookmark, the paper, the typeface and the size', async ({
    page,
  }) => {
    await page.goto('/c/read');
    const passage = page.getByRole('region', { name: 'Marley’s Ghost' });
    const register = passage.getByRole('button', { name: /^The register of his burial/ });
    const doornail = passage.getByRole('button', { name: /^Old Marley/ });
    await expect(register).toHaveAttribute('aria-pressed', 'true');
    // By keyboard: a line is a button.
    await doornail.focus();
    await page.keyboard.press('Enter');
    await expect(doornail).toHaveAttribute('aria-pressed', 'true');
    await expect(register).toHaveAttribute('aria-pressed', 'false');
    // Black paper darkens the box only, never the page.
    await passage.getByRole('radio', { name: 'Black' }).check();
    await expect(passage).toHaveAttribute('data-theme', 'night');
    await expect(page.locator('html')).not.toHaveAttribute('data-theme', 'night');
    await passage.getByRole('radio', { name: 'Inter' }).check();
    await expect(doornail).toHaveCSS('font-family', /Inter/);
    const before = await doornail.evaluate((line) => parseFloat(getComputedStyle(line).fontSize));
    await passage.getByRole('button', { name: 'Larger text' }).click();
    await expect(doornail).toHaveCSS('font-size', `${String(before + 1)}px`);
    // Nothing is saved: the reader's settings in this browser stay as they were.
    const stored = await page.evaluate(() => JSON.stringify(localStorage));
    expect(stored).not.toContain('black');
    // The same page in Romanian, by the menu, so the tab's memory stays.
    await page.getByRole('button', { name: 'English' }).first().click();
    await page.getByRole('menuitemradio', { name: 'Română' }).click();
    const poem = page.getByRole('region', { name: 'Luceafărul' });
    await expect(poem).toHaveAttribute('data-theme', 'night');
    await expect(poem.getByRole('button', { name: 'Și era una la părinți' })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
  });

  test('a classic shows in the language it was written in', async ({ page }) => {
    await page.goto('/c/read');
    const band = page.getByRole('region', { name: /^Free classic books/ });
    await expect(band.getByRole('tabpanel')).toHaveAttribute('lang', 'fr');
    await expect(band.getByText(/^Pendant la guerre fédérale/)).toBeVisible();
    await band.getByRole('tab', { name: 'Français' }).focus();
    await page.keyboard.press('ArrowRight');
    await expect(band.getByRole('tabpanel')).toHaveAttribute('lang', 'it');
    await expect(band.getByText('Le avventure di Pinocchio, Carlo Collodi')).toBeVisible();
  });

  test('the buttons go where they say', async ({ page }) => {
    await page.goto('/c/read');
    const main = page.getByRole('main');
    const links: [string, string][] = [
      ['Start reading', '/discover'],
      ['Read chapter 1', '/s/a-christmas-carol-classic/k015c002'],
      ['Explore classics', '/classics'],
      ['Join free', '/sign-up'],
    ];
    for (const [name, address] of links) {
      await expect(main.getByRole('link', { name }).first()).toHaveAttribute('href', address);
    }
    await expectLookRules(page);
    await expectNoDoodles(page);
  });

  test('the first HTML holds the text, the classics behind every tab included', async ({
    request,
  }) => {
    const html = await (await request.get('/ro/c/read')).text();
    expect(html).toContain('Citește povești online, gratuit.');
    expect(html).toContain('O prea frumoasă fată.');
    expect(html).toContain('C’era una volta un pezzo di legno.');
    expect(html).toContain('Plin de speranță');
    expect(html).toContain('un om citește fiecare raportare');
  });

  for (const view of everyView(['/c/read'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

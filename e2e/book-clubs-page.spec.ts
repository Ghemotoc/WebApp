/**
 * The Book clubs and writing groups page at /c/book-clubs in a real browser (S1-E11-98; migration
 * …_s1_e11_98_book_clubs_page.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a visitor names the space, picks its colour and how people join, by keyboard too; the choices
 *   stay when the language changes, and nothing they type leaves the browser;
 * - Create a space asks a visitor to join first, and the other links go where they say; the menu,
 *   Read and Together link to the page;
 * - the first HTML holds every text in the address's language;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en.
 * Test data: none of its own; the page comes from the migration, so the spec only reads.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expect, test } from './support/test';

test.describe('the Book clubs page', () => {
  test.beforeEach(async ({ page }) => {
    // Only the first load: a language picked in the menu must stay.
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('the space follows every choice, and the choices stay in both languages', async ({
    page,
  }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    const sent: string[] = [];
    page.on('request', (request) => sent.push(`${request.url()} ${request.postData() ?? ''}`));
    await page.goto('/c/book-clubs');
    // Step 1: the name.
    await page.getByLabel('Name', { exact: true }).fill('Moth Club');
    const space = page.getByRole('region', { name: 'Moth Club' });
    await expect(space.getByRole('heading', { name: 'Moth Club' })).toBeVisible();
    // Step 2: the colour, by keyboard: the next swatch after Lilac is Sky mist.
    await page.getByRole('radio', { name: 'Lilac' }).focus();
    await page.keyboard.press('ArrowRight');
    await expect(page.getByText('Chosen: Sky mist')).toBeVisible();
    await expect(space.getByTestId('space-banner-band')).toHaveAttribute('data-banner', 'sky_mist');
    // Step 3: how people join, and a press on the button.
    await page.getByText('By request', { exact: true }).click();
    await expect(space.getByText('The owner approves new members.')).toBeVisible();
    await space.getByRole('button', { name: 'Join space' }).click();
    await expect(space.getByText(/inkwolf sees the request/)).toBeVisible();
    // Step 4: what was typed was never sent.
    expect(sent.filter((words) => /Moth(%20|\+| )Club/.test(words))).toEqual([]);
    // Step 5: Romanian, by the menu, so the tab's memory stays.
    await page.getByRole('button', { name: 'English' }).first().click();
    await page.getByRole('menuitemradio', { name: 'Română' }).click();
    await expect(page.getByText('Ales: Cer senin')).toBeVisible();
    await expect(page.getByRole('region', { name: 'Moth Club' })).toBeVisible();
    await expect(page.getByRole('radio', { name: 'La cerere' })).toBeChecked();
  });

  test('the buttons and links go where they say', async ({ page }) => {
    await page.goto('/c/book-clubs');
    const main = page.getByRole('main');
    await expect(main.getByRole('link', { name: 'Create a space' }).first()).toHaveAttribute(
      'href',
      '/sign-up?next=%2Fspaces%2Fnew',
    );
    await expect(main.getByRole('link', { name: 'See the forums' })).toHaveAttribute(
      'href',
      '/forums',
    );
    await expect(main.getByRole('link', { name: /^Read/ })).toHaveAttribute('href', '/c/read');
    await expect(main.getByRole('link', { name: /^Together/ })).toHaveAttribute(
      'href',
      '/c/together',
    );
    await expectLookRules(page);
    await expectNoDoodles(page);
  });

  test('the menu, Read and Together link to it', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    for (const address of ['/c/read', '/c/together']) {
      await page.goto(address);
      await expect(
        page.getByRole('main').getByRole('link', { name: /^Book clubs/ }),
      ).toHaveAttribute('href', '/c/book-clubs');
    }
    await page.getByRole('banner').getByRole('button', { name: 'Together' }).click();
    await expect(
      page.getByRole('menuitem', { name: 'Book clubs and writing groups' }),
    ).toHaveAttribute('href', '/c/book-clubs');
  });

  test('the first HTML holds every text in the language of its address', async ({ request }) => {
    const html = await (await request.get('/ro/c/book-clubs')).text();
    expect(html).toContain('Deschide un club de carte sau un grup de scris online');
    expect(html).toContain('Citește mai întâi: cum funcționează clubul');
    expect(html).toContain('Nu dezvălui finalul în titlu.');
    expect(html).toContain('Răspunde la cereri');
    expect(html).toContain('Da, unuia dintre moderatori.');
    expect(html).toContain('hreflang="en"');
  });

  for (const view of everyView(['/c/book-clubs'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

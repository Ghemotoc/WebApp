/**
 * The Plays page at /c/plays in a real browser (S1-E11-92; migration …_s1_e11_92_plays_page.sql):
 * the first of the product pages.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a typed name, Enter and a line show beside the box in the play layout, by keyboard alone, and
 *   an opening bracket makes a stage direction; nothing typed leaves the browser;
 * - a new name in the cast changes the lines of the scene;
 * - Join free goes to Sign up and on to a new story, and "Read a classic play" to the classics;
 * - the first HTML holds the page's text in the address's language, and names both addresses;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en.
 * Test data: none of its own; the page comes from the migration, so the spec only reads.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expect, test } from './support/test';

test.describe('the Plays page', () => {
  test.beforeEach(async ({ page }) => {
    await page.addInitScript(([key]) => localStorage.setItem(key, 'en'), [
      LANGUAGE_STORAGE_KEY,
    ] as const);
  });

  test('a typed name, Enter and a line show in the play layout, and nothing is sent', async ({
    page,
  }) => {
    await page.goto('/c/plays');
    const typed = page.getByRole('textbox', { name: 'Typed or pasted' });
    await expect(typed).toHaveValue(/^\(An elevator shaft/);
    // From here on, no request may carry what the visitor types.
    const sent: string[] = [];
    page.on('request', (request) => {
      if ((request.postData() ?? '').includes('ILINCA')) sent.push(request.url());
    });
    await typed.focus();
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.type('ILINCA');
    await page.keyboard.press('Enter');
    await page.keyboard.type('Good night.');
    await page.keyboard.press('Enter');
    await page.keyboard.type('(She le');
    const readers = page.getByRole('group', { name: 'What readers see' });
    await expect(readers.locator('.tmc-play-who')).toHaveText('ILINCA:');
    await expect(readers.locator('.tmc-play-line')).toHaveText('Good night.');
    await expect(readers.locator('.tmc-play-direction')).toHaveText('(She le');
    expect(sent).toEqual([]);
  });

  test('a new name in the cast changes the lines of the scene', async ({ page }) => {
    await page.goto('/c/plays');
    await page.getByLabel('Name in the cast').fill('Ilinca');
    const band = page.getByRole('region', { name: 'Change a character’s name once' });
    await expect(band.locator('.tmc-play-who').filter({ hasText: 'Ilinca' })).toHaveCount(2);
    await expect(band.locator('.tmc-play-who').filter({ hasText: 'Mara' })).toHaveCount(0);
  });

  test('its buttons lead to Sign up and to the classic plays', async ({ page }) => {
    await page.goto('/c/plays');
    const main = page.getByRole('main');
    await expect(main.getByRole('link', { name: 'Join free' }).first()).toHaveAttribute(
      'href',
      '/sign-up?next=%2Fwrite%2Fnew',
    );
    await expect(main.getByRole('link', { name: 'Read a classic play' })).toHaveAttribute(
      'href',
      '/discover/all/classics?category=plays',
    );
    await expectLookRules(page);
    await expectNoDoodles(page);
  });

  test('the first HTML holds the page’s text and names both languages', async ({ request }) => {
    const html = await (await request.get('/ro/c/plays')).text();
    expect(html).toContain('<html lang="ro">');
    expect(html).toContain('<h2>Înainte să se ridice cortina</h2>');
    expect(html).toContain('Încă nu. O piesă are un singur autor.');
    expect(html).toMatch(/hreflang="en" href="[^"]*\/c\/plays"/);
    expect(html).toMatch(/hreflang="ro" href="[^"]*\/ro\/c\/plays"/);
  });

  for (const view of everyView(['/c/plays'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

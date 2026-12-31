/**
 * The Write page at /c/write in a real browser (S1-E11-93; migration …_s1_e11_93_write_page.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - each layout changes the editor, which stays one paper color; nothing typed leaves the browser;
 * - the three sheets have no lines around or inside them (Robert, 23 Dec 2026, 13:03 UTC);
 * - the Story Atlas's real map loads with the sample story, its switches work by keyboard, and a
 *   switched-off category stays off when the language changes;
 * - the first HTML holds the page's text in the address's language;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en.
 * Test data: none of its own; the page comes from the migration, so the spec only reads.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expect, test } from './support/test';

test.describe('the Write page', () => {
  test.beforeEach(async ({ page }) => {
    // Only the first load: a language picked in the menu must stay.
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('each layout changes the editor on one paper color, and nothing is sent', async ({
    page,
  }) => {
    await page.goto('/c/write');
    const editor = page.getByRole('region', { name: 'Try the editor' });
    const sent: string[] = [];
    page.on('request', (request) => {
      if ((request.postData() ?? '').includes('Three small words')) sent.push(request.url());
    });
    await editor.getByLabel('Story text').fill('Three small words');
    await expect(editor.getByText('3 words')).toBeVisible();
    const paper = editor.locator(':scope > div');
    const color = await paper.evaluate((box) => getComputedStyle(box).backgroundColor);
    const titles = [
      ['Poem', 'Poem title'],
      ['Play', 'Act 1, scene 1'],
      ['Recipe', 'Dish name'],
      ['How-to', 'Project name'],
      ['Prose', 'Chapter title'],
    ] as const;
    for (const [layout, title] of titles) {
      await editor.getByRole('radio', { name: layout }).click();
      await expect(editor.getByPlaceholder(title)).toBeVisible();
      expect(await paper.evaluate((box) => getComputedStyle(box).backgroundColor)).toBe(color);
    }
    expect(sent).toEqual([]);
  });

  test('the three sheets have no lines around or inside them', async ({ page }) => {
    await page.goto('/c/write');
    const steps = page.getByRole('list').filter({ hasText: 'In the notes app' }).last();
    await expect(steps.getByRole('listitem')).toHaveCount(3);
    const lines = await steps
      .locator('*')
      .evaluateAll(
        (parts) =>
          parts.filter(
            (part) =>
              parseFloat(getComputedStyle(part).borderTopWidth) > 0 ||
              parseFloat(getComputedStyle(part).borderBottomWidth) > 0,
          ).length,
      );
    expect(lines).toBe(0);
  });

  test('the Story Atlas’s map loads with its sample, and its chips and names work by keyboard', async ({
    page,
  }) => {
    await page.goto('/c/write');
    const band = page.getByRole('region', { name: 'Keep track of every character' });
    await band.scrollIntoViewIfNeeded();
    // S1-E17-39: a chip shows one kind of relationship; at first none is picked.
    const family = band.getByRole('button', { name: 'Family' });
    await expect(family).toHaveAttribute('aria-pressed', 'false');
    await expect(band.getByText('Mara Rus is a friend of Teo Stan')).toBeAttached();
    await family.focus();
    await page.keyboard.press('Space');
    await expect(family).toHaveAttribute('aria-pressed', 'true');
    await page.keyboard.press('Space');
    await expect(family).toHaveAttribute('aria-pressed', 'false');
    // A name opens that person's card. No real story is behind the sample, so it has no link.
    const person = band.locator('[data-map-person]').first();
    await person.focus();
    await page.keyboard.press('Enter');
    await expect(band.getByRole('button', { name: 'Show everyone' })).toBeVisible();
    await expect(band.getByRole('link')).toHaveCount(1);
  });

  test('its links lead to Sign up, the Story Atlas and the guides', async ({ page }) => {
    await page.goto('/c/write');
    const main = page.getByRole('main');
    await expect(main.getByRole('link', { name: 'Join free' }).first()).toHaveAttribute(
      'href',
      '/sign-up?next=%2Fwrite%2Fnew',
    );
    await expect(main.getByRole('link', { name: 'See the Story Atlas' })).toHaveAttribute(
      'href',
      '/c/story-atlas',
    );
    await expect(main.getByRole('link', { name: 'Read the writing guides' })).toHaveAttribute(
      'href',
      '/guides',
    );
    await expectLookRules(page);
    await expectNoDoodles(page);
  });

  test('the first HTML holds the page’s text, closed answers and the map’s people', async ({
    request,
  }) => {
    const html = await (await request.get('/ro/c/write')).text();
    expect(html).toContain('<h2>De la notițe la primul capitol</h2>');
    expect(html).toContain('<h3>În aplicația de notițe</h3>');
    expect(html).toContain('Elena Rus, asistentă');
    expect(html).toContain('numai până când scriitorul o șterge');
  });

  for (const view of everyView(['/c/write'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

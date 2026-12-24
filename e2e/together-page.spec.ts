/**
 * The Together page at /c/together in a real browser (S1-E11-95; migration
 * …_s1_e11_95_together_page.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a pressed line shows its comments, beside it on a laptop and below it on a phone, by keyboard
 *   too, and stays pressed when the language changes;
 * - the buttons and links go to Sign up, the forums and the spaces;
 * - the first HTML holds every comment in the address's language;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en.
 * Test data: none of its own; the page comes from the migration, so the spec only reads.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expect, test } from './support/test';

/** An element's edges on the screen, read in the browser. */
function edgesOf(element: Element) {
  const { left, right, top, bottom } = element.getBoundingClientRect();
  return { left, right, top, bottom };
}

test.describe('the Together page', () => {
  test.beforeEach(async ({ page }) => {
    // Only the first load: a language picked in the menu must stay.
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('a pressed line shows its comments, in both languages', async ({ page }) => {
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/c/together');
    const box = page.getByRole('region', { name: 'The Salt Mine Choir, chapter 1' });
    await expect(box.getByRole('button', { name: /^Then, from the deepest/ })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
    // By keyboard: a line is a button.
    const lastLine = box.getByRole('button', { name: 'Nobody turned around. 1 comment' });
    await lastLine.focus();
    await page.keyboard.press('Enter');
    await expect(lastLine).toHaveAttribute('aria-pressed', 'true');
    await expect(box.getByText('Four words, and I put the kettle down.')).toBeVisible();
    await box.getByRole('button', { name: 'Fourteen.' }).click();
    await expect(box.getByText('No comment here yet.')).toBeVisible();
    // The same line in Romanian, by the menu, so the tab's memory stays.
    await page.getByRole('button', { name: 'English' }).first().click();
    await page.getByRole('menuitemradio', { name: 'Română' }).click();
    const romanian = page.getByRole('region', { name: 'Corul din salină, capitolul 1' });
    await expect(romanian.getByRole('button', { name: 'Paisprezece.' })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
  });

  test('the comments stand beside the lines on a laptop and below them on a phone', async ({
    page,
  }) => {
    const box = page.getByRole('region', { name: 'The Salt Mine Choir, chapter 1' });
    /** Where the lines end and the first comment starts. */
    const places = async () => ({
      line: await box.getByRole('button').last().evaluate(edgesOf),
      comment: await box.getByRole('listitem').first().evaluate(edgesOf),
    });
    await page.setViewportSize({ width: 1440, height: 900 });
    await page.goto('/c/together');
    await expect(box.getByRole('listitem').first()).toBeVisible();
    // The page may still move while its pictures and fonts arrive, or after the window changes its
    // size, and the two places are read one after the other. So the test asks until they are still.
    await expect
      .poll(async () => {
        const { line, comment } = await places();
        return comment.left - line.right;
      })
      .toBeGreaterThan(0);
    await page.setViewportSize({ width: 390, height: 844 });
    await expect
      .poll(async () => {
        const { line, comment } = await places();
        return comment.top - line.bottom;
      })
      .toBeGreaterThan(0);
  });

  test('the buttons go where they say', async ({ page }) => {
    await page.goto('/c/together');
    const main = page.getByRole('main');
    const links: [string, string][] = [
      ['Join free', '/sign-up?next=%2Fforums'],
      ['See the forums', '/forums'],
      ['See how spaces work', '/c/book-clubs'],
    ];
    for (const [name, address] of links) {
      await expect(main.getByRole('link', { name }).first()).toHaveAttribute('href', address);
    }
    await expectLookRules(page);
    await expectNoDoodles(page);
  });

  test('the first HTML holds the text, every comment included', async ({ request }) => {
    const html = await (await request.get('/ro/c/together')).text();
    expect(html).toContain('O comunitate online de scriitori');
    expect(html).toContain('A învățat de la bunica.');
    expect(html).toContain('am lăsat ceaiul din mână');
    expect(html).toContain('O poezie în fiecare marți');
    expect(html).toContain('Un om citește fiecare raportare');
  });

  for (const view of everyView(['/c/together'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

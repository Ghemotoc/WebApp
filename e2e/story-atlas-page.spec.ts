/**
 * The Story Atlas page at /c/story-atlas in a real browser (S1-E11-97; migration
 * …_s1_e11_97_story_atlas_page.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - each of the five parts opens, by keyboard too, and stays open when the language changes;
 * - the shared plan shows only the characters up to the chapter the reader reached;
 * - Write and Plays link to the page, and it links back;
 * - the first HTML holds the page's text in the address's language;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en.
 * Test data: none of its own; the page comes from the migration, so the spec only reads.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expect, test } from './support/test';

test.describe('the Story Atlas page', () => {
  test.beforeEach(async ({ page }) => {
    // Only the first load: a language picked in the menu must stay.
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('each part of the plan opens, by keyboard too', async ({ page }) => {
    await page.goto('/c/story-atlas');
    const plan = page.getByRole('region', { name: 'Story Atlas: The Salt Mine Choir' });
    await expect(plan.getByRole('tab', { name: 'Relationships' })).toHaveAttribute(
      'aria-selected',
      'true',
    );
    await expect(plan.getByText('Ana Pavel').first()).toBeVisible();
    await plan.getByRole('tab', { name: 'Relationships' }).focus();
    await page.keyboard.press('ArrowRight');
    await expect(plan.getByText('Sound carries a long way')).toBeVisible();
    await page.keyboard.press('ArrowRight');
    await expect(plan.getByText('The boy in the gray sweater')).toBeVisible();
    await page.keyboard.press('End');
    await expect(plan.getByText('Is Mara’s count ever wrong?')).toBeVisible();
    await page.keyboard.press('Home');
    await expect(plan.getByText('Short, with a green scarf')).toBeVisible();
    // The same page in Romanian, by the menu, so the tab's memory stays.
    await page.getByRole('button', { name: 'English' }).first().click();
    await page.getByRole('menuitemradio', { name: 'Română' }).click();
    await expect(page.getByRole('tab', { name: 'Personaje' })).toHaveAttribute(
      'aria-selected',
      'true',
    );
  });

  test('a reader sees the characters up to the chapter they reached', async ({ page }) => {
    await page.goto('/c/story-atlas');
    const band = page.getByRole('region', { name: 'Share the plan without spoilers' });
    await expect(band.getByText('Elena Rus')).toBeVisible();
    await expect(band.getByText('Mrs. Dobre')).toHaveCount(0);
    await band.getByRole('button', { name: 'Chapter 9' }).click();
    await expect(band.getByText('Mrs. Dobre')).toBeVisible();
    await band.getByRole('button', { name: 'Chapter 1' }).click();
    await expect(band.getByText('Elena Rus')).toHaveCount(0);
  });

  test('Write and Plays link to it, and it links back', async ({ page }) => {
    for (const address of ['/c/write', '/c/plays']) {
      await page.goto(address);
      await expect(
        page.getByRole('main').getByRole('link', { name: /^Story Atlas/ }),
      ).toHaveAttribute('href', '/c/story-atlas');
    }
    await page.goto('/c/story-atlas');
    const main = page.getByRole('main');
    await expect(main.getByRole('link', { name: 'Join free' }).first()).toHaveAttribute(
      'href',
      '/sign-up?next=%2Fplan',
    );
    await expect(main.getByRole('link', { name: 'How the Story Atlas works' })).toHaveAttribute(
      'href',
      '/help/how-to-story-atlas',
    );
    await expect(main.getByRole('link', { name: /^Write/ }).first()).toHaveAttribute(
      'href',
      '/c/write',
    );
    await expectLookRules(page);
    await expectNoDoodles(page);
  });

  test('the first HTML holds the text of every part, open or not', async ({ request }) => {
    const html = await (await request.get('/ro/c/story-atlas')).text();
    expect(html).toContain('Un planificator de povești');
    expect(html).toContain('În salină sunt douăsprezece grade');
    expect(html).toContain('Liftul se oprește la jumătate');
    expect(html).toContain('Doamna Dobre știa.');
    expect(html).toContain('Doar părțile pe care le arăți cititorilor');
    expect(html).toContain('Cum funcționează Atlasul poveștii');
  });

  for (const view of everyView(['/c/story-atlas'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

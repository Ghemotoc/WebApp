/**
 * The Cookbooks and how-to guides page at /c/cookbooks in a real browser (S1-E11-99; migration
 * …_s1_e11_99_cookbooks_page.sql).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the amounts follow the servings, by keyboard too, and the choice stays when the language
 *   changes;
 * - the cook view shows one step at a time, and its timer runs;
 * - the page draws no picture inside a recipe (S1-E3-14 is not open to readers);
 * - the first HTML holds the page's text in the address's language;
 * - the page follows the look rules and passes axe at 390, 768 and 1440 px, light and night, ro
 *   and en.
 * Test data: none of its own; the page comes from the migration, so the spec only reads.
 */
import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { expectLookRules } from './support/lookCheck';
import { expectNoDoodles } from './support/noDoodles';
import { expect, test } from './support/test';

test.describe('the Cookbooks page', () => {
  test.beforeEach(async ({ page }) => {
    // Only the first load: a language picked in the menu must stay.
    await page.addInitScript(
      ([key]) => {
        if (localStorage.getItem(key) === null) localStorage.setItem(key, 'en');
      },
      [LANGUAGE_STORAGE_KEY] as const,
    );
  });

  test('the amounts follow the servings and stay when the language changes', async ({ page }) => {
    await page.goto('/c/cookbooks');
    const recipe = page.getByRole('region', { name: 'Grandma’s bean soup' });
    await expect(recipe.getByText('300 g')).toBeVisible();
    await recipe.getByRole('button', { name: 'More servings' }).focus();
    for (let press = 0; press < 4; press += 1) await page.keyboard.press('Enter');
    await expect(recipe.getByText('600 g')).toBeVisible();
    await expect(recipe.getByText('4 tbsp')).toBeVisible();
    await expect(recipe.getByRole('img')).toHaveCount(0);
    // The same page in Romanian, by the menu, so the tab's memory stays.
    await page.getByRole('button', { name: 'English' }).first().click();
    await page.getByRole('menuitemradio', { name: 'Română' }).click();
    const romanianRecipe = page.getByRole('region', { name: 'Ciorba de fasole a bunicii' });
    await expect(romanianRecipe.getByText('600 g')).toBeVisible();
  });

  test('the cook view shows one step at a time and runs its timer', async ({ page }) => {
    await page.goto('/c/cookbooks');
    const band = page.getByRole('region', { name: 'Cook view, one step at a time' });
    await band.scrollIntoViewIfNeeded();
    await expect(band.getByText('Step 3 of 4')).toBeVisible();
    await band.getByRole('button', { name: 'Start 1 h' }).click();
    await expect(band.getByText(/59:5\d/).first()).toBeVisible();
    await band.getByRole('button', { name: 'Next step' }).click();
    await expect(band.getByText('Step 4 of 4')).toBeVisible();
    await expect(band.getByText('Stir in the tomato paste')).toBeVisible();
    await expect(band.getByText('Add the vegetables')).toHaveCount(0);
    await expect(band.getByRole('button', { name: 'Next step' })).toBeDisabled();
  });

  test('its links lead to Sign up and the Write page, which links back', async ({ page }) => {
    await page.goto('/c/cookbooks');
    const main = page.getByRole('main');
    await expect(main.getByRole('link', { name: 'Join free' }).first()).toHaveAttribute(
      'href',
      '/sign-up?next=%2Fwrite%2Fnew',
    );
    await expect(main.getByRole('link', { name: 'See how writing works' })).toHaveAttribute(
      'href',
      '/c/write',
    );
    await expectLookRules(page);
    await expectNoDoodles(page);
    await page.goto('/c/write');
    await page
      .getByRole('main')
      .getByRole('link', { name: /^Cookbooks/ })
      .click();
    await expect(page).toHaveURL(/\/c\/cookbooks$/);
  });

  test('the first HTML holds the page’s text, closed answers and the recipe', async ({
    request,
  }) => {
    const html = await (await request.get('/ro/c/cookbooks')).text();
    expect(html).toContain('Ciorba de fasole a bunicii');
    expect(html).toContain('fasole albă uscată, cepe, morcovi');
    expect(html).toContain('Unelte: Șurubelniță, două cleme');
    expect(html).toContain('Autorul răspunde de rețetă');
  });

  for (const view of everyView(['/c/cookbooks'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

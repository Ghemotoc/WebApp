/**
 * The reading goal in a real browser (boards A01 "This week", C01 and C08 "Only you see this";
 * engagement idea 4: opt-in and private).
 *
 * What it proves:
 * - a member with no goal sees "No reading goal yet" in the Library and Set a goal;
 * - the goal form says what is missing when the number is empty, and saving 4 stories a month
 *   shows the ring's words and Change goal;
 * - Home's This week then shows the goal with "Reading goal · only you see it";
 * - staff switch the reading goal off on Staff › Hub and it leaves Home and the Library;
 * - the Library has no serious axe issue with the goal's box in, at phone and desktop width.
 * The counting itself (only stories finished this month, of the goal's form) and who may read or
 * switch it are in supabase/tests/database/479-reading-goal.test.sql.
 * Test data: the seed's adult_writer and admin, who read in Romanian; the goal and the switch are
 * reset in SQL afterwards.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const readerId = '00000000-0000-4000-8000-000000000001';

/** Removes the reader's goal and switches the goal back on. */
function cleanUp() {
  runSql(`delete from public.reading_goals where user_id = '${readerId}';
    update public.feature_flags set is_enabled = true where key = 'reading_goal';`);
}

/** Opens an address as a seed persona reading in Romanian, in a fresh browser context. */
async function openAs(browser: Browser, persona: SignInPersonaName, address: string, width = 1440) {
  // Other specs leave a persona reading in English; this one checks the Romanian words.
  runSql(`update public.profiles set locale = 'ro' where handle = '${persona}';`);
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('the reading goal', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  test('a member sets a goal in the Library, and an empty number says what is missing', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', '/library');
    const box = page.getByRole('region', { name: 'Doar tu vezi asta' });
    await expect(box.getByText('Încă nicio țintă de citit')).toBeVisible();
    await box.getByRole('button', { name: 'Alege o țintă' }).click();
    const form = box.getByRole('group', { name: 'Ținta de citit' });
    await form.getByLabel('Povești pe lună').fill('');
    await form.getByRole('button', { name: 'Salvează ținta' }).click();
    await expect(form.getByText('Scrie câte povești pe lună, între 1 și 50.')).toBeVisible();
    await form.getByLabel('Povești pe lună').fill('4');
    await form.getByRole('button', { name: 'Salvează ținta' }).click();
    await expect(form).toHaveCount(0);
    await expect(box.getByText(/^\d+ din 4 povești luna aceasta$/)).toBeVisible();
    await expect(box.getByRole('button', { name: 'Schimbă ținta' })).toBeVisible();
    await page.context().close();
  });

  test('Home’s This week shows the goal only the member sees', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/');
    const card = page
      .getByRole('region', { name: 'Săptămâna aceasta' })
      .filter({ hasText: 'Ținta de citit' });
    await expect(card.getByText(/^\d+ din 4 povești luna aceasta$/)).toBeVisible();
    await expect(card.getByText('Ținta de citit · doar tu o vezi')).toBeVisible();
    await page.context().close();
  });

  test('staff switch the reading goal off and it leaves Home and the Library', async ({
    browser,
  }) => {
    const staffPage = await openAs(browser, 'admin', '/staff/hub');
    const section = staffPage.getByRole('region', {
      name: 'Zile de scris, repere și ținta de citit',
    });
    const goalSwitch = section.getByRole('switch', { name: 'Arată ținta de citit' });
    await expect(goalSwitch).toHaveAttribute('aria-checked', 'true');
    await goalSwitch.click();
    await expect(goalSwitch).toHaveAttribute('aria-checked', 'false');
    await staffPage.context().close();
    const library = await openAs(browser, 'adult_writer', '/library');
    await expect(library.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(library.getByRole('region', { name: 'Doar tu vezi asta' })).toHaveCount(0);
    await library.goto('/');
    await expect(library.getByText('Ținta de citit · doar tu o vezi')).toHaveCount(0);
    await library.context().close();
    runSql(`update public.feature_flags set is_enabled = true where key = 'reading_goal';`);
  });

  for (const view of [
    { width: 390, theme: 'night' },
    { width: 1440, theme: 'light' },
  ] as const) {
    test(`no serious axe issue on the Library at ${view.width} px, ${view.theme}`, async ({
      browser,
    }) => {
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      await checkScreen(page, { ...view, address: '/library', language: 'ro' });
      await context.close();
    });
  }
});

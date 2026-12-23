/**
 * The age rule on ratings in a real browser (bundle ADMIN-2, part e1; brief
 * bundle-12-pictures-bans-avatars-brief.md, Robert, 2 Nov 2026).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - a writer under 16 (kid_14_ok) sees only the All ages and 13+ ratings on a new story, with
 *   a line saying why;
 * - a writer aged 16 or 17 (teen_17) sees every rating but 18+, with a line saying why, and an
 *   adult (adult_writer) sees 18+ and no such line (ADULT-18a; Robert, 22 Dec 2026).
 * The database refuses a higher rating as well (tests 247 and 590); this spec covers the
 * screen. The "Drawings and illustrations only" note is covered by chapter-pictures.spec.ts and
 * chapter-drawings.spec.ts.
 * Test data: none is saved; the personas' language is put back.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { goToLastNewStoryStep, startNewStory } from './support/newStoryWizard';
import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const personaIds: Partial<Record<SignInPersonaName, string>> = {
  adult_writer: '00000000-0000-4000-8000-000000000001',
  teen_17: '00000000-0000-4000-8000-000000000002',
  kid_14_ok: '00000000-0000-4000-8000-000000000003',
};

/** Puts the personas' language back to Romanian, the seed's value. */
function cleanUp() {
  runSql(
    `update public.profiles set locale = 'ro' where id in ('${Object.values(personaIds).join("', '")}');`,
  );
}

/** Opens the new story form in English as a persona, in a fresh browser context. */
async function openNewStoryAs(browser: Browser, persona: SignInPersonaName) {
  runSql(`update public.profiles set locale = 'en' where id = '${personaIds[persona] ?? ''}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto('/write/new');
  // The ratings are on the last step (NEWLOOK-7a, board D02), after steps 1 and 2.
  await startNewStory(page, { title: 'Ratings by age' });
  await goToLastNewStoryStep(page);
  return page;
}

test.describe('ratings a writer may give, by age (ADMIN-2e1)', () => {
  test.afterAll(cleanUp);

  test('a 14-year-old writer can only pick All ages or 13+, and is told why', async ({
    browser,
  }) => {
    const page = await openNewStoryAs(browser, 'kid_14_ok');
    await expect(page.getByRole('radio', { name: '13+', exact: true })).toBeVisible();
    await expect(page.getByRole('radio', { name: 'All ages', exact: true })).toBeVisible();
    await expect(page.getByRole('radio', { name: '16+', exact: true })).toHaveCount(0);
    await expect(page.getByRole('radio', { name: '18+', exact: true })).toHaveCount(0);
    await expect(page.getByText('Writers under 16 can pick All ages or 13+.')).toBeVisible();
    await page.context().close();
  });

  test('a 17-year-old writer can pick everything but 18+, and is told why', async ({ browser }) => {
    const page = await openNewStoryAs(browser, 'teen_17');
    await expect(page.getByText('Writers under 18 can pick All ages, 13+ or 16+.')).toBeVisible();
    await expect(page.getByRole('radio', { name: '16+', exact: true })).toBeVisible();
    await expect(page.getByRole('radio', { name: '18+', exact: true })).toHaveCount(0);
    await page.context().close();
  });

  test('an adult writer can pick 18+, with no line about age', async ({ browser }) => {
    const page = await openNewStoryAs(browser, 'adult_writer');
    await expect(page.getByRole('radio', { name: '18+', exact: true })).toBeVisible();
    await expect(page.getByText('Writers under 18 can pick')).toHaveCount(0);
    await page.context().close();
  });
});

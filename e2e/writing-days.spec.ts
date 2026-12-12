/**
 * Writing days, the writing month and the milestones in a real browser (NEWLOOK-3c; boards A01
 * "This week", A03 "Writing days" and "Milestones this month", J34 Settings; they replace the
 * GAPS-12f month card and badges, which board A03 no longer draws).
 *
 * What it proves:
 * - a writer with no words and no target sees "0 writing days this week", the seven days and the
 *   month at 0 of 15,000, and every milestone still ahead shows only the next one;
 * - a target set in Settings › Reading › Writing days shows on the hub as "1 of 4", today's
 *   words fill today, and 5,200 words mark "First 5,000 words" with its day;
 * - Home's This week shows the same week and leads to the same Settings section;
 * - staff switch Milestones this month off on Staff › Hub and the box leaves the hub;
 * - the hub has no serious axe issue with the boxes in, at phone and desktop width.
 * The counting itself (the run's rest days, the streak, the milestones, who may switch) is in
 * supabase/tests/database/476-writing-days.test.sql.
 * Test data: the seed's adult_writer and admin, who read in Romanian; the days, the choices and the
 * switches are reset in SQL afterwards.
 */
import { type Browser } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const writerId = '00000000-0000-4000-8000-000000000001';

/** Removes the writer's days and choices and switches both boxes back on. */
function cleanUp() {
  runSql(`delete from public.writing_days where user_id = '${writerId}';
    delete from public.writing_habits where user_id = '${writerId}';
    update public.feature_flags set is_enabled = true where key in ('writing_days', 'writing_milestones');`);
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

test.describe('writing days and milestones (NEWLOOK-3c)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(cleanUp);
  test.afterAll(cleanUp);

  test('a writer with no words sees the empty week, the month at 0 and the next milestone', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', '/hub');
    const box = page.getByRole('region', { name: 'Zile de scris' });
    await expect(box.getByText('0 zile de scris săptămâna aceasta')).toBeVisible();
    const week = box.getByRole('list', { name: 'Zilele de scris din săptămâna aceasta' });
    await expect(week.getByRole('listitem')).toHaveCount(7);
    await expect(
      box.getByText('Ai ratat o zi? Nu te învinovăți. Poți începe din nou azi.'),
    ).toBeVisible();
    await expect(box.getByText('0 din 15.000 de cuvinte · 0% din obiectiv')).toBeVisible();
    const marks = page.getByRole('region', { name: 'Repere luna aceasta' });
    // Nothing reached yet: only the first milestone, marked "next".
    await expect(marks.getByRole('term')).toHaveCount(1);
    await expect(marks.getByText('urmează')).toBeVisible();
    await page.context().close();
  });

  test('a target set in Settings and today’s words show on the hub', async ({ browser }) => {
    const settings = await openAs(browser, 'adult_writer', '/settings#writing-days');
    const section = settings.getByRole('region', { name: 'Zile de scris' });
    await section.getByLabel('Zile de scris pe săptămână').selectOption('4');
    await expect(section.getByText('Salvat.')).toBeVisible();
    await settings.context().close();
    runSql(`insert into public.writing_days (user_id, day, words)
      values ('${writerId}', public.romania_today(), 5200);`);
    const page = await openAs(browser, 'adult_writer', '/hub', 390);
    const box = page.getByRole('region', { name: 'Zile de scris' });
    await expect(box.getByText('1 din 4 zile de scris săptămâna aceasta')).toBeVisible();
    await expect(box.getByText(/, ai scris$/)).toHaveCount(1);
    const firstMark = page
      .getByRole('region', { name: 'Repere luna aceasta' })
      .getByRole('definition')
      .first();
    await expect(firstMark).not.toHaveText('urmează');
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(overflow).toBeLessThanOrEqual(0);
    await page.context().close();
  });

  test('Home’s This week shows the same week and leads to Settings', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/');
    // Other boxes on Home may share the heading, so take the one with the writing days.
    const card = page
      .getByRole('region', { name: 'Săptămâna aceasta' })
      .filter({ hasText: 'zile de scris' });
    await expect(card.getByText('1 din 4 zile de scris')).toBeVisible();
    await expect(
      card.getByText('Ai ratat o zi? Nu te învinovăți. Poți începe din nou azi.'),
    ).toBeVisible();
    await expect(card.getByRole('link', { name: 'Schimbă ținta' })).toHaveAttribute(
      'href',
      '/settings#writing-days',
    );
    await page.context().close();
  });

  test('staff switch the milestones off and the box leaves the hub', async ({ browser }) => {
    const staffPage = await openAs(browser, 'admin', '/staff/hub');
    const section = staffPage.getByRole('region', {
      name: 'Zile de scris, repere și ținta de citit',
    });
    const milestonesSwitch = section.getByRole('switch', { name: 'Arată Repere luna aceasta' });
    await expect(milestonesSwitch).toHaveAttribute('aria-checked', 'true');
    await milestonesSwitch.click();
    await expect(milestonesSwitch).toHaveAttribute('aria-checked', 'false');
    await staffPage.context().close();
    const page = await openAs(browser, 'adult_writer', '/hub');
    await expect(page.getByRole('region', { name: 'Zile de scris' })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Repere luna aceasta' })).toHaveCount(0);
    await page.context().close();
  });

  for (const view of [
    { width: 390, theme: 'night' },
    { width: 1440, theme: 'light' },
  ] as const) {
    test(`no serious axe issue on the hub at ${view.width} px, ${view.theme}`, async ({
      browser,
    }) => {
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      const page = await context.newPage();
      await checkScreen(page, { ...view, address: '/hub', language: 'ro' });
      await context.close();
    });
  }
});

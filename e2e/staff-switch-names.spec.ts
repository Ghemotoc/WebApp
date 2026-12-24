/**
 * The names beside the switches at Staff › Writers' hub, in a real browser (S1-E11-106). They were
 * read out to screen readers only, so the page showed four switches that all said "Shown".
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves: every switch on the page shows its own name on its left.
 * Test data: the seed's admin, set to Romanian first, because an earlier test may have left English.
 */
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

/** The names on the page, from src/locales/ro/hub.json. */
const switchNames = [
  'Arată Alese din tema săptămânii în Spațiul scriitorilor',
  'Arată zilele de scris și luna de scris',
  'Arată Repere luna aceasta',
  'Arată ținta de citit',
  'Arată sfaturile pentru membrii noi',
];

test('every switch at Staff › Writers’ hub shows its name', async ({ browser }) => {
  // The names below are Romanian, so the admin has to read the page in Romanian.
  runSql(`update public.profiles set locale = 'ro' where handle = 'admin';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('admin')).session);
  const page = await context.newPage();
  await page.goto('/staff/hub');
  await expect(page.getByRole('switch')).toHaveCount(switchNames.length);
  for (const name of switchNames) {
    const nameBox = await page.getByText(name, { exact: true }).boundingBox();
    const switchBox = await page.getByRole('switch', { name, exact: true }).boundingBox();
    // The name has a place of its own on the page, before the switch.
    expect(nameBox?.width).toBeGreaterThan(40);
    expect((nameBox?.x ?? 0) + (nameBox?.width ?? 0)).toBeLessThanOrEqual(switchBox?.x ?? 0);
  }
  await context.close();
});

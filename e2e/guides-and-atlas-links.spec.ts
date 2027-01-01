/**
 * The Story Atlas, the writing guides and the prompts lead to each other (S1-E21-04; epic S1-E21).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves: a writer gets from Story Atlas to its Help page, both from the list of plans and from
 * inside a plan, and from Characters to the guide about building a character; the page about Story
 * Atlas leads to the same guide, which leads back to it, and the Wizard of Oz page and the guide about
 * story ideas lead to the writing prompts. The text of each
 * page in every language is checked in the database tests 654 and 666.
 * Test data: adult_writer's seed story "Stația meteo", only read.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { runSql } from './support/database';

const planAddress = '/plan/s/statia-meteo-seed01';
const helpAddress = /\/help\/how-to-story-atlas$/;
const guideAddress = /\/guides\/characters\/making-characters-people-care-about$/;

/** Opens an address in English as adult_writer, in a fresh browser context. */
async function openAsWriter(browser: Browser, path: string): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where handle = 'adult_writer';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** Opens an address in English as a visitor. */
async function openAsVisitor(page: Page, path: string) {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto(path);
}

/** Presses a link and waits until the page behind it shows its title. */
async function follow(page: Page, linkName: string, address: RegExp) {
  await page.getByRole('link', { name: linkName, exact: true }).click();
  await expect(page).toHaveURL(address);
  await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
}

test.describe('Guides, Story Atlas and prompts lead to each other (S1-E21-04)', () => {
  test.afterAll(() => {
    runSql(`update public.profiles set locale = 'ro' where handle = 'adult_writer';`);
  });

  for (const path of ['/plan', planAddress]) {
    test(`${path} leads to the Help page about Story Atlas`, async ({ browser }) => {
      const page = await openAsWriter(browser, path);
      await follow(page, 'How the Story Atlas works', helpAddress);
      await page.context().close();
    });
  }

  test('Characters leads to the guide about building a character', async ({ browser }) => {
    const page = await openAsWriter(browser, `${planAddress}/characters`);
    await follow(page, 'How to build a character', guideAddress);
    await page.context().close();
  });

  test('the page about Story Atlas leads to the same guide', async ({ page }) => {
    await openAsVisitor(page, '/c/story-atlas');
    await page.getByRole('link', { name: /How to build a character/ }).click();
    await expect(page).toHaveURL(guideAddress);
  });

  test('the Wizard of Oz page leads to the writing prompts', async ({ page }) => {
    await openAsVisitor(page, '/c/retell-the-wonderful-wizard-of-oz');
    await page.getByRole('link', { name: 'Writing prompts', exact: true }).click();
    await expect(page).toHaveURL(/\/prompts$/);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
  });

  test('a guide that names the plan leads to the page about it', async ({ page }) => {
    await openAsVisitor(page, '/guides/characters/making-characters-people-care-about');
    await page.getByRole('main').getByRole('link', { name: 'Story Atlas', exact: true }).click();
    await expect(page).toHaveURL(/\/c\/story-atlas$/);
  });

  test('the guide about story ideas leads to the writing prompts', async ({ page }) => {
    await openAsVisitor(page, '/guides/start/finding-a-story-idea');
    await page
      .getByRole('main')
      .getByRole('link', { name: 'writing prompts', exact: true })
      .click();
    await expect(page).toHaveURL(/\/prompts$/);
  });
});

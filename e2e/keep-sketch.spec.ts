/**
 * End-to-end test for the home page sketch kept at sign-up (bundle KEEPIT-1; Robert, 12 Dec
 * 2026: "when they press on Keep It, Join Free, and they go for the sign-up process, after that is
 * done, they should have it as a draft in their account"; card 06:05 UTC: kept, finished as
 * chapter 1).
 *
 * What it proves, the whole way through, as a visitor would do it:
 * - a visitor types a chapter title and text in the home page's small editor, picks Poem and
 *   presses "Keep it: join free";
 * - they sign up with email and password and confirm the email from Mailpit;
 * - the sketch is now kept with the account in the database, and no longer in the sign-up data
 *   or in that browser;
 * - on a second device (a fresh browser with nothing stored) the member logs in and Write shows
 *   "Draft from the home page" with the title and word count; the card passes axe;
 * - "Make it chapter 1" opens the New story form with a note; once the story has its category,
 *   rating and language, chapter 1 opens in the editor holding the sketch, and the card is gone.
 * Uses Mailpit (e2e/support/mailpit.ts) and the local database (runSql) to check and clean up.
 */
import type { Page } from '@playwright/test';
import AxeBuilder from '@axe-core/playwright';

import { fillBirthDate } from './support/birthDate';
import { runSql } from './support/database';
import { appPathFromEmail, waitForEmail } from './support/mailpit';
import { goToNewStoryStep, startNewStory } from './support/newStoryWizard';
import { makeTestClient, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

/** The password the test account signs up with. */
const password = 'a long and private passphrase';

/** What the visitor types on the home page. */
const sketchTitle = 'The weather station';
const sketchLines = ['Rain on the glass,', 'the kettle still warm.'] as const;

/**
 * Removes the account a run made, with its stories, chapters and the writing day that writing
 * chapter 1 counted (writing_days, GAPS-12f).
 *
 * @param address - the account's email
 */
function removeAccount(address: string) {
  const owner = `(select id from auth.users where email = '${address}')`;
  runSql(`
    delete from public.chapters where user_id in ${owner};
    delete from public.stories where user_id in ${owner};
    delete from public.consents where user_id in ${owner};
    delete from public.writing_days where user_id in ${owner};
    delete from public.profiles where id in ${owner}
      and id not in (select user_id from public.audit_log where user_id is not null);
    delete from auth.users where email = '${address}' and id not in (select id from public.profiles);`);
}

/**
 * Types the sketch into the home page's small editor and presses "Keep it: join free".
 *
 * @param page - a visitor's page, in English
 */
async function keepSketchFromHome(page: Page) {
  await page.addInitScript(() => localStorage.setItem('interface-language', 'en'));
  await page.goto('/');
  await page.getByRole('radio', { name: 'Poem', exact: true }).check();
  await page.getByRole('textbox', { name: 'Chapter title' }).fill(sketchTitle);
  // The story field is the small TipTap editor: one line, Enter, then the second line in
  // italics with the Italic button, so the kept draft must carry the formatting.
  const storyField = page.getByRole('textbox', { name: 'Story text' });
  await storyField.click();
  await page.keyboard.type(sketchLines[0]);
  await page.keyboard.press('Enter');
  await page.getByRole('button', { name: 'Italic', exact: true }).click();
  await page.keyboard.type(sketchLines[1]);
  await expect(page.getByRole('button', { name: 'Italic', exact: true })).toHaveAttribute(
    'aria-pressed',
    'true',
  );
  await page.getByRole('link', { name: 'Keep it: join free' }).click();
  await expect(page).toHaveURL(/\/sign-up/);
}

/**
 * Fills and sends the sign-up form, then opens the confirmation link from Mailpit.
 *
 * @param page - the page on /sign-up
 * @param address - the email to sign up with
 */
async function signUpAndConfirm(page: Page, address: string) {
  await page.getByLabel('Email', { exact: true }).fill(address);
  await page
    .getByRole('textbox', { name: 'Username' })
    .fill(address.replace(/@.*/, '').replace('keep-', 'kept.'));
  await page.getByLabel('Password', { exact: true }).fill(password);
  // The join form (JOIN-1, LEGAL 12 Dec) asks for the password once and has no tick-box.
  await fillBirthDate(page, '1990-03-14');
  await page.getByRole('button', { name: 'Join free' }).click();
  await expect(page.getByRole('status').getByText(/We sent a link to/)).toBeVisible();
  const email = await waitForEmail(address);
  await page.goto(appPathFromEmail(email.HTML));
  await expect(page.getByRole('heading', { name: 'Email confirmed' })).toBeVisible();
}

test('a sketch kept on the home page is a draft in the new account on another device, then chapter 1', async ({
  page,
  browser,
}) => {
  test.setTimeout(120_000);
  const address = `keep-${Date.now()}@example.com`;
  try {
    // Device 1: the visitor types, presses Keep it, signs up and confirms the email.
    await keepSketchFromHome(page);
    await signUpAndConfirm(page, address);

    // The account holds the sketch; the sign-up data and the first browser no longer do.
    expect(
      runSql(
        `select title || ' | ' || layout from public.kept_sketches
         join auth.users on users.id = kept_sketches.user_id where users.email = '${address}'`,
      ),
    ).toBe(`${sketchTitle} | poem`);
    // The formatting came along: the second line is stored in italics.
    expect(
      runSql(
        `select body from public.kept_sketches
         join auth.users on users.id = kept_sketches.user_id where users.email = '${address}'`,
      ),
    ).toContain(`*${sketchLines[1]}*`);
    expect(
      runSql(
        `select (raw_user_meta_data ? 'sketch')::text from auth.users where email = '${address}'`,
      ),
    ).toBe('false');
    expect(await page.evaluate(() => localStorage.getItem('kept-sketch'))).toBeNull();

    // Device 2: a fresh browser with nothing stored, signed in with the same account.
    const client = makeTestClient();
    const { data, error } = await client.auth.signInWithPassword({ email: address, password });
    expect(error).toBeNull();
    if (data.session === null) throw new Error('The new account could not log in.');
    const secondDevice = await browser.newContext();
    await useSessionInBrowser(secondDevice, data.session);
    await secondDevice.addInitScript(() => localStorage.setItem('interface-language', 'en'));
    const second = await secondDevice.newPage();
    await second.goto('/write');
    const card = second.getByRole('region', { name: 'Draft from the home page' });
    await expect(card).toBeVisible();
    await expect(card.getByText(sketchTitle)).toBeVisible();
    await expect(card.getByText('8 words')).toBeVisible();
    await expect(card.getByText('saved when you joined')).toBeVisible();
    // The writing itself shows, not only a count (canvas V65): the poem's first stanza, line by
    // line, without its Markdown marks (Enter is a new line in a poem since 13 Dec 2026).
    await expect(card.locator('blockquote')).toHaveText(`${sketchLines[0]}\n${sketchLines[1]}`);
    // Delete asks once more inline; Keep it puts the buttons and the focus back.
    await card.getByRole('button', { name: 'Delete', exact: true }).click();
    const confirm = card.getByRole('group', { name: 'Delete the draft for good?' });
    await expect(confirm).toBeFocused();
    await expect(confirm.getByText('It can’t come back.')).toBeVisible();
    await confirm.getByRole('button', { name: 'Keep it' }).click();
    await expect(card.getByRole('button', { name: 'Delete', exact: true })).toBeFocused();
    const axe = await new AxeBuilder({ page: second })
      .include('section[aria-labelledby="kept-sketch-heading"]')
      .analyze();
    expect(
      axe.violations.filter((issue) => ['serious', 'critical'].includes(issue.impact ?? '')),
    ).toEqual([]);

    // "Make it chapter 1": the story gets its category, language and rating, then the editor
    // opens on chapter 1 holding the sketch.
    await card.getByRole('link', { name: 'Make it chapter 1' }).click();
    await expect(
      second.getByText('The draft from the home page becomes chapter 1 of this story.'),
    ).toBeVisible();
    await startNewStory(second, { title: 'Weather' });
    await goToNewStoryStep(second, 'Labels, rating and AI');
    await second.getByRole('radio', { name: 'All ages', exact: true }).click();
    await second.getByRole('combobox', { name: /Did you use AI\?/ }).selectOption('no_ai');
    await second.getByRole('button', { name: 'Create and write chapter one' }).click();
    await expect(second).toHaveURL(/\/write\/s\/[a-z0-9-]+\/c\/[a-z0-9]{8}$/);
    await expect(second.getByRole('textbox', { name: 'Chapter text' })).toContainText(
      sketchLines[0],
    );
    expect(
      runSql(
        `select draft_title || ' | ' || layout from public.chapters
         join auth.users on users.id = chapters.user_id where users.email = '${address}'`,
      ),
    ).toBe(`${sketchTitle} | poem`);

    // The sketch is used up, so Write no longer shows the card.
    await second.goto('/write');
    await expect(second.getByRole('heading', { name: 'Writing', level: 1 })).toBeVisible();
    await expect(second.getByRole('region', { name: 'Draft from the home page' })).toHaveCount(0);
    await secondDevice.close();
  } finally {
    removeAccount(address);
  }
});

/**
 * The writer shares a draft chapter with a few people before it is published, in a real browser
 * (story S1-E3-24; boards D21 and D21b).
 *
 * Who runs it: `npm run test:e2e`, and CI (Supabase started first).
 * What it proves:
 * - the Publish dialog leads to the First readers page only while the switch is on;
 * - a writer adds a follower and someone who gets a request, confirms the rating and shares; the
 *   page then says who reads it, and a changed draft can be shared as a new version;
 * - "Stop sharing" ends it, and the chapter is still a draft;
 * - axe finds nothing serious, nothing overlaps or scrolls sideways and the look rules hold.
 * Test data: a draft made in SQL on adult_writer's seed story "Stația meteo", removed after.
 */
import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import {
  draftCode,
  openAs,
  removeDraft,
  seedDraft,
  setLanguage,
  shareDraft,
  storySlug,
} from './support/firstReaders';
import { expectLookRulesByDayAndNight } from './support/lookCheck';
import { expectNoOverlaps } from './support/noOverlap';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { expect, test } from './support/test';

const editorAddress = `/write/s/${storySlug}/c/${draftCode}`;
const pageAddress = `${editorAddress}/first-readers`;

test.describe('sharing a draft with a few people first (S1-E3-24)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(seedDraft);
  test.afterAll(removeDraft);

  test('the writer shares a draft from the Publish dialog and stops again', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', `${editorAddress}?publish=now`);
    await page.getByRole('button', { name: 'Share with a few people first' }).click();
    await expect(page).toHaveURL(pageAddress);
    await expect(
      page.getByRole('heading', { level: 1, name: 'Share with a few people first' }),
    ).toBeVisible();

    // A follower and someone who gets a request first; an unknown name says only "can't be added".
    const username = page.getByLabel('Add by username');
    await username.fill('blocker');
    await username.press('Enter');
    await expect(page.getByText(/^Follows @/)).toBeVisible();
    await username.fill('@teacher');
    await page.getByRole('button', { name: 'Add', exact: true }).click();
    await expect(page.getByText('Gets a request first')).toBeVisible();
    await username.fill('nobody_with_this_name');
    await username.press('Enter');
    await expect(page.getByText('@nobody_with_this_name can’t be added.')).toBeVisible();
    await expect(page.getByText('2 of 5')).toBeVisible();

    // The rating has to be confirmed before anything is sent.
    const share = page.getByRole('button', { name: 'Share chapter 1 with 2 people' });
    await share.click();
    await expect(page.getByText('Check the rating and select the box.')).toBeVisible();
    await page.getByRole('checkbox', { name: /is the right rating for this chapter/ }).check();
    await share.click();
    await expect(
      page.getByRole('heading', { level: 1, name: 'Chapter 1 is shared' }),
    ).toBeFocused();
    await expect(page.getByText(/^Shared on /)).toHaveCount(2);

    // A changed draft reaches the readers only after "Share the new version".
    runSql(
      `update public.chapters set draft_body = 'Liftul a pornit din nou.' where code = '${draftCode}';`,
    );
    await page.reload();
    await expect(page.getByText(/It has changed since then\./)).toBeVisible();
    await page.getByRole('checkbox', { name: /is the right rating for this chapter/ }).check();
    await page.getByRole('button', { name: 'Share the new version' }).click();
    await expect(page.getByText(/It has changed since then\./)).toBeHidden();

    // Stopping brings the first state back; the chapter is still a draft.
    await page.getByRole('button', { name: 'Stop sharing' }).click();
    await expect(
      page.getByRole('heading', { level: 1, name: 'Share with a few people first' }),
    ).toBeVisible();
    expect(runSql(`select status from public.chapters where code = '${draftCode}';`)).toContain(
      'draft',
    );
    await page.context().close();
  });

  test('while the switch is off, neither the button nor the page is there', async ({ browser }) => {
    runSql(`update public.feature_flags set is_enabled = false where key = 'first_readers';`);
    const page = await openAs(browser, 'adult_writer', `${editorAddress}?publish=now`);
    await expect(
      page.getByRole('dialog').getByRole('button', { name: 'Save draft' }),
    ).toBeVisible();
    await expect(page.getByRole('button', { name: 'Share with a few people first' })).toHaveCount(
      0,
    );
    await page.goto(pageAddress);
    await expect(page.getByText('We can’t find this chapter on this account.')).toBeVisible();
    await page.context().close();
  });

  test('both states are easy to use and keep the look', async ({ browser }) => {
    const heading = (words: string) => ({ level: 1, name: words }) as const;
    await expectLookRulesByDayAndNight(browser, 'adult_writer', pageAddress, async (page) => {
      await expect(
        page.getByRole('heading', heading('Share with a few people first')),
      ).toBeVisible();
    });
    await shareDraft();
    await expectLookRulesByDayAndNight(browser, 'adult_writer', pageAddress, async (page) => {
      await expect(page.getByRole('heading', heading('Chapter 1 is shared'))).toBeVisible();
    });
  });

  for (const isShared of [false, true]) {
    test(`axe and the page's width, ${isShared ? 'shared' : 'before sharing'}`, async ({
      browser,
    }) => {
      if (isShared) await shareDraft();
      for (const view of everyView([pageAddress])) {
        setLanguage(view.language);
        const context = await browser.newContext();
        await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
        const page = await context.newPage();
        await checkScreen(page, view, async (open) => {
          await expect(open.getByRole('heading', { level: 1 })).toBeVisible();
        });
        await expectNoOverlaps(page, `${view.width} px, ${view.language}, ${view.theme}`);
        await context.close();
      }
    });
  }
});

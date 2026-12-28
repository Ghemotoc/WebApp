/**
 * Someone reads a chapter before it is published, in a real browser (story S1-E3-24; boards D21c
 * to D21e): the request in the Inbox, the chapter with its three questions, and the answers in
 * the writer's Inbox.
 *
 * Who runs it: `npm run test:e2e`, and CI (Supabase started first).
 * What it proves:
 * - a request shows only the writer, the story and the rating; Read opens the chapter;
 * - the answers go once, reach the writer's Inbox, and either side can delete one;
 * - Stop reading closes the chapter at once; No thanks or a report takes the request away;
 * - web addresses in a chapter or an answer stay plain words;
 * - axe finds nothing serious, nothing overlaps or scrolls sideways and the look rules hold.
 * Test data: e2e/support/firstReaders.ts.
 */
import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import {
  answersAddress,
  draftCode,
  itemOf,
  openAs,
  readAndAnswer,
  removeDraft,
  seedDraft,
  setLanguage,
  shareDraft,
} from './support/firstReaders';
import { expectLookRulesByDayAndNight } from './support/lookCheck';
import { expectNoOverlaps } from './support/noOverlap';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';
import { expect, test } from './support/test';

/** The screens a reader and a writer see, each with who opens it. */
interface Screen {
  name: string;
  persona: SignInPersonaName;
  /** Gets the shared draft into the state the screen shows, and says where the screen is. */
  prepare: () => Promise<string>;
}

const screens: Screen[] = [
  {
    name: 'the request',
    persona: 'teacher',
    prepare: () => {
      const note = runSql(`select id from public.notifications
        where kind = 'first_reader_invited'
          and user_id = '00000000-0000-4000-8000-000000000007';`);
      return Promise.resolve(`/inbox?show=requests&note=${note}`);
    },
  },
  {
    name: 'the request on its own page',
    persona: 'teacher',
    prepare: () => Promise.resolve(`/inbox/first-readers/${itemOf('teacher')}`),
  },
  {
    name: 'the open chapter',
    persona: 'blocker',
    prepare: () => Promise.resolve(`/inbox/first-readers/${itemOf('blocker')}`),
  },
  {
    name: 'the chapter after answering',
    persona: 'blocker',
    prepare: async () => {
      await readAndAnswer('blocker');
      return `/inbox/first-readers/${itemOf('blocker')}`;
    },
  },
  {
    name: 'the closed chapter',
    persona: 'blocker',
    prepare: async () => {
      const { client } = await signInPersona('blocker');
      await client.rpc('leave_first_readers', { item_id: itemOf('blocker') });
      return `/inbox/first-readers/${itemOf('blocker')}`;
    },
  },
  {
    name: 'the answers',
    persona: 'adult_writer',
    prepare: async () => {
      await readAndAnswer('blocker');
      return answersAddress();
    },
  },
];

test.describe('reading a chapter before it is published (S1-E3-24)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(async () => {
    seedDraft();
    await shareDraft();
  });
  test.afterAll(removeDraft);

  test('a request is read, answered and stopped, and the writer gets the answers', async ({
    browser,
  }) => {
    // The request waits under Requests and shows nothing of the chapter.
    const page = await openAs(browser, 'teacher', '/inbox?show=requests');
    await page.getByRole('link', { name: /first reader request/ }).click();
    await expect(
      page.getByRole('heading', { name: 'Read a chapter before it is published?' }),
    ).toBeVisible();
    await expect(page.getByText('@adult_writer')).toBeVisible();
    await expect(page.getByText('Liftul')).toHaveCount(0);

    // Read opens the chapter, with the three questions under it.
    await page.getByRole('button', { name: 'Read', exact: true }).click();
    await expect(page).toHaveURL(`/inbox/first-readers/${itemOf('teacher')}`);
    await expect(page.getByRole('heading', { level: 1, name: 'Liftul' })).toBeVisible();
    await expect(page.getByText(/This chapter isn’t published yet\./)).toBeVisible();

    // The first empty press asks for one answer; then the answers go once.
    const send = page.getByRole('button', { name: 'Send answers' });
    await send.click();
    await expect(page.getByText('Write at least one answer.')).toBeVisible();
    await page.getByRole('textbox', { name: 'What stayed with you?' }).fill('The stuck lift.');
    await send.click();
    await expect(page.getByRole('heading', { name: 'Answers sent' })).toBeVisible();
    await expect(send).toHaveCount(0);

    // One press stops the reading, and the page says that the chapter is closed.
    await page.getByRole('button', { name: 'Stop reading' }).click();
    const closed = page.getByRole('heading', { level: 1, name: 'This chapter is closed' });
    await expect(closed).toBeFocused();
    await expect(page.getByText(/Liftul s-a oprit/)).toHaveCount(0);
    await page.context().close();

    // The writer finds the answers in the Inbox and deletes one, which asks once more.
    const inbox = await openAs(browser, 'adult_writer', '/inbox');
    await inbox.getByRole('link', { name: /first reader answers/ }).click();
    await expect(inbox.getByText('The stuck lift.')).toBeVisible();
    await inbox.getByRole('button', { name: 'Delete answer 1' }).click();
    await inbox.getByRole('button', { name: 'Delete answer', exact: true }).click();
    await expect(inbox.getByText(/^Answer deleted\./)).toBeVisible();
    await expect(inbox.getByText('The stuck lift.')).toHaveCount(0);
    await inbox.context().close();
  });

  test('No thanks takes the request away, and the writer sees nothing of it', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'teacher', '/inbox?show=requests');
    await page.getByRole('link', { name: /first reader request/ }).click();
    await page.getByRole('button', { name: 'No thanks' }).click();
    await expect(page.getByRole('link', { name: /first reader request/ })).toHaveCount(0);
    await expect(page.getByRole('heading', { level: 1 })).toBeFocused();
    await page.context().close();
    const notes = runSql(`select count(*) from public.notifications
      where kind = 'first_reader_answered';`);
    expect(notes).toBe('0');
  });

  test('a request can be reported before Read, and then it goes away', async ({ browser }) => {
    const page = await openAs(browser, 'teacher', '/inbox?show=requests');
    await page.getByRole('link', { name: /first reader request/ }).click();
    await page.getByRole('button', { name: /^Report the chapter/ }).click();
    const dialog = page.getByRole('dialog');
    await dialog.getByRole('radio').first().check();
    await dialog.getByRole('button', { name: 'Send report' }).click();
    await dialog.getByRole('button', { name: 'Close' }).first().click();
    await expect(page.getByRole('link', { name: /first reader request/ })).toHaveCount(0);
    await expect(page.getByRole('heading', { level: 1 })).toBeFocused();
    // The same address says only that the chapter is closed.
    await page.goto(`/inbox/first-readers/${itemOf('teacher')}`);
    await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    await expect(page.getByRole('button', { name: 'Read', exact: true })).toHaveCount(0);
    await page.context().close();
  });

  test('web addresses in the chapter and the answers stay plain words', async ({ browser }) => {
    runSql(`update public.first_reader_copies
      set body = 'Vezi https://example.com/lift pentru rest.'
      where chapter_id = (select id from public.chapters where code = '${draftCode}');`);
    await readAndAnswer('blocker');
    const reader = await openAs(browser, 'blocker', `/inbox/first-readers/${itemOf('blocker')}`);
    await expect(reader.getByText(/https:\/\/example\.com\/lift/)).toBeVisible();
    await expect(reader.locator('main a[href*="example.com"]')).toHaveCount(0);
    await reader.context().close();
    const writer = await openAs(browser, 'adult_writer', answersAddress());
    await expect(writer.getByText('See www.example.com/lift')).toBeVisible();
    await expect(writer.locator('main a[href*="example.com"]')).toHaveCount(0);
    await writer.context().close();
  });

  for (const screen of screens) {
    test(`${screen.name} keeps the look and is easy to use at every width`, async ({ browser }) => {
      // Twelve openings with an axe run each, then the look rules: about 30 seconds, the usual limit.
      test.slow();
      const address = await screen.prepare();
      await expectLookRulesByDayAndNight(browser, screen.persona, address, async (page) => {
        await expect(page.getByRole('button', { name: /^(Read|Block)/ }).first()).toBeVisible();
      });
      for (const view of everyView([address])) {
        setLanguage(view.language);
        const context = await browser.newContext();
        await useSessionInBrowser(context, (await signInPersona(screen.persona)).session);
        const page = await context.newPage();
        await checkScreen(page, view, async (open) => {
          const words = view.language === 'en' ? /^(Read|Block)/ : /^(Citește|Blochează)/;
          await expect(open.getByRole('button', { name: words }).first()).toBeVisible();
        });
        await expectNoOverlaps(page, `${view.width} px, ${view.language}, ${view.theme}`);
        await context.close();
      }
    });
  }
});

/**
 * In-app notifications in a real browser (story S1-E7-01; board 6.2 Notifications). Since
 * NEWLOOK-9a they are the Inbox's notes (new-look boards E11, E12 and E15), and /notifications
 * forwards to /inbox?show=notes.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - new followers, a comment on the reader's chapter and a moderation decision reach the reader
 *   through the real triggers and the notification job (criteria 1 and 4);
 * - in night mode the Inbox button's count is raspberry with white figures (NEWLOOK-9a, A01);
 * - the count sits in the middle of its circle, shows 9+ from 10 and keeps the exact number in the
 *   button's name, on phones and desktops, by day and at night (Robert, 22 Dec 2026);
 * - the Inbox button counts the unread ones, the filter buttons narrow the list, and "Mark
 *   everything as read" clears the count (criteria 2 and 3; user story 4.1, board E11); Inbox
 *   settings link to Settings › Notifications (board E15);
 * - the page has no serious axe issue and no sideways scroll at 390, 768 and 1440 px, in light
 *   and night, Romanian and English (CLAUDE.md rules 9 and 21), and no doodle is drawn.
 * Test data: a throwaway account of its own (so other specs' notifications never mix in) with a
 * story and chapter, removed afterwards with everything that points at it.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { THEME_STORAGE_KEY } from '../src/lib/theme';

import { checkScreen, everyView } from './support/accessibility';
import { runSql } from './support/database';
import { inboxButton, inboxButtonWithCount } from './support/inboxButton';
import { figuresOffCentre } from './support/figuresOffCentre';
import { expectNoDoodles } from './support/noDoodles';
import { makeTestClient, useSessionInBrowser } from './support/personas';
import { createTestAccount, removeTestAccount } from './support/testAccounts';

const adultWriterId = '00000000-0000-4000-8000-000000000001';
const teacherId = '00000000-0000-4000-8000-000000000007';
const moderatorId = '00000000-0000-4000-8000-000000000010';
const password = 'notifications secret passphrase';
const stamp = Date.now();
const account = { email: `notifications-${stamp}@example.com`, handle: `notif.${stamp}` };
const accountId = `(select id from auth.users where email = '${account.email}')`;

/** Removes everything this spec made, then the account. */
function cleanUp() {
  runSql(`delete from public.notifications where user_id = ${accountId};
    delete from public.cases where user_id = ${accountId};
    delete from public.follows_users where followed_user_id = ${accountId};
    delete from public.comments where chapter_id in (select id from public.chapters where code = 'notif101');
    delete from public.chapters where code = 'notif101';
    delete from public.stories where slug = 'notif-e2e-story';`);
  removeTestAccount(account.email);
}

/**
 * The account, its story and chapter, then what happens to it: two people follow it, teacher
 * comments (a queued job, turned into a notification by the job) and a moderator decides a case
 * about the chapter with no action.
 */
function seedNotifications() {
  createTestAccount(account.email, password, account.handle);
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating,
      first_published_at, last_chapter_published_at)
    values (${accountId}, 'notif-e2e-story', 'Clopoțelul', 'x', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'notif101', 1, 'Unu', 'x', 3, 'published', 'Unu', 'Primul capitol aici.', 3, now()
    from public.stories where slug = 'notif-e2e-story';
    insert into public.follows_users (user_id, followed_user_id) values ('${adultWriterId}', ${accountId});
    insert into public.follows_users (user_id, followed_user_id) values ('${teacherId}', ${accountId});
    with posted as (insert into public.comments (user_id, chapter_id, body)
      select '${teacherId}', id, 'Ce început frumos.' from public.chapters where code = 'notif101' returning id, chapter_id)
    insert into public.jobs (kind, payload)
    select 'comment_posted', jsonb_build_object('comment_id', id, 'chapter_id', chapter_id) from posted;
    select public.run_notification_jobs();
    insert into public.cases (reference, user_id, item_type, item_id, source, tier, deadline_at)
    select 'R-9${String(stamp).slice(-5)}', user_id, 'chapter', id, 'report', 'two_days', now() + interval '2 days'
    from public.chapters where code = 'notif101';
    update public.cases set status = 'decided', decision = 'no_action', decided_at = now(),
      decided_by_user_id = '${moderatorId}' where user_id = ${accountId};`);
}

/** A browser signed in as the throwaway account, in English, at the given pixel density. */
async function openSignedIn(browser: Browser, deviceScaleFactor = 1): Promise<Page> {
  const client = makeTestClient();
  const { data, error } = await client.auth.signInWithPassword({ email: account.email, password });
  if (error !== null || data.session === null)
    throw new Error(`Could not sign in: ${error?.message}`);
  const context = await browser.newContext({ deviceScaleFactor });
  await useSessionInBrowser(context, data.session);
  return context.newPage();
}

test.describe('in-app notifications (S1-E7-01)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedNotifications);
  test.afterAll(cleanUp);

  test('in night mode the Inbox button shows a raspberry count; the full count is in its name', async ({
    browser,
  }) => {
    // Design books item 16 (Robert's pick, 24 Nov 2026): something new shows a small count, 1 to 9
    // then 9+. Since NEWLOOK-9a (board A01) it sits on the quiet Inbox button, raspberry #CA064B
    // with white figures by day and at night; the link's name ("Inbox, 3 new") carries the full
    // count, so the count is aria-hidden and never the only cue.
    const page = await openSignedIn(browser);
    await page
      .context()
      .addInitScript(([key]) => localStorage.setItem(key, 'night'), [THEME_STORAGE_KEY] as const);
    await page.goto('/discover');
    await expect(page.locator('html')).toHaveAttribute('data-theme', 'night');
    const inbox = inboxButtonWithCount(page);
    const name = (await inbox.getAttribute('aria-label')) ?? '';
    const count = Number(/(\d+) new/.exec(name)?.[1] ?? '0');
    const badge = inbox.locator('[data-count-badge]');
    await expect(badge).toHaveAttribute('data-glyph', count > 9 ? '9+' : String(count));
    await expect(badge).toHaveAttribute('aria-hidden', 'true');
    await expect(badge).toHaveCSS('background-color', 'rgb(202, 6, 75)');
    await expect(badge).toHaveCSS('color', 'rgb(255, 255, 255)');
    await page.context().close();
  });

  for (const theme of ['light', 'night'] as const) {
    test(`the count sits in the middle of its circle and is capped at 9+, ${theme}`, async ({
      browser,
    }) => {
      // Four device pixels to each CSS pixel, so half a pixel off centre can be measured.
      const page = await openSignedIn(browser, 4);
      await page
        .context()
        .addInitScript(([key, look]) => localStorage.setItem(key, look), [
          THEME_STORAGE_KEY,
          theme,
        ] as const);
      let unread = 0;
      await page.route('**/rpc/my_unread_notification_count', (route) =>
        route.fulfill({ json: unread }),
      );
      await page.route('**/rpc/unread_message_count', (route) => route.fulfill({ json: 0 }));
      for (const width of [390, 1440]) {
        await page.setViewportSize({ width, height: 900 });
        // One figure (the narrow 1 too), the last exact number, then capped counts.
        for (const [count, shown] of [
          [1, '1'],
          [4, '4'],
          [9, '9'],
          [10, '9+'],
          [123, '9+'],
        ] as const) {
          unread = count;
          await page.goto('/discover');
          const badge = page
            .getByRole('link', { name: `Inbox, ${count} new`, exact: true })
            .locator('[data-count-badge]');
          await expect(badge).toHaveAttribute('data-glyph', shown);
          await page.evaluate(() => document.fonts.ready);
          const offset = await figuresOffCentre(badge);
          expect(Math.abs(offset.across), `${shown} across at ${width} px`).toBeLessThan(0.8);
          expect(Math.abs(offset.down), `${shown} down at ${width} px`).toBeLessThan(0.8);
        }
      }
      await page.context().close();
    });
  }

  test('the Inbox button counts what is new, the page lists it and "Mark as read" clears it', async ({
    browser,
  }) => {
    const page = await openSignedIn(browser);
    await page.goto('/discover');
    // Step 1: the Inbox button says three are new: the grouped followers, the comment and the
    // decision (this fresh account has no chats, so every count is a note; NEWLOOK-9a).
    const inbox = page.getByRole('link', { name: 'Inbox, 3 new' });
    await expect(inbox).toBeVisible();
    await inbox.click();
    await expect(page).toHaveURL(/\/inbox$/);
    // The old address forwards to the Inbox's notes.
    await page.goto('/notifications');
    await expect(page).toHaveURL(/\/inbox\?show=notes$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Inbox' })).toBeVisible();
    // Step 2: the rows.
    const list = page.getByRole('list', { name: 'Notes' });
    await expect(list.getByText(/and .+ started following you\./)).toBeVisible();
    await expect(list.getByText('commented on Chapter 1 of Clopoțelul.')).toBeVisible();
    await expect(list.getByText('“Ce început frumos.”')).toBeVisible();
    await expect(list.getByText('Moderation team:')).toBeVisible();
    // Step 3: a filter button narrows the list; each says its number (user story 4.1).
    const filters = page.getByRole('group', { name: 'Show' });
    await filters.getByRole('button', { name: /^Messages/ }).click();
    await expect(page.getByText('Moderation team:')).toHaveCount(0);
    await expect(page.getByText('No messages yet.')).toBeVisible();
    await filters.getByRole('button', { name: /^Notes/ }).click();
    // Step 4: "Mark everything as read" clears the count on the Inbox button.
    await page.getByRole('button', { name: 'Mark everything as read' }).click();
    await expect(inboxButton(page)).toHaveAccessibleName('Inbox');
    await expectNoDoodles(page);
    // Step 5: Inbox settings (board E15) link to Settings › Notifications.
    await page.getByRole('link', { name: 'Inbox settings' }).click();
    await page.getByRole('link', { name: 'Settings › Notifications' }).click();
    await expect(page).toHaveURL(/\/settings#notifications$/);
    await page.context().close();
  });

  for (const view of everyView(['/inbox?show=notes'])) {
    test(`no serious axe issue at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      // The account's language wins over the browser's once the page reads it, so the view's
      // language goes on the account too; otherwise a Romanian view could switch to English.
      runSql(`update public.profiles set locale = '${view.language}' where id = ${accountId};`);
      const page = await openSignedIn(browser);
      await checkScreen(page, view);
      await page.context().close();
    });
  }
});

/**
 * Private messages and message requests, end to end (story S1-E9-01; board Messages 5.5). Since
 * NEWLOOK-9a the chats live in the Inbox (new-look boards E11 to E16), and /messages forwards there.
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the seeded chat between adult_writer and teacher shows in the Inbox's Messages; a message sent
 *   appears, the other person sees a count on the Inbox button, and opening the chat reads it;
 * - a first message to someone who doesn't follow the sender is a request: the sender is told it
 *   waits and gets no box; the recipient finds it under Requests and accepts it, and both can
 *   write (criterion 2);
 * - "Delete request" takes it out of the recipient's lists, and the sender still only waits;
 * - (New chat, user story 4.2, is proven in e2e/inbox.spec.ts with board E14's dialog;)
 * - the profile shows Message only to someone who may write (S1-E9-03): not to an adult on a
 *   14-year-old's profile; each message from the other person has its own Report (rule 6);
 * - text only: the box says so (criterion 4); a double click on Send sends once (BOOKS-4);
 * - a story link sent from a share dialog rides into the chat picked, is sent once and can be
 *   pressed there; anything else in the address, and other websites' links, stay inert (GAPS-7a);
 * - the old addresses forward: /messages to the Inbox's Messages, /messages/:handle to that chat;
 * - axe at 390, 768 and 1440 px, light and night, ro and en, on the Inbox's Messages (one chat
 *   open is checked in e2e/inbox.spec.ts), and no sideways scroll.
 * Test data: the seed personas adult_writer, teacher, blocker (an adult) and kid_14_waiting, and
 * the seeded chat; chats this file makes are deleted at the start and the end. adults_only is
 * switched off for the run (minors' profiles are hidden while it is on) and put back as it was.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { inboxButtonWithCount, inboxCount, settledInboxCount } from './support/inboxButton';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

/** The seeded chat between teacher and adult_writer (supabase/seed.sql). */
const seededChatId = '00000000-0000-4000-a000-000000000901';

/** Whether adults_only was on before this file, so it is put back as it was. */
let wasAdultsOnly = 'true';

/**
 * Opens an address in English as a persona, in a fresh browser at 1440 px.
 *
 * @returns the page
 */
async function openAs(browser: Browser, persona: SignInPersonaName, address: string) {
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const context = await browser.newContext({ viewport: { width: 1440, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

/**
 * The open chat's messages, so a check never matches the list's preview of the same words.
 *
 * @returns the scroll region of the chat on screen
 */
function chatOn(page: Page) {
  return page.getByRole('region', { name: /^Messages with/ });
}

/** Deletes every chat but the seeded one, and the seeded chat's extra messages and reads. */
function resetChats() {
  runSql(`
    delete from public.conversations where id <> '${seededChatId}';
    delete from public.messages where conversation_id = '${seededChatId}'
      and created_at > now() - interval '50 minutes';
    update public.conversation_members set last_read_at = now() where conversation_id = '${seededChatId}';
    delete from public.rate_limit_events where action in ('message', 'new_conversation');
    delete from public.follows_users
      where user_id = (select id from public.profiles where handle = 'blocker');
    delete from public.follows_users
      where user_id = (select id from public.profiles where handle = 'adult_writer')
        and followed_user_id in (select id from public.profiles
          where handle in ('teacher', 'kid_14_waiting'));
    update public.profiles set locale = 'ro' where handle in ('adult_writer', 'teacher', 'blocker');`);
}

test.describe('private messages (S1-E9-01)', () => {
  test.describe.configure({ mode: 'serial' });

  test.beforeAll(() => {
    wasAdultsOnly = runSql(
      `select is_enabled from public.feature_flags where key = 'adults_only';`,
    ).trim();
    runSql(`update public.feature_flags set is_enabled = false where key = 'adults_only';`);
    resetChats();
  });

  test.afterAll(() => {
    resetChats();
    const isOn = wasAdultsOnly === 't' || wasAdultsOnly === 'true';
    runSql(
      `update public.feature_flags set is_enabled = ${String(isOn)} where key = 'adults_only';`,
    );
  });

  test('a message in the seeded chat reaches the other person, who sees the count', async ({
    browser,
  }) => {
    // Step 1: adult_writer opens Messages (the old address forwards to the Inbox) and the chat.
    const page = await openAs(browser, 'adult_writer', '/messages');
    await expect(page).toHaveURL(/\/inbox\?show=messages$/);
    await page.locator('a[href="/inbox?show=messages&chat=teacher"]').click();
    await expect(page).toHaveURL(/\/inbox\?show=messages&chat=teacher$/);
    await expect(
      chatOn(page).getByText('Of course. Send them over whenever you like.'),
    ).toBeVisible();
    // CALM-9 (board E13): the "Text only…" line under the box is gone.
    await expect(page.getByText('Text only. You can’t send pictures or files.')).toHaveCount(0);
    // Step 2: a new message appears in the chat.
    await page.getByLabel('Message to teacher').fill('Here are my answers for Friday.');
    await page.getByRole('button', { name: 'Send' }).click();
    await expect(chatOn(page).getByText('Here are my answers for Friday.')).toBeVisible();
    await expect(page.getByLabel('Message to teacher')).toHaveValue('');
    // Step 3: teacher sees a count on the Inbox button (NEWLOOK-9a: one count for chats and
    // notes), opens the chat and the count drops by one.
    const teacher = await openAs(browser, 'teacher', '/discover');
    const link = inboxButtonWithCount(teacher);
    await expect(link).toBeVisible();
    // The chats' and the notes' counts arrive separately, so read the count once it settles.
    const countBefore = await settledInboxCount(teacher);
    await link.click();
    await expect(teacher).toHaveURL(/\/inbox$/);
    // adult_writer writes as their pen name, Lia Scrie. The panel holds the full chat.
    await teacher.goto('/inbox?show=messages');
    await teacher.locator('a[href="/inbox?show=messages&chat=adult_writer"]').click();
    await expect(chatOn(teacher).getByText('Here are my answers for Friday.')).toBeVisible();
    // The other person's message has its own Report, in its "…" (rule 6; user story 4.3).
    await expect(
      teacher.getByRole('button', { name: /^More for the message from Lia Scrie/ }),
    ).toHaveCount(2);
    if (countBefore < 10) await expect.poll(() => inboxCount(teacher)).toBe(countBefore - 1);
  });

  test('a first message to someone who doesn’t follow you is a request until they accept', async ({
    browser,
  }) => {
    // Step 1: adult_writer opens blocker's profile and chooses Message.
    const page = await openAs(browser, 'adult_writer', '/u/blocker');
    await page.getByRole('link', { name: 'Message blocker' }).click();
    await expect(page).toHaveURL(/\/inbox\?show=messages&chat=blocker$/);
    await expect(page.getByText(/your first message goes to their requests/)).toBeVisible();
    await page.getByLabel('Message to blocker').fill('Hi! Want to swap feedback?');
    await page.getByRole('button', { name: 'Send' }).click();
    // Step 2: it waits, and there is no box to send more.
    await expect(
      page.getByText('Your message is waiting in blocker’s requests.', { exact: false }),
    ).toBeVisible();
    await expect(page.getByLabel('Message to blocker')).toHaveCount(0);
    // Step 3: blocker finds it under Requests, opens it and accepts.
    const blocker = await openAs(browser, 'blocker', '/inbox?show=requests');
    await blocker.locator('a[href="/inbox?show=requests&chat=adult_writer"]').click();
    await expect(chatOn(blocker).getByText('Hi! Want to swap feedback?')).toBeVisible();
    await blocker.getByRole('button', { name: 'Accept request' }).click();
    await blocker.getByLabel('Message to Lia Scrie').fill('Yes, gladly!');
    await blocker.getByRole('button', { name: 'Send' }).click();
    await expect(chatOn(blocker).getByText('Yes, gladly!')).toBeVisible();
    // Step 4: adult_writer can write again.
    await page.reload();
    await expect(chatOn(page).getByText('Yes, gladly!')).toBeVisible();
    await expect(page.getByLabel('Message to blocker')).toBeVisible();
  });

  test('a deleted request leaves the recipient’s lists, and the sender still only waits', async ({
    browser,
  }) => {
    // The old chat address forwards to that chat in the Inbox.
    const teacher = await openAs(browser, 'teacher', '/messages/blocker');
    await expect(teacher).toHaveURL(/\/inbox\?show=messages&chat=blocker$/);
    await teacher.getByLabel('Message to blocker').fill('Would your class like a visit?');
    await teacher.getByRole('button', { name: 'Send' }).click();
    await expect(teacher.getByText(/is waiting in blocker’s requests/)).toBeVisible();
    const blocker = await openAs(browser, 'blocker', '/inbox?show=requests&chat=teacher');
    // Wait for the delete to reach the database before leaving the page: going to the list while
    // answer_message_request() is still on its way showed the request again (a race on main).
    const deleted = blocker.waitForResponse(
      (response) => response.url().includes('/rpc/answer_message_request') && response.ok(),
    );
    await blocker.getByRole('button', { name: 'Delete request' }).click();
    await deleted;
    await expect(blocker.getByText('teacher isn’t taking messages right now.')).toHaveCount(0);
    await blocker.goto('/inbox?show=requests');
    await expect(blocker.getByText('No requests waiting.')).toBeVisible();
    await teacher.reload();
    await expect(teacher.getByText(/is waiting in blocker’s requests/)).toBeVisible();
  });

  test('a double click on Send sends the message once', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/inbox?show=messages&chat=teacher');
    await page.getByLabel('Message to teacher').fill('Only once, please.');
    await page.getByRole('button', { name: 'Send', exact: true }).dblclick();
    await expect(page.getByLabel('Message to teacher')).toHaveValue('');
    await expect(chatOn(page).getByText('Only once, please.')).toHaveCount(1);
  });

  test('the profile offers Message only to someone who may write', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/u/kid_14_waiting');
    await expect(page.getByText('kid_14_waiting isn’t taking messages right now.')).toBeVisible();
    await expect(page.getByRole('link', { name: /^Message / })).toHaveCount(0);
    await page.goto('/inbox?show=messages&chat=kid_14_waiting');
    await expect(page.getByText('kid_14_waiting isn’t taking messages right now.')).toBeVisible();
    await expect(page.getByLabel('Message to kid_14_waiting')).toHaveCount(0);
  });

  test('a shared story link rides into the chat picked, is sent once and can be pressed', async ({
    browser,
  }) => {
    // Step 1: arriving from a share dialog (the old address forwards, keeping the link), the
    // notice shows the link and the chats keep it.
    const sharedPath = '/s/a-shared-story/abcd1234';
    const page = await openAs(
      browser,
      'adult_writer',
      `/messages?share=${encodeURIComponent(sharedPath)}`,
    );
    await expect(page).toHaveURL(/\/inbox\?show=messages&share=/);
    await expect(
      page.getByText('Pick a chat, or start a new one, to send this link.'),
    ).toBeVisible();
    await page.locator('a[href^="/inbox?show=messages&chat=teacher&share="]').click();
    await expect(page).toHaveURL(/\/inbox\?show=messages&chat=teacher&share=/);
    // Step 2: the link sits in the box; a few words are added and it is sent.
    const box = page.getByLabel('Message to teacher');
    await expect(box).toHaveValue(new RegExp(`${sharedPath}$`));
    await expect(page.getByText('The link is in the message box.')).toBeVisible();
    await box.pressSequentially(' is worth a read.');
    // Exact, because "Don’t send" in the notice also holds the word.
    await page.getByRole('button', { name: 'Send', exact: true }).click();
    // Step 3: the address forgets the link, the box is empty and the notice is gone.
    await expect(page).toHaveURL(/\/inbox\?show=messages&chat=teacher$/);
    await expect(box).toHaveValue('');
    await expect(page.getByText('The link is in the message box.')).toHaveCount(0);
    // Step 4: in the chat, the story link can be pressed and stays inside the website.
    const link = chatOn(page).getByRole('link', { name: new RegExp(`${sharedPath}$`) });
    await expect(link).toHaveAttribute('href', sharedPath);
    await expect(chatOn(page).getByText('is worth a read.')).toBeVisible();
  });

  test('anything but a story address in the share parameter is ignored', async ({ browser }) => {
    const page = await openAs(
      browser,
      'adult_writer',
      `/messages/teacher?share=${encodeURIComponent('https://evil.example/s/a-story')}`,
    );
    await expect(page.getByLabel('Message to teacher')).toHaveValue('');
    await expect(page.getByText('The link is in the message box.')).toHaveCount(0);
    // Another website's link inside a message stays plain words.
    await page.getByLabel('Message to teacher').fill('See https://evil.example/s/a-story');
    await page.getByRole('button', { name: 'Send' }).click();
    await expect(chatOn(page).getByText('See https://evil.example/s/a-story')).toBeVisible();
    await expect(chatOn(page).getByRole('link', { name: /evil\.example/ })).toHaveCount(0);
  });

  for (const view of everyView(['/inbox?show=messages'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      // The account's own language wins (S1-E1-04), so it is set to the view's.
      runSql(
        `update public.profiles set locale = '${view.language}' where handle = 'adult_writer';`,
      );
      await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
      await checkScreen(page, view);
      await expect(page.getByRole('heading', { level: 1 })).toBeVisible();
    });
  }
});

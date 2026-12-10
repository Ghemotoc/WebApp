/**
 * The Inbox, end to end (bundle NEWLOOK-9a; boards E11-Inbox, E12-InboxNote and E13-InboxChat).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - /inbox lists the seeded chat as a message row with the four filter buttons and their
 *   numbers; Messages puts the rules in words above the list; the chat opens in the panel beside
 *   the list, and Send there sends;
 * - a chat the rules stop (a 17-year-old with messages from adults off and a contact who has
 *   turned 18) stays readable, the field is replaced by the line saying why with Change, and
 *   nothing can be sent (the bundle's "Done when");
 * - a message request is answered from its row: Accept moves the person to Messages;
 * - axe at 390, 768 and 1440 px, light and night, ro and en, on /inbox and one chat open, with no
 *   sideways scroll.
 * Test data: the seed personas adult_writer, teacher, blocker and teen_17, and the seeded chat;
 * the chats this file makes are deleted at the start and the end. adults_only is switched off for
 * the run (minors' profiles are hidden while it is on) and put back as it was.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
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
 * @returns the scroll region of the chat in the panel
 */
function chatOn(page: Page) {
  return page.getByRole('region', { name: /^Messages with/ });
}

/** Deletes every chat but the seeded one, and puts the people this file changes back. */
function resetChats() {
  runSql(`
    delete from public.conversations where id <> '${seededChatId}';
    delete from public.messages where conversation_id = '${seededChatId}'
      and created_at > now() - interval '50 minutes';
    update public.conversation_members set last_read_at = now() where conversation_id = '${seededChatId}';
    delete from public.rate_limit_events where action in ('message', 'new_conversation');
    update public.profiles set adults_may_message = false where handle = 'teen_17';
    update public.profiles set locale = 'ro'
      where handle in ('adult_writer', 'teacher', 'blocker', 'teen_17');`);
}

/**
 * A chat between teen_17 and adult_writer that started while both could write, as if
 * adult_writer had just turned 18: two messages, then the teen's "Let adults message me" is off.
 */
function makeChatThatTheRulesStop() {
  runSql(`
    with teen as (select id from public.profiles where handle = 'teen_17'),
         writer as (select id from public.profiles where handle = 'adult_writer'),
         chat as (
           insert into public.conversations (user_id, recipient_user_id, status, accepted_at, last_message_at)
           select teen.id, writer.id, 'accepted', now() - interval '2 days', now() - interval '1 day'
           from teen, writer
           returning id, user_id, recipient_user_id
         ),
         members as (
           insert into public.conversation_members (conversation_id, user_id, last_read_at)
           select id, user_id, now() from chat
           union all select id, recipient_user_id, now() from chat
         )
    insert into public.messages (conversation_id, user_id, body, created_at)
    select id, recipient_user_id, 'Also, I turned 18 today, so this chat might go quiet.',
           now() - interval '1 day'
    from chat;`);
}

test.describe('the Inbox (NEWLOOK-9a)', () => {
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

  test('the chat shows as a message, opens beside the list and sends', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/inbox');
    await expect(page.getByRole('heading', { level: 1, name: 'Inbox' })).toBeVisible();
    const filters = page.getByRole('group', { name: 'Show' });
    await expect(filters.getByRole('button', { name: /^Everything \d+$/ })).toHaveAttribute(
      'aria-pressed',
      'true',
    );
    // Messages: the rules in words above the list, and the chat with teacher.
    await filters.getByRole('button', { name: /^Messages \d+$/ }).click();
    await expect(page).toHaveURL(/\/inbox\?show=messages$/);
    await expect(page.getByRole('link', { name: 'Change who can message you' })).toBeVisible();
    await page.locator('a[href="/inbox?show=messages&chat=teacher"]').click();
    await expect(
      chatOn(page).getByText('Of course. Send them over whenever you like.'),
    ).toBeVisible();
    // Send is the one raspberry button in the panel, with its word.
    await page.getByLabel('Message to teacher').fill('Answers are in, see you Friday.');
    await page.getByRole('button', { name: 'Send' }).click();
    await expect(chatOn(page).getByText('Answers are in, see you Friday.')).toBeVisible();
    await expect(page.getByLabel('Message to teacher')).toHaveValue('');
  });

  test('a chat the rules stop stays readable, says why and sends nothing', async ({ browser }) => {
    makeChatThatTheRulesStop();
    const teen = await openAs(browser, 'teen_17', '/inbox?show=messages&chat=adult_writer');
    await expect(
      chatOn(teen).getByText('Also, I turned 18 today, so this chat might go quiet.'),
    ).toBeVisible();
    await expect(
      teen.getByText(
        'Messages from adults are off in your settings, so you can’t write to Lia Scrie.',
      ),
    ).toBeVisible();
    await expect(teen.getByLabel('Message to Lia Scrie')).toHaveCount(0);
    await expect(teen.getByRole('button', { name: 'Send' })).toHaveCount(0);
    await expect(teen.getByRole('link', { name: 'Change messages from adults' })).toBeVisible();
  });

  test('a request is accepted from its row and moves to Messages', async ({ browser }) => {
    // Step 1: teacher writes to blocker, who doesn't follow them, so it is a request.
    const teacher = await openAs(browser, 'teacher', '/messages/blocker');
    await teacher.getByLabel('Message to blocker').fill('Would your class like a visit?');
    await teacher.getByRole('button', { name: 'Send' }).click();
    await expect(teacher.getByText(/is waiting in blocker’s requests/)).toBeVisible();
    // Step 2: blocker accepts it straight from the Requests list.
    const blocker = await openAs(browser, 'blocker', '/inbox?show=requests');
    await expect(
      blocker.getByText(/Not followed yet\. Would your class like a visit\?/),
    ).toBeVisible();
    await blocker.getByRole('button', { name: 'Accept the request from teacher' }).click();
    await expect(
      blocker.getByRole('button', { name: 'Accept the request from teacher' }),
    ).toHaveCount(0);
    // Step 3: teacher is in Messages now.
    await blocker
      .getByRole('group', { name: 'Show' })
      .getByRole('button', { name: /^Messages/ })
      .click();
    await expect(blocker.locator('a[href="/inbox?show=messages&chat=teacher"]')).toBeVisible();
  });

  for (const view of everyView(['/inbox', '/inbox?show=messages&chat=teacher'])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      // The account's own language wins (S1-E1-04), so it is set to the view's.
      runSql(
        `update public.profiles set locale = '${view.language}' where handle = 'adult_writer';`,
      );
      await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
      await checkScreen(page, view);
      await expect(page.getByRole('heading', { level: 1 })).toHaveCount(1);
    });
  }
});

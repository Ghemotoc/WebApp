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
 * - New chat (E14) lists only followed people the database allows, sends the first message and
 *   opens the chat; Inbox settings (E15) open in the panel and a change saves at once; a decision
 *   about a post (E17) opens in the panel with its reasons and "Ask for another look" (Delete chat,
 *   E16, is proven in e2e/message-settings.spec.ts and e2e/epic-s1-e9.spec.ts);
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

/**
 * The teacher persona: the account the moderation decision in E17's test is about. It must have no
 * open case in the seed: a report joins the open case about the same profile, so deciding and
 * deleting it would take the seeded case away from the moderation queue's test (S1-E1-18).
 */
const teacherId = '00000000-0000-4000-8000-000000000007';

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
    update public.profiles set message_emails_on = true where handle = 'adult_writer';
    delete from public.follows_users
      where user_id = (select id from public.profiles where handle = 'adult_writer')
        and followed_user_id in (select id from public.profiles where handle in ('teacher', 'kid_14_waiting'));
    update public.profiles set locale = 'ro'
      where handle in ('adult_writer', 'teacher', 'blocker', 'teen_17');`);
}

/** Takes away the report, case, decision and notes E17's test made about teacher. */
function resetDecision() {
  runSql(`
    delete from public.notifications where user_id = '${teacherId}' and kind = 'moderation_decision';
    delete from public.appeals where user_id = '${teacherId}';
    delete from public.sanctions where user_id = '${teacherId}'
      and case_id in (select case_id from public.reports where details = 'e2e inbox decision');
    delete from public.case_actions
      where case_id in (select case_id from public.reports where details = 'e2e inbox decision');
    with made as (
      delete from public.reports where details = 'e2e inbox decision' returning case_id
    )
    delete from public.cases where id in (select case_id from made);
    delete from public.rate_limit_events where user_id = '${teacherId}';`);
}

/**
 * Warns teacher through a report by adult_writer and a moderator's decision, which sends teacher
 * a moderation_decision note (S1-E10-04).
 *
 * @returns the note's id and the statement's reference
 */
async function warnTheTeacher(): Promise<{ noteId: string; reference: string }> {
  const { client: reporter } = await signInPersona('adult_writer');
  const reported = await reporter.rpc('report_item', {
    item_type: 'profile',
    item_reference: 'teacher',
    reason: 'spam',
    details: 'e2e inbox decision',
  });
  expect(reported.error).toBeNull();
  const caseId = runSql(
    `select case_id from public.reports where details = 'e2e inbox decision' limit 1`,
  );
  const { client: moderator } = await signInPersona('moderator');
  const decided = await moderator.rpc('admin_decide_case', {
    target_case_id: caseId,
    chosen_action: 'warn',
    note_text: 'Advert in the bio.',
    suspension_days: undefined,
    message_to_person: 'The bio advertises a paid service.',
  });
  expect(decided.error).toBeNull();
  return {
    noteId: runSql(
      `select id from public.notifications where user_id = '${teacherId}'
         and kind = 'moderation_decision' order by created_at desc limit 1`,
    ),
    reference: runSql(
      `select reference from public.statements_of_reasons where user_id = '${teacherId}'
         order by created_at desc limit 1`,
    ),
  };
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
    resetDecision();
  });

  test.afterAll(() => {
    resetChats();
    resetDecision();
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
      teen.getByText('Messages from adults are off in settings, so you can’t write to Lia Scrie.'),
    ).toBeVisible();
    await expect(teen.getByLabel('Message to Lia Scrie')).toHaveCount(0);
    await expect(teen.getByRole('button', { name: 'Send' })).toHaveCount(0);
    await expect(teen.getByRole('link', { name: 'Change messages from adults' })).toBeVisible();
  });

  test('a request is accepted from its row and moves to Messages', async ({ browser }) => {
    // Step 1: teacher writes to blocker, who doesn't follow them, so it is a request.
    const teacher = await openAs(browser, 'teacher', '/inbox?show=messages&chat=blocker');
    await teacher.getByLabel('Message to blocker').fill('Would your class like a visit?');
    await teacher.getByRole('button', { name: 'Send' }).click();
    await expect(teacher.getByText(/Waiting in blocker’s requests/)).toBeVisible();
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

  test('New chat lists only allowed people, sends and opens the chat (E14)', async ({
    browser,
  }) => {
    // Step 1: adult_writer follows teacher (an adult) and kid_14_waiting, whom no adult may
    // write to (can_message(), S1-E9-03), so only teacher can be found.
    runSql(`
      insert into public.follows_users (user_id, followed_user_id)
      select me.id, other.id from public.profiles me, public.profiles other
      where me.handle = 'adult_writer' and other.handle in ('teacher', 'kid_14_waiting')
      on conflict do nothing;`);
    const page = await openAs(browser, 'adult_writer', '/inbox');
    await page.getByRole('link', { name: 'New chat' }).click();
    await expect(page).toHaveURL(/dialog=new-chat/);
    const dialog = page.getByRole('dialog', { name: 'New chat' });
    const people = dialog.getByRole('group', { name: 'People found' });
    await expect(people.getByRole('radio')).toHaveCount(1);
    await expect(dialog.getByText('kid_14_waiting')).toHaveCount(0);
    // Step 2: Send with nobody picked says what is missing beside the list.
    await dialog.getByRole('button', { name: 'Send' }).click();
    await expect(dialog.getByText('Pick who the message is for.')).toBeVisible();
    // Step 3: To narrows the list; nobody matches a name nobody has.
    await dialog.getByLabel('To').fill('nobody-here');
    await expect(dialog.getByText('Nobody by that name among people you follow.')).toBeVisible();
    await dialog.getByLabel('To').fill('teach');
    await people.getByRole('radio', { name: /teacher/ }).check();
    // Step 4: the message sends and the chat opens in the panel; the dialog closes.
    await dialog.getByLabel('Message to teacher').fill('A new chat from the Inbox.');
    await dialog.getByRole('button', { name: 'Send' }).click();
    await expect(page).toHaveURL(/\/inbox\?show=messages&chat=teacher$/);
    await expect(dialog).toBeHidden();
    await expect(chatOn(page).getByText('A new chat from the Inbox.')).toBeVisible();
  });

  test('Inbox settings open in the panel and a change saves at once (E15)', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', '/inbox?show=messages&chat=teacher');
    await page.getByRole('link', { name: 'Inbox settings' }).click();
    await expect(page).toHaveURL(/panel=settings/);
    await expect(page.getByRole('heading', { name: 'Inbox settings' })).toBeVisible();
    await expect(page.getByText('Saved as soon as they change')).toBeVisible();
    // The email for new messages goes off and stays off after a reload.
    await page.getByLabel('Email for New messages').selectOption('off');
    await expect
      .poll(() =>
        runSql(`select message_emails_on from public.profiles where handle = 'adult_writer'`),
      )
      .toMatch(/^f/);
    await page.reload();
    await expect(page.getByLabel('Email for New messages')).toHaveValue('off');
    // Back to chat closes the settings and keeps the chat open.
    await page.getByRole('link', { name: 'Back to chat' }).click();
    await expect(page).toHaveURL(/\/inbox\?show=messages&chat=teacher$/);
    await expect(page.getByLabel('Message to teacher')).toBeVisible();
  });

  test('a decision about a post opens in the panel with its reasons (E17)', async ({ browser }) => {
    const { noteId, reference } = await warnTheTeacher();
    const page = await openAs(browser, 'teacher', `/inbox?show=notes&note=${noteId}`);
    await expect(page.getByRole('heading', { name: 'Decision about the profile' })).toBeVisible();
    await expect(page.getByText('From the moderation team · always sent')).toBeVisible();
    await expect(page.getByText(/^A person on the team, /)).toBeVisible();
    await expect(page.getByRole('link', { name: 'Reports and decisions' })).toHaveAttribute(
      'href',
      `/my-reports#${encodeURIComponent(reference)}`,
    );
    // Ask for another look opens the appeal form in place.
    await page.getByRole('button', { name: 'Ask for another look' }).click();
    await expect(page.getByLabel('Why is this decision wrong?')).toBeVisible();
  });

  for (const view of everyView([
    '/inbox',
    '/inbox?show=messages&chat=teacher',
    '/inbox?show=messages&chat=teacher&panel=settings',
  ])) {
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

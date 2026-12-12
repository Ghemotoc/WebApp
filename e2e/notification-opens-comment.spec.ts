/**
 * A notification about a comment opens the comment itself, in a real browser (E11, board
 * E11-Notifications, user story 4.1).
 *
 * Who runs it: `npm run test:e2e` (Supabase started first).
 * What it proves:
 * - the writer opens a notification about a comment on the whole chapter that sits on the second
 *   page of comments: the chapter opens with the comments loaded, more shown until the comment is
 *   there, and that comment in view and focused;
 * - a reader opens a notification about a reply: the reply itself is in view and focused.
 * Test data: a long chapter on a story by adult_writer, 25 comments by teacher on the whole chapter
 *   (the oldest is the one linked), the writer's reply to it and the two notifications. All
 *   removed afterwards.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const adultWriterId = '00000000-0000-4000-8000-000000000001';
const teacherId = '00000000-0000-4000-8000-000000000007';
/** The personas this spec signs in as, by their seeded IDs. */
const personaIds = { adult_writer: adultWriterId, teacher: teacherId } as const;
const storySlug = 'opencomment-e2e';
const chapterPath = `/s/${storySlug}/opcme001`;
/** The oldest comment (on the second page, newest first) and the writer's reply to it. */
const linkedCommentId = 'e1100000-0000-4000-8000-0000000000c1';
const replyId = 'e1100000-0000-4000-8000-0000000000c2';

/** Removes this spec's story, chapter, comments and notifications. */
function cleanUp() {
  runSql(`delete from public.notifications where chapter_id in
      (select id from public.chapters where code = 'opcme001');
    delete from public.comments where chapter_id in (select id from public.chapters where code = 'opcme001')
      and parent_comment_id is not null;
    delete from public.comments where chapter_id in (select id from public.chapters where code = 'opcme001');
    delete from public.chapters where code = 'opcme001';
    delete from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'ro' where id in ('${adultWriterId}', '${teacherId}');`);
}

/** The story, a chapter long enough that its comments start below the screen, and the comments. */
function seedData() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ('${adultWriterId}', '${storySlug}', 'Farul de pe stâncă', 'x', 'en',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'opcme001', 1, 'Unu', 'x', 400, 'published', 'Unu',
      (select string_agg('The keeper climbed the stairs again, counting each step out loud.', chr(10) || chr(10))
       from generate_series(1, 40)), 400, now()
    from public.stories where slug = '${storySlug}';
    insert into public.comments (id, user_id, chapter_id, body, created_at)
    select '${linkedCommentId}', '${teacherId}', id, 'The very first comment here.', now() - interval '1 day'
    from public.chapters where code = 'opcme001';
    insert into public.comments (user_id, chapter_id, body, created_at)
    select '${teacherId}', chapters.id, 'Comment number ' || number || '.', now() - number * interval '1 minute'
    from public.chapters, generate_series(1, 24) as number where code = 'opcme001';
    insert into public.comments (id, user_id, chapter_id, body, parent_comment_id)
    select '${replyId}', '${adultWriterId}', id, 'Thank you for reading so early.', '${linkedCommentId}'
    from public.chapters where code = 'opcme001';
    insert into public.notifications (user_id, kind, actor_user_ids, actor_count, story_id, chapter_id, comment_id)
    select recipient::uuid, wanted.kind::public.notification_kind, array[actor::uuid], 1, chapters.story_id,
      chapters.id, comment::uuid
    from public.chapters, (values
      ('${adultWriterId}', 'comment_on_chapter', '${teacherId}', '${linkedCommentId}'),
      ('${teacherId}', 'comment_reply', '${adultWriterId}', '${replyId}')
    ) as wanted (recipient, kind, actor, comment)
    where chapters.code = 'opcme001';`);
}

/** A page signed in as a persona, in English, with motion reduced. */
async function openAs(browser: Browser, persona: keyof typeof personaIds): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${personaIds[persona]}';`);
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.emulateMedia({ reducedMotion: 'reduce' });
  await page.goto('/notifications');
  return page;
}

/**
 * Opens the notification whose quote is the given comment.
 *
 * @param page - the page on the Inbox's notes (/notifications forwards there)
 * @param quote - the comment's words
 */
async function openNotification(page: Page, quote: string) {
  // In the Inbox (NEWLOOK-9a, board E12) a note on a chapter opens beside the list first; its
  // "Open in chapter N" goes to the exact place.
  await page
    .getByRole('listitem')
    .filter({ hasText: `“${quote}”` })
    .getByRole('link')
    .click();
  await page.getByRole('link', { name: /^Open in (chapter \d+|the chapter)$/ }).click();
}

test.describe('a notification opens the comment itself (E11)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedData);
  test.afterAll(cleanUp);

  test('a comment on the second page of comments is shown, in view and focused', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer');
    await openNotification(page, 'The very first comment here.');
    await expect(page).toHaveURL(new RegExp(`${chapterPath}#comment-${linkedCommentId}$`));
    const comment = page.locator(`#comment-${linkedCommentId}`);
    await expect(comment).toBeFocused();
    await expect(comment).toBeInViewport();
    await expect(comment.getByText('The very first comment here.')).toBeVisible();
    await page.context().close();
  });

  test('a reply opens at the reply itself', async ({ browser }) => {
    const page = await openAs(browser, 'teacher');
    await openNotification(page, 'Thank you for reading so early.');
    await expect(page).toHaveURL(new RegExp(`${chapterPath}#comment-${replyId}$`));
    const reply = page.locator(`#comment-${replyId}`);
    await expect(reply).toBeFocused();
    await expect(reply).toBeInViewport();
    await page.context().close();
  });
});

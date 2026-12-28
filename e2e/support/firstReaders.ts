/**
 * The draft and the people the first readers specs use (story S1-E3-24): a draft chapter 1 on
 * adult_writer's seed story "Stația meteo", a follower who can open it at once (blocker) and a
 * teacher who gets a request first.
 *
 * Who uses it: e2e/first-readers.spec.ts (the writer) and e2e/first-reading.spec.ts (the reader).
 * One worker runs every spec, so the two never use the draft at the same time.
 */
import type { Browser, Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './accessibility';
import { runSql } from './database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './personas';

const storyId = '00000000-0000-4000-9000-000000000001';
const writerId = '00000000-0000-4000-8000-000000000001';
const followerId = '00000000-0000-4000-8000-000000000015';
const teacherId = '00000000-0000-4000-8000-000000000007';

/** The draft's code. */
export const draftCode = 'frdraft1';

/** The story the draft belongs to. */
export const storySlug = 'statia-meteo-seed01';

/** The three questions the writer asks. */
export const questions = [
  'What stayed with you?',
  'Where did you want more?',
  'Which line would you keep?',
];

/** Sets the profile language of everyone in these specs. */
export function setLanguage(language: 'ro' | 'en') {
  runSql(`update public.profiles set locale = '${language}'
    where id in ('${writerId}', '${followerId}', '${teacherId}');`);
}

/** Takes the draft and everything shared from it away, and puts the language back. */
export function removeDraft() {
  runSql(`delete from public.first_reader_copies where chapter_id in
      (select id from public.chapters where code = '${draftCode}');
    delete from public.first_readers where chapter_id in
      (select id from public.chapters where code = '${draftCode}');
    delete from public.notifications
      where kind in ('first_reader_invited', 'first_reader_answered');
    delete from public.chapters where code = '${draftCode}';
    delete from public.follows_users
      where user_id = '${followerId}' and followed_user_id = '${writerId}';
    update public.feature_flags set is_enabled = false where key = 'first_readers';`);
  setLanguage('ro');
}

/** A draft chapter, a follower to share it with, English for everyone and the switch on. */
export function seedDraft() {
  removeDraft();
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status)
    values ('${storyId}', '${writerId}', '${draftCode}', 1, 'Liftul',
      'Liftul s-a oprit între etajele trei și patru.', 8, 'draft');
    insert into public.follows_users (user_id, followed_user_id)
      values ('${followerId}', '${writerId}') on conflict do nothing;
    update public.feature_flags set is_enabled = true where key = 'first_readers';`);
  setLanguage('en');
}

/** Shares the draft through the database, the way the writer's page does. */
export async function shareDraft() {
  const { client } = await signInPersona('adult_writer');
  const { error } = await client.rpc('share_with_first_readers', {
    chapter_code: draftCode,
    people: ['blocker', 'teacher'],
    questions,
  });
  if (error !== null) throw new Error(`Could not share the draft: ${error.message}`);
}

/** The item one person got when the draft was shared with them. */
export function itemOf(person: 'blocker' | 'teacher'): string {
  const readerId = person === 'blocker' ? followerId : teacherId;
  return runSql(`select reader.id from public.first_readers reader
    join public.chapters chapter on chapter.id = reader.chapter_id
    where chapter.code = '${draftCode}' and reader.reader_user_id = '${readerId}';`);
}

/** The address of the answers one person sent, as the writer opens them. */
export function answersAddress(): string {
  const sentId = runSql(`select distinct answer.sent_id from public.first_reader_answers answer
    join public.chapters chapter on chapter.id = answer.chapter_id
    where chapter.code = '${draftCode}';`);
  return `/inbox?answers=${sentId}`;
}

/** Says Read, or sends the three answers, the way the reader's page does. */
export async function readAndAnswer(person: 'blocker' | 'teacher') {
  const { client } = await signInPersona(person);
  const item = itemOf(person);
  if (person === 'teacher') {
    await client.rpc('answer_first_reader_request', { item_id: item, should_read: true });
  }
  const copy = runSql(`select copy.id from public.first_reader_copies copy
    join public.chapters chapter on chapter.id = copy.chapter_id
    where chapter.code = '${draftCode}' order by copy.created_at desc limit 1;`);
  const { error } = await client.rpc('send_first_reader_answers', {
    item_id: item,
    read_copy_id: copy,
    answers: ['The lift.', 'More of the third floor.', 'See www.example.com/lift'],
  });
  if (error !== null) throw new Error(`Could not send the answers: ${error.message}`);
}

/** Opens a page in English as a persona, in a fresh browser context. */
export async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  path: string,
): Promise<Page> {
  const context = await browser.newContext();
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/**
 * longContent: the longest content the database takes, for the size and fit checks (NEWLOOK-QA;
 * Robert's size and fit rules, 11 Dec 2026, "Checks the builder runs", item 2: "seed stories,
 * names, spaces and guides at the longest lengths the database allows").
 *
 * What it makes, once per run and removed afterwards:
 * - a throwaway writer account with a 30-character username (the most profiles_handle_length
 *   allows) and a 50-character pen name (profiles_pen_name_length), so no seed persona's name
 *   changes under another spec (the same reason e2e/support/testAccounts.ts exists);
 * - one published story by that writer whose title is as long as the rules allow: 200 characters
 *   (Robert, 11 Dec 2026), or the database's own limit while a migration has not raised
 *   stories_title_length to 200 yet; the spec says which it used;
 * - two published chapters, the first with a title of the same length;
 * - the story on the writer's own Reading shelf, so the Library shows it.
 * ensureTestMember() and signInTestMember() make and sign in any other throwaway adult member the
 * same way (the break test's member with nothing yet).
 * Who uses it: e2e/size-and-fit.spec.ts and e2e/break-test.spec.ts.
 * What it calls: runSql() for the rows, createTestAccount() for the account and the local
 * Supabase sign-in for the browser session. Test data only: an @example.com address and words
 * made up here (CLAUDE.md, Safety while building).
 */
import type { BrowserContext } from '@playwright/test';

import { runSql } from './database';
import { makeTestClient, useSessionInBrowser } from './personas';
import { createTestAccount } from './testAccounts';

/** The longest story and chapter title the size and fit rules allow (Robert, 11 Dec 2026). */
export const longestTitleAllowed = 200;

/** The throwaway accounts' password: synthetic, local only, never a real secret. */
const throwawayPassword = 'Size-Fit-Test-Account-2026!';

/** The long writer's address: synthetic, local only. */
export const longWriterEmail = 'long-writer-size-fit@example.com';

/** 30 characters, the most a username may have (profiles_handle_length). */
export const longHandle = 'examplewriterwithaverylongname';

/** 50 characters, the most a pen name may have (profiles_pen_name_length). */
export const longPenName = 'Alexandrina-Maximiliana Constantinescu-Wolkenstein';

/** The story's address and its chapters' codes (chapters_code_shape: eight letters or digits). */
export const longStorySlug = 'size-fit-e2e-longest-title';
export const longChapterCodes = ['sizefit1', 'sizefit2'] as const;

/** What the specs need to know about the long content once it is in the database. */
export interface LongContent {
  storyTitle: string;
  chapterTitle: string;
  /** The title length used, and whether the database already takes the full 200. */
  titleLength: number;
  databaseTakesLongestTitle: boolean;
}

/** Ordinary words, so a long title wraps the way a real one does. */
const titleWords =
  'The Lighthouse Keeper Who Counted Every Wave Before the Winter Storms Came Down Over the ' +
  'Black Sea Harbour and Never Once Told Anyone in Town What She Saw Moving Under the Water';

/**
 * Builds a title of exactly the length asked for, out of ordinary words.
 *
 * @param length - how many characters, spaces included
 * @returns the title, with no space at either end
 */
export function titleOfLength(length: number): string {
  const words = titleWords.split(' ');
  let title = '';
  // Step 1: add whole words, going round the list again if needed, while the next one still fits.
  for (let index = 0; ; index += 1) {
    const word = words[index % words.length] ?? '';
    const next = title === '' ? word : `${title} ${word}`;
    if (next.length > length) break;
    title = next;
  }
  // Step 2: fill the last few characters with the start of a word, so the length is exact.
  const room = length - title.length;
  if (room >= 2) return `${title} ${'Northward'.slice(0, room - 1)}`;
  return room === 1 ? `${title}s` : title;
}

/**
 * Reads the longest title a database check allows today.
 *
 * @param constraintName - for example 'stories_title_length'
 * @returns the number after the last "<=" in the check
 * Errors: throws when the check is missing or has no upper limit, so the spec stops at set-up.
 */
export function titleLimitInDatabase(constraintName: string): number {
  const definition = runSql(
    `select pg_get_constraintdef(oid) from pg_constraint where conname = '${constraintName}';`,
  );
  const limits = [...definition.matchAll(/<=\s*(\d+)/g)].map((match) => Number(match[1]));
  const limit = limits.at(-1);
  if (limit === undefined) throw new Error(`No upper limit found in ${constraintName}.`);
  return limit;
}

/**
 * Makes a throwaway adult member once; a later run finds it and reuses it. It gets the same state
 * as the adult_writer persona (supabase/seed.sql): a passed age check and Romania chosen, so the
 * account gate and the country step never stop a page.
 *
 * @param email - a synthetic @example.com address
 * @param handle - its username, 3 to 30 characters
 */
export function ensureTestMember(email: string, handle: string): void {
  const existing = runSql(`select count(*) from auth.users where email = '${email}';`);
  if (existing === '0') createTestAccount(email, throwawayPassword, handle);
  runSql(`update public.profiles set handle = '${handle}', locale = 'en',
      age_check_result = '18_or_over', age_checked_at = now(),
      age_check_method = 'facial_estimation', country_code = 'RO', country_chosen_at = now()
    where id = (select id from auth.users where email = '${email}');`);
}

/** Makes the long writer: a throwaway member with the longest username and pen name. */
function ensureLongWriter(): void {
  ensureTestMember(longWriterEmail, longHandle);
  runSql(`update public.profiles set pen_name = '${longPenName}'
    where id = (select id from auth.users where email = '${longWriterEmail}');`);
}

/** The writer's user ID, as SQL, for the statements below. */
const writerIdSql = `(select id from auth.users where email = '${longWriterEmail}')`;

/**
 * Removes the long story and everything hanging off it: comments, reports, library places. The
 * account stays, so a profile the audit log names is never a problem; the next run reuses it.
 */
export function removeLongContent(): void {
  runSql(`delete from public.reports where user_id = ${writerIdSql}
      or reported_user_id = ${writerIdSql};
    delete from public.comments where chapter_id in (select id from public.chapters
      where code in ('${longChapterCodes.join("', '")}'));
    delete from public.library_entries where user_id = ${writerIdSql};
    delete from public.chapters where code in ('${longChapterCodes.join("', '")}');
    delete from public.stories where slug = '${longStorySlug}';`);
}

/**
 * Puts the long content in the database, after removing any left from an earlier run.
 *
 * @returns the titles and the length used
 */
export function seedLongContent(): LongContent {
  ensureLongWriter();
  removeLongContent();
  // Step 1: the longest title both tables take, up to the 200 the rules allow.
  const storyLimit = titleLimitInDatabase('stories_title_length');
  const chapterLimit = titleLimitInDatabase('chapters_draft_title_length');
  const titleLength = Math.min(longestTitleAllowed, storyLimit, chapterLimit);
  const storyTitle = titleOfLength(titleLength);
  const chapterTitle = titleOfLength(titleLength).split(' ').reverse().join(' ');
  // Step 2: the story, published, for all ages, with a blurb of ordinary length.
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values (${writerIdSql}, '${longStorySlug}', '${storyTitle}',
      'A keeper of a lighthouse counts the waves each night and writes down what she sees.', 'en',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());`);
  // Step 3: two published chapters, the first with the long title, and the story on the shelf.
  runSql(`insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select stories.id, stories.user_id, codes.code, codes.place, codes.title, 'x', 60, 'published',
      codes.title, 'The lamp turned all night. She counted the waves and wrote each one down.'
        || E'\\n\\n' || 'In the morning the harbour was quiet and the boats were still in.', 60, now()
    from public.stories,
      (values ('${longChapterCodes[0]}', 1, '${chapterTitle}'),
              ('${longChapterCodes[1]}', 2, 'Morning')) as codes (code, place, title)
    where stories.slug = '${longStorySlug}';
    insert into public.library_entries (user_id, story_id, shelf)
    select user_id, id, 'reading' from public.stories where slug = '${longStorySlug}';`);
  return {
    storyTitle,
    chapterTitle,
    titleLength,
    databaseTakesLongestTitle: titleLength === longestTitleAllowed,
  };
}

/**
 * Sets the throwaway writer's saved language, which wins over the browser's on every device
 * (S1-E1-04).
 *
 * @param language - 'ro' or 'en'
 */
export function setLongWriterLanguage(language: 'ro' | 'en'): void {
  runSql(`update public.profiles set locale = '${language}' where id = ${writerIdSql};`);
}

/**
 * Opens every page of a browser context signed in as a throwaway member.
 *
 * @param context - a fresh browser context
 * @param email - the member's address (longWriterEmail, or one given to ensureTestMember)
 * Errors: throws when the local Supabase refuses the sign-in.
 */
export async function signInTestMember(context: BrowserContext, email: string): Promise<void> {
  const client = makeTestClient();
  const { data, error } = await client.auth.signInWithPassword({
    email,
    password: throwawayPassword,
  });
  if (error !== null || data.session === null) {
    throw new Error(`Could not sign ${email} in: ${error?.message ?? 'no session'}`);
  }
  await useSessionInBrowser(context, data.session);
}

/**
 * Opens every page of a browser context signed in as the long writer.
 *
 * @param context - a fresh browser context
 */
export async function signInLongWriter(context: BrowserContext): Promise<void> {
  await signInTestMember(context, longWriterEmail);
}

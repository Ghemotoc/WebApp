/**
 * The private reading streak, in a real browser (bundle IDEAS-1, part b; idea IDEA-20261031-13,
 * Robert's comments of 31 Oct 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI after every merge to main (Supabase started first).
 * What it proves:
 * - it is off until the reader turns it on in the Library, and then counts a minute of active
 *   reading in a chapter, showing the last seven days as bars and today's minutes (criteria 1
 *   and 2; the chart since READSET-2, board C01);
 * - the reader picks any target and an optional reminder time in Settings › Reading (READSET-1),
 *   and the Library shows "n of m minutes today", the target line and "Change target" (criterion
 *   2; READSET-2, redrawn to board C01 in NEWLOOK-6);
 * - an under-18 can't pick a reminder in quiet hours, 22:00 to 07:00 (criterion 3, Q50);
 * - the reminder notification reads "Your library: a few minutes of reading today?" and opens
 *   the Library's note (criterion 3);
 * - turning it off in Settings › Reading deletes the target, the reminder and the minutes
 *   (criterion 4);
 * - axe at 390, 768 and 1440 px, light and night, ro and en, on the Library with the note on.
 * Test data: the editor and teen_17 personas, and adult_writer's story "Ceasul de nisip" with one
 * chapter. Everything is removed at the start and the end.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const editorId = '00000000-0000-4000-8000-000000000012';
const teenId = '00000000-0000-4000-8000-000000000002';
const storySlug = 'reading-streak-e2e';

/** Twenty paragraphs, so the chapter can be scrolled. */
const longText = Array.from(
  { length: 20 },
  (_, index) =>
    `Paragraful ${index + 1}. Nisipul curgea încet, iar fiecare minut își avea locul lui.`,
).join('\\n\\n');

/** Removes the spec's story, streaks and reminders. */
function cleanUp() {
  runSql(`delete from public.reading_minutes where user_id in ('${editorId}', '${teenId}');
    delete from public.reading_habits where user_id in ('${editorId}', '${teenId}');
    delete from public.notifications where kind = 'reading_reminder' and user_id = '${editorId}';
    delete from public.follows_stories
      where story_id in (select id from public.stories where slug = '${storySlug}');
    delete from public.chapters where code = 'nisipun1';
    delete from public.stories where slug = '${storySlug}';
    update public.profiles set locale = 'ro' where handle = 'editor';`);
}

/**
 * The story with one published chapter, followed by both readers: a Library with nothing in it
 * shows only its first three parts (board C08, a new reader), and the streak's note is not one
 * of them.
 */
function seedStory() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ('00000000-0000-4000-8000-000000000001', '${storySlug}', 'Ceasul de nisip', 'x', 'ro',
      (select id from public.categories where slug = 'fiction'), 'ongoing', 'all_ages', now(), now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'nisipun1', 1, 'Capitol', 'x', 300, 'published', 'Primul minut', E'${longText}', 300, now()
    from public.stories where slug = '${storySlug}';
    insert into public.follows_stories (user_id, story_id)
    select reader.id, story.id from public.stories as story
    cross join (values ('${editorId}'::uuid), ('${teenId}'::uuid)) as reader (id)
    where story.slug = '${storySlug}';`);
}

/** The editor's streak, as a SQL answer: "target reminders time minutes". */
function editorStreak(): string {
  return runSql(`select coalesce(habit.daily_target_minutes::text, '-') || ' ' || habit.reminders_on
      || ' ' || coalesce(to_char(habit.reminder_time, 'HH24:MI'), '-') || ' '
      || coalesce((select sum(minutes)::text from public.reading_minutes where user_id = '${editorId}'), '0')
    from public.reading_habits as habit where habit.user_id = '${editorId}';`).trim();
}

/**
 * Opens an address as a persona, in English, on a device in Romania.
 *
 * @param withFakeClock - true to put the page on Playwright's clock before it loads, so every
 *   timer the page starts (the reading minute's interval) is one the test can move on; it then
 *   returns only once the streak has loaded, so the minute's timer is running
 * @returns the page
 */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  address: string,
  withFakeClock = false,
) {
  const context = await browser.newContext({ timezoneId: 'Europe/Bucharest' });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  // The clock goes in before the page loads: installed after, a timer the chapter started while
  // loading would run on real time and never fire when the test moves the clock on.
  if (!withFakeClock) {
    await page.goto(address);
    return page;
  }
  await page.clock.install();
  // The reader holds the app's other requests until its first paragraph is painted, and on the
  // fake clock that paint and the hold's own 1.5 s limit wait for the clock (src/lib/readerFirst.ts).
  // The minute's timer starts only once the streak (my_reading_habit) has answered, so the page
  // moves on past the hold and waits for that answer; a minute moved on before it never counted.
  const streakLoaded = page.waitForResponse((response) =>
    response.url().includes('my_reading_habit'),
  );
  await page.goto(address);
  await page.clock.runFor(1_600);
  await streakLoaded;
  return page;
}

/**
 * Closes the pages openAs() made, each with its own browser context. Left open, they kept running
 * (sessions, counts, a chapter on a stopped clock) behind every later spec in the same worker.
 *
 * @param pages - the pages to close
 */
async function closeAll(...pages: Page[]) {
  for (const page of pages) await page.context().close();
}

test.describe('the private reading streak (IDEAS-1 part b)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    seedStory();
    runSql(`update public.profiles set locale = 'en' where id in ('${editorId}', '${teenId}');`);
  });
  test.afterAll(cleanUp);

  test('it is off until the reader turns it on, then counts a minute of reading', async ({
    browser,
  }) => {
    // Step 1: off at first, with nothing counted.
    const library = await openAs(browser, 'editor', '/library');
    // The section's heading invites while it is off and names it once on (CALM-7c), so the
    // steps hold the section by its id, which the reminder links to.
    const note = library.locator('#reading-days');
    await expect(
      note.getByRole('heading', { level: 2, name: 'Keep a private reading streak' }),
    ).toBeVisible();
    await expect(note.getByRole('button', { name: 'Turn it on' })).toBeVisible();
    expect(editorStreak()).toBe('');
    await note.getByRole('button', { name: 'Turn it on' }).click();
    await expect(library.getByRole('region', { name: 'Reading days' })).toBeVisible();
    await expect(note.getByText('Minutes read today: 0')).toBeVisible();
    // Step 2: a minute of active reading in a chapter (the page's clock is moved on a minute).
    const chapter = await openAs(browser, 'editor', `/s/${storySlug}/nisipun1`, true);
    await expect(chapter.getByRole('heading', { level: 1, name: 'Primul minut' })).toBeVisible();
    await chapter.mouse.wheel(0, 300);
    const counted = chapter.waitForResponse((response) =>
      response.url().includes('add_reading_minute'),
    );
    await chapter.clock.runFor(61_000);
    await counted;
    // Step 3: the Library shows it.
    await library.reload();
    // The chart's last bar is today, with its minute for screen readers.
    const chart = note.getByRole('list', { name: 'Minutes read in the last seven days' });
    await expect(chart.getByRole('listitem')).toHaveCount(7);
    await expect(chart.getByRole('listitem').last()).toContainText('1 minute');
    await expect(note.getByText('Minutes read today: 1')).toBeVisible();
    expect(editorStreak()).toBe('- false - 1');
    await closeAll(library, chapter);
  });

  test('the reader picks any target and a reminder time in Settings, and the Library shows them', async ({
    browser,
  }) => {
    const settings = await openAs(browser, 'editor', '/settings#reading-days');
    const days = settings.locator('#reading-days');
    await days.getByLabel('Daily target, in minutes').fill('17');
    await days.getByLabel('Time', { exact: true }).fill('20:15');
    await days.getByLabel('Time', { exact: true }).blur();
    await days.getByRole('switch', { name: 'Remind me if I haven’t reached it' }).click();
    await expect.poll(editorStreak).toBe('17 true 20:15 1');
    await expect(days.getByText('Saved.')).toBeVisible();
    // The Library shows today's minutes against the target, the dashed target line and "Change
    // target", which leads back to Settings (board C01, NEWLOOK-6).
    const library = await openAs(browser, 'editor', '/library#reading-days');
    const note = library.getByRole('region', { name: 'Reading days' });
    await expect(note.getByText('1 of 17 minutes today')).toBeVisible();
    await expect(note.getByText('17 min', { exact: true })).toBeVisible();
    await note.getByRole('link', { name: 'Change target' }).click();
    await expect(library).toHaveURL(/\/settings#reading-days$/);
    await expect(library.getByLabel('Daily target, in minutes')).toHaveValue('17');
    await closeAll(settings, library);
  });

  test('the reminder reads gently and opens the Library’s note', async ({ browser }) => {
    // The test before turns the editor's reminder on for 20:15. After that time on the reader's
    // clock, send_reading_reminders() (every five minutes) sends a real one too, and the page would
    // show two. Mark today's reminder as sent and clear any already sent, so exactly one shows
    // whatever the hour CI runs at.
    runSql(`update public.reading_habits
      set last_reminded_on = (now() at time zone reading_habits.time_zone)::date
      where user_id = '${editorId}';
      delete from public.notifications where user_id = '${editorId}' and kind = 'reading_reminder';
      insert into public.notifications (user_id, kind) values ('${editorId}', 'reading_reminder');`);
    const page = await openAs(browser, 'editor', '/notifications');
    await expect(page.getByText('a few minutes of reading today?')).toBeVisible();
    await page.getByRole('link', { name: 'Open the library' }).first().click();
    await expect(page).toHaveURL(/\/library#reading-days$/);
    await expect(page.getByRole('region', { name: 'Reading days' })).toBeVisible();
    await closeAll(page);
  });

  test('an under-18 is not promised a streak', async ({ browser }) => {
    const page = await openAs(browser, 'teen_17', '/library');
    const note = page.locator('#reading-days');
    await expect(note.getByRole('button', { name: 'Turn it on' })).toBeVisible();
    await expect(note.getByRole('heading', { level: 2, name: 'Reading days' })).toBeVisible();
    await closeAll(page);
  });

  test('an under-18 can’t pick a reminder in quiet hours', async ({ browser }) => {
    const page = await openAs(browser, 'teen_17', '/settings#reading-days');
    const days = page.locator('#reading-days');
    await days.getByRole('button', { name: 'Turn it on' }).click();
    await expect(days.getByText('Not between 22:00 and 07:00', { exact: false })).toBeVisible();
    await days.getByLabel('Daily target, in minutes').fill('10');
    await days.getByLabel('Time', { exact: true }).fill('22:30');
    await days.getByLabel('Time', { exact: true }).blur();
    await days.getByRole('switch', { name: 'Remind me if I haven’t reached it' }).click();
    await expect(days.getByRole('status')).toContainText('Pick a time between 07:00 and 22:00');
    expect(
      runSql(`select reminders_on from public.reading_habits where user_id = '${teenId}';`).trim(),
    ).toBe('f');
    await closeAll(page);
  });

  for (const view of everyView(['/library#reading-days'])) {
    test(`axe: the Library with the note on at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      runSql(`update public.profiles set locale = '${view.language}' where handle = 'editor';`);
      await useSessionInBrowser(page.context(), (await signInPersona('editor')).session);
      await checkScreen(page, view);
      await expect(page.getByTestId('reading-days-chart')).toBeVisible();
    });
  }

  test('turning it off in Settings deletes the target, the reminder and the minutes', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'editor', '/settings#reading-days');
    const note = page.locator('#reading-days');
    await note.getByRole('button', { name: 'Turn off and delete the minutes' }).click();
    await expect(note.getByText('Deletes the target, the reminder')).toBeVisible();
    await note.getByRole('button', { name: 'Yes, turn it off' }).click();
    await expect(note.getByRole('button', { name: 'Turn it on' })).toBeVisible();
    expect(editorStreak()).toBe('');
    expect(
      runSql(`select count(*) from public.reading_minutes where user_id = '${editorId}';`).trim(),
    ).toBe('0');
    await closeAll(page);
  });
});

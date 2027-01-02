/**
 * A story from a film or audio prompt starts in the layout that fits (S1-E11-138).
 *
 * What it proves: "Start a play" on a film scene prompt opens a new story with the Screenplays genre
 * and its first chapter in the script layout; a "for the ear" prompt does the same with Audio drama
 * and the play layout.
 * Test data: two library prompts of this spec and the stories made from them, removed at the end.
 */
import { expect, test } from './support/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { goToLastNewStoryStep, startNewStory } from './support/newStoryWizard';
import { signInPersona, useSessionInBrowser } from './support/personas';

const cases = [
  {
    number: 990001,
    topic: 'film-scenes',
    genre: 'Screenplays',
    layout: 'script',
    title: 'Film prompt story (e2e)',
  },
  {
    number: 990002,
    topic: 'for-the-ear',
    genre: 'Audio drama',
    layout: 'play',
    title: 'Audio prompt story (e2e)',
  },
];

/** Removes what this spec made. */
function cleanUp() {
  runSql(`delete from public.stories where title in ('${cases.map((one) => one.title).join("', '")}');
    delete from public.writing_prompts where library_number in (990001, 990002);
    update public.profiles set locale = 'ro' where id = '00000000-0000-4000-8000-000000000001';`);
}

test.describe('a story from a film or audio prompt (S1-E11-138)', () => {
  test.beforeAll(() => {
    cleanUp();
    for (const { number, topic } of cases) {
      runSql(`insert into public.writing_prompts (prompt_kind, starts_on, library_number,
          writing_kind, topic, is_first_view, tag_names, prompt_en)
        values ('library', public.romania_today(), ${number}, 'play', '${topic}', false,
          '{"en": "E2E ${number}"}', 'Two people wait for a train (e2e).');`);
    }
    // The account's own language wins on every device (S1-E1-04).
    runSql(`update public.profiles set locale = 'en'
      where id = '00000000-0000-4000-8000-000000000001';`);
  });
  test.afterAll(cleanUp);

  for (const { number, genre, layout, title } of cases) {
    test(`a ${genre} prompt starts the first chapter as a ${layout}`, async ({ browser }) => {
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
      await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
      const page = await context.newPage();

      await page.goto(`/prompts/${number}`);
      await page
        .getByRole('link', { name: /^Start a play/ })
        .first()
        .click();
      await startNewStory(page, { title, category: 'Plays' });
      // The genre is already chosen, and the writer can take it away.
      await expect(page.getByRole('button', { name: `Remove ${genre}` })).toBeVisible();
      await goToLastNewStoryStep(page);
      await page.getByRole('radio', { name: 'Everyone', exact: true }).click();
      await page.getByRole('combobox', { name: /Did you use AI\?/ }).selectOption('no_ai');
      await page.getByRole('button', { name: 'Create and write chapter one' }).click();
      await expect(page).toHaveURL(/\/write\/s\/[a-z0-9-]+\/c\/[a-z0-9]{8}$/);

      expect(
        runSql(`select chapters.layout from public.chapters
          join public.stories on stories.id = chapters.story_id
          where stories.title = '${title}'`),
      ).toBe(layout);
    });
  }
});

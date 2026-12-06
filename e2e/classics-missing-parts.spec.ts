/**
 * Missing parts of a classic collection, in a real browser (boards B21-ClassicMissing and
 * B22-ReaderContents; Robert, 1 Dec 2026: the parts we don't have stay in the contents, greyed
 * out and unselectable; approved 3 Dec 2026).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the story page says how many parts are in the library and lists the missing ones in their
 *   place, greyed out, with "Not in the library" and no link;
 * - three or more missing parts in a row fold into one row, and "Show N" lists them;
 * - "Show missing parts" is on by default; turned off, only the parts you can read are listed;
 * - the reader's Contents lists the missing parts too, and marks the part being read;
 * - the story page passes axe and doesn't scroll sideways at 390, 768 and 1440 px.
 * Test data: one classic of its own, owned by adult_writer as a stand-in for the classics account,
 * with two published parts and six missing ones; removed afterwards. Visitors aren't signed in.
 */
import type { Page } from '@playwright/test';

import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';

const adultWriterId = '00000000-0000-4000-8000-000000000001';
const slug = 'classic-missing-e2e';
const authorName = 'Hafiz Testescu';

/** Removes this spec's story (its chapters and missing parts go with it) and author. */
function cleanUp() {
  runSql(`delete from public.chapters where code in ('mspe2e01', 'mspe2e02');
    delete from public.stories where slug = '${slug}';
    delete from public.classic_authors where name = '${authorName}';`);
}

/**
 * A collection of eight parts: Ghazal 1 and Ghazal 3 are in the library; Ghazal 2 is missing on
 * its own, Ghazals 4 to 8 are missing in a row.
 */
function seedClassic() {
  cleanUp();
  runSql(`insert into public.classic_authors (name, died_year) values ('${authorName}', 1390);
    insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at, classic_author_id)
    values ('${adultWriterId}', '${slug}', 'Poems from a test divan', 'x', 'en',
      (select id from public.categories where slug = 'poetry'), 'completed', 'all_ages',
      now() - interval '1 day', now() - interval '1 day',
      (select id from public.classic_authors where name = '${authorName}'));
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, codes.code, codes.position, codes.title, 'x', 1, 'published', codes.title,
      'Text.', 1, first_published_at
    from public.stories,
      (values ('mspe2e01', 1, 'Ghazal 1'), ('mspe2e02', 2, 'Ghazal 3')) as codes (code, position, title)
    where slug = '${slug}';
    insert into public.story_missing_parts (story_id, after_position, sequence, title)
    select id, parts.after_position, parts.sequence, parts.title
    from public.stories,
      (values (1, 1, 'Ghazal 2'), (2, 1, 'Ghazal 4'), (2, 2, 'Ghazal 5'), (2, 3, 'Ghazal 6'),
        (2, 4, 'Ghazal 7'), (2, 5, 'Ghazal 8')) as parts (after_position, sequence, title)
    where slug = '${slug}';`);
}

/** Opens an address in English, signed out. */
async function openInEnglish(page: Page, address: string) {
  await page.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  await page.goto(address);
}

test.describe('missing parts of a classic (B21, B22)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedClassic);
  test.afterAll(cleanUp);

  test('the story page lists the missing parts in their place, greyed out', async ({ page }) => {
    await openInEnglish(page, `/s/${slug}`);
    const contents = page.getByRole('region', { name: 'Parts' });
    await expect(
      contents.getByText(
        '2 of 8 parts are in the library. The others are listed in their place, greyed out.',
      ),
    ).toBeVisible();
    // The parts we have are links; Ghazal 2 is greyed out text, never a link.
    await expect(contents.getByRole('link', { name: 'Ghazal 1' })).toBeVisible();
    await expect(contents.getByRole('link', { name: 'Ghazal 3' })).toBeVisible();
    const single = contents.locator('[data-missing-part]').filter({ hasText: 'Ghazal 2' });
    await expect(single).toContainText('Not in the library');
    await expect(single.getByRole('link')).toHaveCount(0);
    // Ghazals 4 to 8 fold into one row; Show 5 lists them one by one.
    const run = contents.locator('[data-missing-run]');
    await expect(run).toContainText('Ghazal 4 to Ghazal 8');
    await expect(run).toContainText('5 not in the library');
    await run
      .getByRole('button', { name: 'Show 5: Ghazal 4 to Ghazal 8, not in the library' })
      .click();
    await expect(contents.locator('[data-missing-run]')).toHaveCount(0);
    await expect(contents.locator('[data-missing-part]')).toHaveCount(6);
    await expect(contents.getByText('Parts 1 to 8 of 8')).toBeVisible();
  });

  test('turning "Show missing parts" off lists only the parts you can read', async ({ page }) => {
    await openInEnglish(page, `/s/${slug}`);
    const contents = page.getByRole('region', { name: 'Parts' });
    const toggle = contents.getByRole('switch', { name: 'Show missing parts' });
    await expect(toggle).toHaveAttribute('aria-checked', 'true');
    await toggle.click();
    await expect(toggle).toHaveAttribute('aria-checked', 'false');
    await expect(contents.locator('[data-missing-part], [data-missing-run]')).toHaveCount(0);
    await expect(contents.getByRole('link', { name: /Ghazal/ })).toHaveCount(2);
    // B21: with the switch off, the list ends by saying how many are hidden.
    await expect(contents.getByText('6 missing parts hidden.')).toBeVisible();
  });

  test('the reader’s Contents lists the missing parts and marks the part being read', async ({
    page,
  }) => {
    await openInEnglish(page, `/s/${slug}/mspe2e02`);
    await page.getByTestId('chapter-bar').getByRole('button', { name: 'Contents' }).click();
    const panel = page.getByRole('region', { name: 'Contents' });
    await expect(panel.getByText('2 of 8 parts are in the library.')).toBeVisible();
    await expect(
      panel.locator('[data-missing-part]').filter({ hasText: 'Ghazal 2' }),
    ).toBeVisible();
    await expect(panel.locator('[data-missing-run]')).toContainText('Ghazal 4 to Ghazal 8');
    const current = panel.getByRole('link', { name: /Ghazal 3/ });
    await expect(current).toHaveAttribute('aria-current', 'page');
  });

  test('axe: the story page with missing parts at every width', async ({ page }) => {
    for (const view of everyView([`/s/${slug}`])) {
      await checkScreen(page, view);
    }
  });
});

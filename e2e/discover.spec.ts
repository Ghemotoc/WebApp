/**
 * Discover and the story lists in a real browser (stories S1-E5-01, S1-E5-09; boards 3.1, 3.10).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the top bar links to Discover, and Discover shows the board's shelves (five since LOOK-4b);
 *   the See all page lists this spec's stories, leaving the 16+ one out for a visitor (CLAUDE.md
 *   rule 18);
 * - a tag on the story page opens the tag page, whose filters go into the address and survive a
 *   reload (S1-E5-09, fourth criterion);
 * - an adult sees the 16+ story on the same page;
 * - the reader sorts by title both ways, and the sort is kept on the next list (S1-E5-02);
 * - an address for a list that doesn't exist says so;
 * - Discover and a category page pass axe and don't scroll sideways at 390, 768 and 1440 px,
 *   light and night, Romanian and English.
 * Test data: three stories of its own by adult_writer, one chapter each, all tagged
 * "e2e-farul", removed afterwards. Assertions use only these stories, so other specs publishing
 * at the same time don't change the result.
 */
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

const adultWriterId = '00000000-0000-4000-8000-000000000001';
const tag = 'e2e-farul';

/** This spec's stories: slug, title, category, language, status and rating. */
const stories = [
  ['disc-e2e-farul', 'Farul de la Sulina', 'fiction', 'ro', 'ongoing', 'all_ages'],
  ['disc-e2e-tide', 'Tide Tables', 'poetry', 'en', 'completed', 'all_ages'],
  ['disc-e2e-noapte', 'Noaptea lungă', 'fiction', 'ro', 'ongoing', '16_plus'],
] as const;

/** Removes this spec's stories, chapters and tag, and gives the teacher back Romanian. */
function cleanUp() {
  runSql(`update public.profiles set locale = 'ro' where handle = 'teacher';
    delete from public.chapters where code like 'disce%';
    delete from public.stories where slug like 'disc-e2e-%';
    delete from public.tags where normalised_name = '${tag}';`);
}

/** The three stories, each with one published chapter and the shared tag. */
function seedStories() {
  cleanUp();
  const rows = stories.map(
    ([slug, title, category, language, status, rating]) =>
      `('${adultWriterId}', '${slug}', '${title}', 'x', '${language}',
        (select id from public.categories where slug = '${category}'), '${status}', '${rating}',
        now(), now())`,
  );
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    values ${rows.join(',')};
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'disce' || substr(md5(slug), 1, 3), 1, 'Unu', 'x', 1, 'published', 'Unu',
      'Text.', 1, now() from public.stories where slug like 'disc-e2e-%';
    insert into public.tags (name, normalised_name, status) values ('${tag}', '${tag}', 'approved');
    insert into public.story_tags (story_id, tag_id, user_id)
    select stories.id, tags.id, stories.user_id from public.stories, public.tags
    where stories.slug like 'disc-e2e-%' and tags.normalised_name = '${tag}';`);
}

/** A visitor's page in English. */
async function openAsVisitor(browser: Browser, address: string): Promise<Page> {
  const context = await browser.newContext();
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  return page;
}

test.describe('Discover and story lists (S1-E5-01, S1-E5-09)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedStories);
  test.afterAll(cleanUp);

  test('the rows show without waiting for the list of every story, and no list is read twice (S1-E4-14)', async ({
    browser,
  }) => {
    const context = await browser.newContext({ locale: 'en-GB' });
    const page = await context.newPage();
    // Step 1: the list of every story never answers; every other list is counted and goes on.
    const asked: string[] = [];
    await page.route('**/rest/v1/rpc/browse_stories', async (route) => {
      const list = route.request().postDataJSON() as { list_kind: string; language?: string };
      if (list.list_kind === 'updated' && list.language === undefined) return;
      asked.push(JSON.stringify(list));
      await route.continue();
    });
    await page.goto('/discover');
    // Step 2: the rows are there all the same.
    await expect(
      page.getByRole('region', { name: 'Popular' }).getByRole('listitem').first(),
    ).toBeVisible();
    await expect(page.getByText('That’s every shelf')).toBeVisible();
    // Step 3: each list was asked for once at most, the ad slots' lists included.
    expect(asked).toHaveLength(new Set(asked).size);
    expect(asked.filter((list) => list.includes('"updated"'))).toEqual([]);
    await context.close();
  });

  test('a visitor finds the shelves from the top bar, without the 16+ story', async ({
    browser,
  }) => {
    const page = await openAsVisitor(browser, '/');
    // A visitor's Read is a menu on the website top bar (NEWLOOK-2, board A02): Discover opens it.
    await page.getByRole('banner').getByRole('button', { name: 'Read', exact: true }).click();
    await page.getByRole('menuitem', { name: 'Discover' }).click();
    // Board A04 (NEWLOOK-4): the page's heading names what the shelves hold.
    await expect(
      page.getByRole('heading', { level: 1, name: 'Stories, poems, plays and essays.' }),
    ).toBeVisible();
    // The board's rows; a visitor has no follows shelf.
    await expect(page.getByRole('region', { name: 'Popular', exact: true })).toBeVisible();
    await expect(
      page.getByRole('region', { name: 'New and rising writers', exact: true }),
    ).toBeVisible();
    await expect(page.getByRole('region', { name: 'Recently updated', exact: true })).toHaveCount(
      0,
    );
    // Every list keeps its See all page, which staff can still put back as a shelf.
    // An English visitor reads English (MARKETS-2c); "Any language" brings the Romanian story back.
    await page.goto('/discover/all/updated');
    await expect(page.getByRole('heading', { level: 1, name: 'Recently updated' })).toBeVisible();
    await expect(page.getByRole('link', { name: /Tide Tables/ })).toBeVisible();
    await expect(page.getByRole('link', { name: /Farul de la Sulina/ })).toHaveCount(0);
    await page.goto('/discover/all/updated?language=any');
    await expect(page.getByRole('link', { name: /Farul de la Sulina/ })).toBeVisible();
    await expect(page.getByRole('link', { name: /Tide Tables/ })).toBeVisible();
    await expect(page.getByRole('link', { name: /Noaptea lungă/ })).toHaveCount(0);
  });

  test('a tag no story uses says so, with the way back to Read', async ({ browser }) => {
    // User story 1.9: "No stories use #tag yet, with a link back to Read."
    const page = await openAsVisitor(browser, '/discover/t/nobody-uses-this-tag');
    await expect(page.getByText('No stories use #nobody-uses-this-tag yet')).toBeVisible();
    await page.getByRole('link', { name: 'Back to Read' }).click();
    await expect(page).toHaveURL(/\/discover$/);
  });

  test('a tag opens its page, and the filters stay in the address', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/s/disc-e2e-farul');
    await page.getByRole('list', { name: 'Tags' }).getByRole('link', { name: tag }).click();
    await expect(page).toHaveURL(new RegExp(`/discover/t/${tag}$`));
    // User story 1.9, board A09: the tag is the title, with its hash.
    await expect(page.getByRole('heading', { level: 1, name: `#${tag}` })).toBeVisible();
    // An English visitor reads English first; "Any language" shows the Romanian story too.
    await expect(page.getByText(/(^| )1 story\./)).toBeVisible();
    // The filters live in the "Filter and sort" panel (user story 1.5).
    await page.getByRole('button', { name: 'Filter and sort' }).click();
    await page
      .getByRole('group', { name: 'Filters' })
      .getByRole('combobox', { name: 'Language' })
      .selectOption({ label: 'Any language' });
    await expect(page.getByText(/(^| )2 stories\./)).toBeVisible();
    // Completed only: the status is a segmented control, so the reader clicks the segment's
    // visible label (its radio button is hidden inside it, G7c).
    const status = page.getByRole('group', { name: 'Status' });
    await status.getByText('Completed', { exact: true }).click();
    await expect(status.getByRole('radio', { name: 'Completed' })).toBeChecked();
    await expect(page).toHaveURL(/status=completed/);
    await page.getByRole('button', { name: 'Done' }).click();
    await expect(page.getByText(/(^| )1 story\./)).toBeVisible();
    await page.reload();
    await expect(page.getByRole('link', { name: /Tide Tables/ })).toBeVisible();
    await expect(page.getByRole('link', { name: /Farul de la Sulina/ })).toHaveCount(0);
  });

  test('an adult sees the 16+ story on the tag page', async ({ browser }) => {
    const context = await browser.newContext();
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
    const page = await context.newPage();
    await page.goto(`/discover/t/${tag}`);
    await expect(page.getByRole('link', { name: /Noaptea lungă/ })).toBeVisible();
  });

  test('an adult caps the ratings and leaves out a label (user story 1.5)', async ({ browser }) => {
    // The teacher's own language decides the page's, so it reads English here (cleanUp() gives
    // Romanian back).
    runSql(`update public.profiles set locale = 'en' where handle = 'teacher';`);
    const context = await browser.newContext();
    await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
    await useSessionInBrowser(context, (await signInPersona('teacher')).session);
    const page = await context.newPage();
    await page.goto(`/discover/t/${tag}?language=any`);
    await expect(page.getByRole('link', { name: /Noaptea lungă/ })).toBeVisible();
    await page.getByRole('button', { name: 'Filter and sort' }).click();
    // "Ratings up to: Everyone" leaves the Young Adult story out and goes into the address.
    await page.getByLabel('Ratings up to').selectOption({ label: 'Everyone' });
    await expect(page).toHaveURL(/upto=all_ages/);
    await expect(page.getByRole('link', { name: /Noaptea lungă/ })).toHaveCount(0);
    // A "Leave out" chip shows it is pressed by aria-pressed and goes into the address too.
    const drugs = page.getByRole('group', { name: 'Leave out' }).getByRole('button', {
      name: 'Drugs',
    });
    await drugs.click();
    await expect(drugs).toHaveAttribute('aria-pressed', 'true');
    await expect(page).toHaveURL(/without=drugs/);
    await page.getByRole('button', { name: 'Done' }).click();
    await expect(page.getByText(/Everyone · Leaving out 1 label/)).toBeVisible();
    await expect(page.getByRole('link', { name: /Tide Tables/ })).toBeVisible();
  });

  test('the reader sorts a list, and the sort is kept for the next list (S1-E5-02)', async ({
    browser,
  }) => {
    const page = await openAsVisitor(browser, `/discover/t/${tag}?language=any`);
    const cards = page.getByRole('link', { name: /Tide Tables|Farul de la Sulina/ });
    await page.getByRole('button', { name: 'Filter and sort' }).click();
    await page.getByLabel('Sort by').selectOption({ label: 'Title, Z to A' });
    await expect(page).toHaveURL(/sort=title_za/);
    await expect(cards.first()).toHaveAccessibleName(/Tide Tables/);
    await page.getByLabel('Sort by').selectOption({ label: 'Title, A to Z' });
    await expect(cards.first()).toHaveAccessibleName(/Farul de la Sulina/);
    // Another list in the same tab opens with the same sort.
    await page.goto('/discover/all/updated');
    await page.getByRole('button', { name: 'Filter and sort' }).click();
    await expect(page.getByLabel('Sort by')).toHaveValue('title_az');
  });

  test('a list that does not exist says so', async ({ browser }) => {
    const page = await openAsVisitor(browser, '/discover/all/secret');
    await expect(page.getByRole('heading', { name: 'There is no such list.' })).toBeVisible();
  });

  for (const view of everyView(['/discover', '/discover/c/fiction'])) {
    test(`${view.address} passes axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

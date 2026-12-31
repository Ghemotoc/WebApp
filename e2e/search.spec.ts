/**
 * Search stories, writers and Together in a real browser (story S1-E5-04; user stories 1.7 and
 * 1.8, boards A07-Search and A08-SearchResults).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - from Discover, a member searches without diacritics and finds the stories (criteria 1 and 2;
 *   the top bar's search is for members only since TRIAL-WALL);
 * - a 16+ story never appears for a visitor (criterion 3);
 * - more than 20 stories show 20 rows and "Show more results", sorted by best match, and a sort
 *   or filter applies at once and stays in the address (criterion 4; board A08);
 * - Rating and Length narrow the list in the database, and a visitor asking for Young Adult gets nothing
 *   (board A08; CLAUDE.md rule 18);
 * - Mood keeps only the stories with that mood, and with none left the page says so and Clear
 *   filters brings the stories back (S1-E5-16);
 * - the Spaces tab finds a seeded 16+ space by a word of its description, and never the seeded
 *   under-16 space for a visitor (board A08);
 * - the field shows one ×, ours, and never the browser's beside it (S1-E5-30);
 * - before a search, the Spaces chip under the field makes the search open on the Spaces tab
 *   (board A07);
 * - the Writers tab finds a writer by username and opens their profile;
 * - on a phone "Filter and sort" opens a sheet and counts the filters on, and writer rows have
 *   Follow (board A08);
 * - a search that finds nothing says so, with suggestions;
 * - before a search, Trending tags lists a tag read this week and opens its page (board A07);
 * - the stories are asked before the writers and the languages, and a search the database stopped
 *   is asked once more, not three times (S1-E5-41);
 * - the search pages pass axe at 390, 768 and 1440 px, light and night, ro and en.
 * Test data: 22 stories of the spec's own by teacher (one of them 16+), removed afterwards.
 */
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { signInPersona, useSessionInBrowser } from './support/personas';

// Fixed words, not a time stamp: Playwright builds the test titles in every worker, so a title
// that holds a changing word isn't found again ("Test not found in the worker process").
const word = 'Ciocârliasrche';
const foldedWord = 'ciocarliasrche';
const missingWord = 'zzqqsrche';
// A tag of the spec's own, read this week, for Trending tags (board A07).
const trendingTag = 'trendsrche';

/** Removes the spec's stories and their chapters. */
function cleanUp() {
  runSql(`delete from public.chapters where code like 'srche2%';
    delete from public.stories where slug like 'search-e2e-%';
    delete from public.tags where name = '${trendingTag}';`);
}

/** 21 readable stories for everyone and one 16+, all with the spec's word in the title. */
function seedStories() {
  cleanUp();
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id,
      completion_status, rating, first_published_at, last_chapter_published_at)
    select '00000000-0000-4000-8000-000000000007', 'search-e2e-' || number,
      case when number = 22 then '${word} de noapte' else '${word} ' || number end, 'x', 'ro',
      (select id from public.categories where slug = 'fiction'), 'ongoing',
      case when number = 22 then '16_plus' else 'all_ages' end::public.story_rating,
      now() - make_interval(hours => number), now()
    from generate_series(1, 22) as number;
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body,
      word_count, status, published_title, published_body, published_word_count, first_published_at)
    select id, user_id, 'srche2' || lpad(substr(slug, 12), 2, '0'), 1, 'Unu', 'x', 1, 'published',
      'Unu', 'Text.', 1, now()
    from public.stories where slug like 'search-e2e-%';
    update public.stories set mood_slugs = '{sad,hopeful}'
    where slug in ('search-e2e-1', 'search-e2e-2');`);
}

test.describe('search (S1-E5-04)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(seedStories);
  test.afterAll(cleanUp);

  test.beforeEach(async ({ page }) => {
    await page.addInitScript(([key]) => localStorage.setItem(key, 'en'), [
      LANGUAGE_STORAGE_KEY,
    ] as const);
  });

  test('a member searches from Discover without diacritics and finds the stories', async ({
    page,
  }) => {
    // The top bar's search shows only to a signed-in member (TRIAL-WALL, Robert, 23 Nov 2026).
    await useSessionInBrowser(page.context(), (await signInPersona('adult_writer')).session);
    await page.goto('/discover');
    // The top bar's round search button opens the Search page (user story 1.7, board A07). The
    // member's own account language takes over from the English set above once the profile loads,
    // which redraws the bar, so the field is typed into until the word stays put.
    await page
      .getByRole('banner')
      .getByRole('link', { name: /Search|Caută/ })
      .click();
    await expect(page).toHaveURL(/\/search$/);
    const searchField = page.getByRole('search').getByRole('searchbox');
    await expect(async () => {
      await searchField.fill(foldedWord);
      await expect(searchField).toHaveValue(foldedWord, { timeout: 1000 });
    }).toPass();
    await searchField.press('Enter');
    await expect(page).toHaveURL(new RegExp(`/search\\?q=${foldedWord}$`));
    // An adult member also sees the 16+ story, so all 22 are found (a visitor's 21 are below).
    // The member's account language may be Romanian, so the heading is matched by its number.
    await expect(page.getByRole('heading', { name: /^22 / })).toBeVisible();
    await expect(
      page.getByRole('link', { name: new RegExp(`${word} 1\\b`) }).first(),
    ).toBeVisible();
  });

  test('a 16+ story never shows for a visitor', async ({ page }) => {
    await page.goto(`/search?q=${foldedWord}`);
    await expect(
      page.getByRole('heading', { name: `21 stories for “${foldedWord}”` }),
    ).toBeVisible();
    await expect(page.getByText(`${word} de noapte`)).toHaveCount(0);
  });

  test('more than 20 stories show 20 rows and Show more results, and a sort applies at once', async ({
    page,
  }) => {
    await page.goto(`/search?q=${foldedWord}`);
    const stories = page.getByRole('list', { name: `21 stories for “${foldedWord}”` });
    // Only the rows themselves: each row's meta line is a list too.
    await expect(stories.locator(':scope > li')).toHaveCount(20);
    await expect(page.getByRole('radio', { name: 'Best match' })).toBeChecked();
    await page.getByRole('button', { name: 'Show more results' }).click();
    await expect(stories.locator(':scope > li')).toHaveCount(21);
    // Board A08: the filters apply at once, and the address keeps them.
    await page.getByRole('radio', { name: 'Most read' }).check();
    await expect(page).toHaveURL(/sort=popular/);
    // The drop-down at the right of the heading follows the radios (NEWLOOK-4c, board A08).
    await expect(page.getByRole('combobox', { name: 'Sort by' })).toHaveValue('popular');
  });

  test('Rating and Length narrow the list, and a visitor asking for Young Adult gets nothing', async ({
    page,
  }) => {
    // Board A08: Rating and Length apply at once, in the database, and stay in the address.
    await page.goto(`/search?q=${foldedWord}`);
    await page.getByRole('radio', { name: 'Young Adult' }).check();
    await expect(page).toHaveURL(/rating=16_plus/);
    // Rule 18: a rating above the reader's age never shows, whatever the filter asks for.
    await expect(
      page.getByRole('heading', { name: `No stories match “${foldedWord}”` }),
    ).toBeVisible();
    await page.getByRole('radio', { name: 'Everyone' }).check();
    await page.getByRole('radio', { name: 'Under 10 chapters' }).check();
    await expect(page).toHaveURL(/length=short/);
    await expect(
      page.getByRole('heading', { name: `21 stories for “${foldedWord}”` }),
    ).toBeVisible();
    // Every story here has one chapter, so none is 10 chapters or more.
    await page.getByRole('radio', { name: '10 chapters or more' }).check();
    await expect(
      page.getByRole('heading', { name: `No stories match “${foldedWord}”` }),
    ).toBeVisible();
    // The empty list has a Clear filters of its own; this is the one in the filter column.
    await page
      .getByRole('complementary', { name: 'Filter and sort' })
      .getByRole('button', { name: 'Clear filters' })
      .click();
    await expect(page).not.toHaveURL(/rating=|length=/);
    await expect(page.getByRole('radio', { name: 'Any rating' })).toBeChecked();
    await expect(
      page.getByRole('heading', { name: `21 stories for “${foldedWord}”` }),
    ).toBeVisible();
  });

  test('Mood keeps only the stories with that mood, and an empty list offers Clear filters', async ({
    page,
  }) => {
    await page.goto(`/search?q=${foldedWord}`);
    const mood = page.getByRole('combobox', { name: 'Mood' });
    await mood.selectOption({ label: 'Sad' });
    // Two of the spec's stories are marked sad, so only they stay, and the address says why.
    await expect(page).toHaveURL(/mood=sad/);
    await expect(
      page.getByRole('heading', { name: `2 stories for “${foldedWord}”` }),
    ).toBeVisible();
    // None is funny: the page says the filters leave nothing, and offers to clear them.
    await mood.selectOption({ label: 'Funny' });
    const emptyHeading = page.getByRole('heading', {
      name: `No stories match “${foldedWord}” with these filters`,
    });
    await expect(emptyHeading).toBeVisible();
    // The filter column has a Clear filters too; this is the one under the empty list.
    await page.getByRole('main').getByRole('button', { name: 'Clear filters' }).last().click();
    await expect(page).not.toHaveURL(/mood=/);
    await expect(mood).toHaveValue('');
    await expect(
      page.getByRole('heading', { name: `21 stories for “${foldedWord}”` }),
    ).toBeVisible();
  });

  test('on a phone the mood is in the Filter and sort sheet, in Romanian too', async ({ page }) => {
    await page.addInitScript(([key]) => localStorage.setItem(key, 'ro'), [
      LANGUAGE_STORAGE_KEY,
    ] as const);
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto(`/search?q=${foldedWord}`);
    await page.getByRole('button', { name: 'Filtrează și ordonează' }).click();
    const sheet = page.getByRole('dialog');
    await sheet.getByRole('combobox', { name: 'Stare' }).selectOption('sad');
    await expect(page).toHaveURL(/mood=sad/);
    await sheet.getByRole('button', { name: 'Gata' }).click();
    await expect(page.getByRole('button', { name: 'Filtrează și ordonează · 1' })).toBeVisible();
  });

  test('the Spaces tab finds a space by its description, never an under-16 space for a visitor', async ({
    page,
  }) => {
    // Board A08: the fourth tab. The seed's "Fantasy writers’ circle" mentions folklore.
    await page.goto('/search?q=folklore&in=spaces');
    await expect(page.getByRole('radio', { name: /^Spaces 1$/ })).toBeChecked();
    await page
      .getByRole('list', { name: 'Spaces' })
      .getByRole('link', { name: 'Fantasy writers’ circle' })
      .click();
    await expect(page).toHaveURL(/\/spaces\/fantasy-writers-circle$/);
    // The seed's "Young poets" is an under-16 space, so a visitor never finds it.
    await page.goto('/search?q=young%20poets&in=spaces');
    await expect(page.getByText('No spaces match “young poets”.')).toBeVisible();
  });

  test('the Language filter and the story page name a language the browser doesn’t know (S1-E5-29)', async ({
    page,
  }) => {
    // Beaver ("bea") is one of the languages the live filter showed as a code.
    runSql("update public.stories set language_code = 'bea' where slug = 'search-e2e-3'");
    try {
      await page.goto(`/search?q=${foldedWord}`);
      const filter = page.getByRole('group', { name: 'Language' });
      await expect(filter.getByRole('radio', { name: 'Beaver' })).toBeVisible();
      await expect(filter.getByRole('radio', { name: 'Bea', exact: true })).toHaveCount(0);
      await page.goto('/s/search-e2e-3');
      await expect(page.getByRole('main').getByText('Beaver').first()).toBeVisible();
    } finally {
      runSql("update public.stories set language_code = 'ro' where slug = 'search-e2e-3'");
    }
  });

  test('the search field shows one ×, ours, never the browser’s too (S1-E5-30)', async ({
    page,
  }) => {
    await page.goto('/search');
    const field = page.getByRole('main').getByRole('searchbox');
    await field.fill('drac');
    await expect(
      page.getByRole('main').getByRole('button', { name: 'Clear the search' }),
    ).toHaveCount(1);
    // The browser's own × would sit just left of ours: a press there must not empty the field.
    const box = await field.boundingBox();
    if (!box) throw new Error('The search field is not on the page.');
    await page.mouse.click(box.x + box.width - 64, box.y + box.height / 2);
    await expect(field).toHaveValue('drac');
  });

  test('typing shows nothing; Search does, on a phone too (S1-E5-28)', async ({ page }) => {
    // Robert, 25 Dec 2026: results wait until the person presses Search.
    await page.setViewportSize({ width: 390, height: 844 });
    const searched: string[] = [];
    page.on('request', (request) => {
      if (/browse_stories|search_writers|search_suggestion/.test(request.url()))
        searched.push(request.url());
    });
    await page.goto('/search');
    const form = page.getByRole('search');
    await form.getByRole('searchbox').pressSequentially(foldedWord, { delay: 60 });
    // The old search started 300 ms after the last key, so wait well past it.
    await page.waitForTimeout(1200);
    await expect(page).toHaveURL(/\/search$/);
    expect(searched).toEqual([]);
    await form.getByRole('button', { name: 'Search', exact: true }).click();
    await expect(page).toHaveURL(new RegExp(`/search\\?q=${foldedWord}$`));
    await expect(page.getByRole('heading', { name: /^21 / })).toBeVisible();
    // New words leave the last results in place until Search or Enter.
    await form.getByRole('searchbox').fill(missingWord);
    await page.waitForTimeout(1200);
    await expect(page.getByRole('heading', { name: /^21 / })).toBeVisible();
    await form.getByRole('searchbox').press('Enter');
    await expect(
      page.getByRole('heading', { name: `No stories match “${missingWord}”` }),
    ).toBeVisible();
    // One step Back is the search before, so typing left no steps of its own.
    await page.goBack();
    await expect(form.getByRole('searchbox')).toHaveValue(foldedWord);
  });

  test('the stories are asked first, the writers and the languages after them (S1-E5-41)', async ({
    page,
  }) => {
    // Both smaller lists are heavy questions for the database, so they must not compete with the
    // stories. The stories' answer is held back here, and nothing else may be asked meanwhile.
    const asked: string[] = [];
    page.on('request', (request) => {
      const question = /rpc\/(search_writers|story_languages_written_in)/.exec(request.url());
      if (question?.[1] !== undefined) asked.push(question[1]);
    });
    let answerStories = () => {};
    const storiesMayAnswer = new Promise<void>((resolve) => {
      answerStories = resolve;
    });
    await page.route('**/rpc/browse_stories', async (route) => {
      await storiesMayAnswer;
      await route.continue();
    });
    await page.goto(`/search?q=${foldedWord}`);
    await expect(page.getByRole('radio', { name: 'Best match' })).toBeVisible();
    // Long enough for the questions that used to leave together with the stories.
    await page.waitForTimeout(1500);
    expect(asked).toEqual([]);
    answerStories();
    await expect(page.getByRole('heading', { name: /^21 / })).toBeVisible();
    await expect
      .poll(() => [...new Set(asked)].sort())
      .toEqual(['search_writers', 'story_languages_written_in']);
  });

  test('a story search the database stopped is asked once more, not three times (S1-E5-41)', async ({
    page,
  }) => {
    let timesAsked = 0;
    await page.route('**/rpc/browse_stories', async (route) => {
      timesAsked += 1;
      await route.fulfill({
        status: 500,
        json: { code: '57014', message: 'canceling statement due to statement timeout' },
      });
    });
    await page.goto(`/search?q=${foldedWord}`);
    await expect(page.getByRole('main').getByRole('alert')).toBeVisible();
    expect(timesAsked).toBe(2);
  });

  test('before a search, the Spaces chip makes the search open on the Spaces tab', async ({
    page,
  }) => {
    // Board A07: the four chips sit under the field, none chosen until the member picks one.
    await page.goto('/search');
    const scope = page.getByRole('radiogroup', { name: 'Search in' });
    await expect(scope.getByRole('radio', { name: 'Stories' })).not.toBeChecked();
    await scope.getByRole('radio', { name: 'Spaces' }).click();
    await expect(page).toHaveURL(/\/search\?in=spaces$/);
    // The router writes the address before the page draws the new choice, so wait for the chip:
    // a search sent before then would still carry Stories.
    await expect(scope.getByRole('radio', { name: 'Spaces' })).toBeChecked();
    // The search then opens on the Spaces tab, and the chips give way to the results tabs.
    await page
      .getByRole('searchbox', { name: 'Search stories, writers and Together' })
      .fill('folklore');
    await page
      .getByRole('searchbox', { name: 'Search stories, writers and Together' })
      .press('Enter');
    await expect(page).toHaveURL(/q=folklore&in=spaces/);
    await expect(page.getByRole('radio', { name: /^Spaces 1$/ })).toBeChecked();
    await expect(
      page
        .getByRole('list', { name: 'Spaces' })
        .getByRole('link', { name: 'Fantasy writers’ circle' }),
    ).toBeVisible();
    await expect(page.getByRole('radiogroup', { name: 'Search in' })).toHaveCount(0);
  });

  test('the Writers tab finds a writer by username and opens their profile', async ({ page }) => {
    await page.goto('/search?q=teacher');
    // Board A08: the result tabs are chips, one radio each, with their counts.
    await page
      .getByRole('radiogroup', { name: 'Results' })
      .getByRole('radio', { name: /^Writers/ })
      .click();
    await expect(page).toHaveURL(/in=writers/);
    // The row's link carries the writer's name; the username sits in the meta line under it.
    await page
      .getByRole('list', { name: 'Writers' })
      .getByRole('listitem')
      .filter({ hasText: '@teacher' })
      .first()
      .getByRole('link')
      .first()
      .click();
    await expect(page).toHaveURL(/\/u\/teacher$/);
  });

  test('on a phone Filter and sort opens a sheet and counts the filters, and writers have Follow', async ({
    page,
  }) => {
    // Board A08: under 1024 px the filters sit in a sheet, with the number of filters on.
    await page.setViewportSize({ width: 390, height: 844 });
    await page.goto(`/search?q=${foldedWord}`);
    await page.getByRole('button', { name: 'Filter and sort' }).click();
    await page.getByRole('dialog').getByRole('radio', { name: 'Ongoing' }).check();
    await page.getByRole('dialog').getByRole('button', { name: 'Done' }).click();
    await expect(page).toHaveURL(/status=ongoing/);
    await expect(page.getByRole('button', { name: 'Filter and sort · 1' })).toBeVisible();
    await page.goto('/search?q=teacher&in=writers');
    const writers = page.getByRole('list', { name: 'Writers' });
    await expect(writers.getByText(/follow/i).first()).toBeVisible();
  });

  test('before a search, Trending tags lists a tag read this week and opens its page', async ({
    page,
  }) => {
    // One of the spec's stories gets an approved tag and 1,000 reads today, so it trends.
    runSql(`insert into public.tags (name, normalised_name, status)
        values ('${trendingTag}', '${trendingTag}', 'approved') on conflict do nothing;
      insert into public.story_tags (story_id, tag_id, user_id)
        select stories.id, tags.id, stories.user_id from public.stories, public.tags
        where stories.slug = 'search-e2e-1' and tags.name = '${trendingTag}'
        on conflict do nothing;
      insert into public.chapter_reads (chapter_id, read_on, total)
        select chapters.id, current_date, 1000 from public.chapters where chapters.code = 'srche201'
        on conflict do nothing;`);
    await page.goto('/search');
    const trending = page.getByRole('region', { name: 'Trending tags' });
    await trending.getByRole('link', { name: `#${trendingTag}` }).click();
    await expect(page).toHaveURL(new RegExp(`/discover/t/${trendingTag}$`));
  });

  test('a search that finds nothing says so, with suggestions', async ({ page }) => {
    await page.goto(`/search?q=${missingWord}`);
    await expect(
      page.getByRole('heading', { name: `No stories match “${missingWord}”` }),
    ).toBeVisible();
    await expect(page.getByText('Check the spelling.')).toBeVisible();
  });

  for (const view of everyView([
    '/search',
    `/search?q=${foldedWord}`,
    `/search?q=${foldedWord}&mood=funny`,
    '/search/writers?q=teacher',
  ])) {
    test(`axe: ${view.address} at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      page,
    }) => {
      await checkScreen(page, view);
    });
  }
});

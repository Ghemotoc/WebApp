/**
 * The storyline in Story Atlas in a real browser: the chapter board, the timeline and the
 * point-of-view lanes (stories S1-E17-19 to S1-E17-22; bundle ATLAS, part f).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - the board shows the chapters as cards in act columns with their label, title, point of view,
 *   status, words and "Published" or "Draft", and a card opens the writing view (S1-E17-19;
 *   story 6.9); on a phone the columns stay side by side and the board scrolls sideways inside
 *   its own box (story 6.9, board E28);
 * - a move shows on the board before it is saved and goes back, with a note, when the save fails
 *   (design books item 13);
 * - the move buttons move a card within and between acts, and a drag does the same; a move that
 *   renumbers published chapters asks first in a note over the board, and "Put it back" changes nothing;
 * - with a keyboard, Space on a card's grip picks it up, the arrow keys move it between acts with
 *   the focus kept on the grip, and Space puts it down (board E28, NEWLOOK-8b);
 * - "Add chapter" adds a draft at the end of its act;
 * - "Add act" adds a column, "Edit act" renames it, and deleting it asks first and moves its
 *   chapters to "No act" without deleting any (GAPS-2a); a double click adds one act and another
 *   act's name is refused in plain words;
 * - a chapter told by the Narrator says so on the board and has its own lane (G10c2);
 * - the timeline adds, sorts, changes and deletes events beside dated chapters, says beside a
 *   field what is missing, deletes with Undo and counts the undated chapters apart, with Show
 *   them (S1-E17-20; story 6.10, board E29);
 * - the lanes give each voice a lane across the chapters in book order, mark its chapters with
 *   "tells it", show each voice's share above and scroll sideways inside their box on a phone
 *   (S1-E17-21; story 6.11, board E30);
 * - the view toggle remembers the last choice (S1-E17-22);
 * - the page passes axe, doesn't scroll sideways and draws no doodle at 390, 768 and
 *   1440 px, light and night, Romanian and English, each view at every width.
 * Test data: adult_writer gets "atlas-storyline-seed01" with three chapters (two published) and
 * two characters; suspended_user (whose language no other spec changes) gets one small story for
 * the accessibility checks. Both go at the end.
 */
import { type Browser, type Locator, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { elementsPastTheEdge } from './support/pastTheEdge';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';
import { openChapterPlan } from './support/chapterEditor';

const writerId = '00000000-0000-4000-8000-000000000001';
const suspendedUserId = '00000000-0000-4000-8000-000000000013';
const slug = 'atlas-storyline-seed01';
const storylineAddress = `/plan/s/${slug}/storyline`;
const axeAddress = '/plan/s/atlas-storyline-seed02/storyline';
const viewKey = 'atlas-storyline-view';

/** Removes this spec's stories (their chapters, plans, characters and events go with them). */
function cleanUp() {
  runSql(`
    delete from public.chapters where story_id in (select id from public.stories where slug like 'atlas-storyline-seed0%');
    delete from public.stories where slug like 'atlas-storyline-seed0%';
    update public.profiles set locale = 'ro' where id in ('${writerId}', '${suspendedUserId}');`);
}

/** A story with chapters (code, position, title, status, words) and characters for a persona. */
function seedStory(userId: string, storySlug: string, chapters: string, names: string) {
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating)
    values ('${userId}', '${storySlug}', 'Farul de pe stâncă', 'Un far stins.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages');
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, word_count, status,
                                 published_title, published_body, first_published_at, last_published_at)
    select stories.id, stories.user_id, chapters.code, chapters.position, chapters.title, 'Text.', chapters.words,
      chapters.status::public.chapter_status,
      case when chapters.status = 'published' then chapters.title end,
      case when chapters.status = 'published' then 'Text.' end,
      case when chapters.status = 'published' then now() end,
      case when chapters.status = 'published' then now() end
    from public.stories, (values ${chapters}) as chapters (code, position, title, status, words)
    where stories.slug = '${storySlug}';
    insert into public.story_characters (story_id, user_id, name)
    select id, user_id, names.name from public.stories, (values ${names}) as names (name)
    where slug = '${storySlug}';`);
}

/** Sets one chapter's plan: its act (by place, or null), point of view, status and date. */
function planChapter(code: string, fields: string) {
  runSql(`update public.chapter_plans set ${fields}
    where chapter_id = (select id from public.chapters where code = '${code}');`);
}

/** The act at a place in a story, for planChapter. */
const actAt = (storySlug: string, place: number) =>
  `(select acts.id from public.story_plan_acts as acts join public.stories on stories.id = acts.story_id
    where stories.slug = '${storySlug}' and acts.position = ${place})`;

/** The character with a name in a story, for planChapter. */
const characterNamed = (storySlug: string, name: string) =>
  `(select cast_member.id from public.story_characters as cast_member join public.stories on stories.id = cast_member.story_id
    where stories.slug = '${storySlug}' and cast_member.name = '${name}')`;

/** The writer's story and suspended_user's for axe. */
function seedAll() {
  seedStory(
    writerId,
    slug,
    `('e2estor1', 1, 'Furtuna', 'published', 4), ('e2estor2', 2, 'Calmul', 'draft', 1),
     ('e2estor3', 3, 'Zorii', 'published', 2)`,
    `('Ana'), ('Bogdan')`,
  );
  planChapter(
    'e2estor1',
    `act_id = ${actAt(slug, 1)}, pov_character_id = ${characterNamed(slug, 'Ana')},
    planning_status = 'drafting', world_date = 'Spring 2055', world_sort = 2055`,
  );
  planChapter(
    'e2estor2',
    `act_id = ${actAt(slug, 1)}, pov_character_id = ${characterNamed(slug, 'Bogdan')}`,
  );
  planChapter('e2estor3', `kind = 'epilogue'`);
  seedStory(
    suspendedUserId,
    'atlas-storyline-seed02',
    `('e2estorx', 1, 'Farul', 'draft', 4)`,
    `('Ana')`,
  );
  planChapter(
    'e2estorx',
    `act_id = ${actAt('atlas-storyline-seed02', 1)},
    pov_character_id = ${characterNamed('atlas-storyline-seed02', 'Ana')}, world_sort = 1, world_date = 'Year 1'`,
  );
  runSql(`insert into public.story_events (story_id, user_id, title, display_date, sort_value)
    select id, user_id, 'The storm', 'Year 0', 0 from public.stories where slug = 'atlas-storyline-seed02';`);
}

/** Opens an address in English as a persona, in a fresh browser context. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  path: string,
  viewport = { width: 1440, height: 1000 },
): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const context = await browser.newContext({ viewport });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/**
 * Picks Board, Timeline or Point of view. The switch's radios are visually hidden, so the click goes
 * to the segment's words, as a person's would.
 */
async function showView(page: Page, name: string) {
  await page.getByRole('group', { name: 'View' }).getByText(name, { exact: true }).click();
}

/**
 * One column of the board by its act's name: "Act 2 · Act II" on the board (board E28,
 * NEWLOOK-8b), or "No act".
 */
function actColumn(page: Page, name: string) {
  const escaped = name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  return page.getByRole('region', { name: new RegExp(`^(Act \\d+ · )?${escaped}$`) });
}

/** The titles of the cards in one column, in order. */
async function columnTitles(page: Page, name: string): Promise<string[]> {
  const column = actColumn(page, name);
  return column.getByTestId('atlas-board-card').getByRole('link').allTextContents();
}

/**
 * The writer's chapters in book order, from the database. Read it with expect.poll: the board
 * redraws a moved card as soon as it is pressed, before the save has reached the database, so a
 * single read can still see the order from before the move (PR #641's CI, 26 Nov 2026).
 */
function bookOrder(): string {
  return runSql(`select string_agg(draft_title, ',' order by position) from public.chapters
    where story_id = (select id from public.stories where slug = '${slug}') and deleted_at is null`);
}

/** Opens a card's "…" menu and picks one of its moves (CALM-9, board E28). */
async function moveByMenu(page: Page, title: string, move: string) {
  await page.getByRole('button', { name: `Move ${title}`, exact: true }).click();
  await page.getByRole('menuitem', { name: move, exact: true }).click();
}

/** Opens a card's menu and says whether one of its moves is unavailable, then closes it. */
async function expectMoveUnavailable(page: Page, title: string, move: string) {
  await page.getByRole('button', { name: `Move ${title}`, exact: true }).click();
  await expect(page.getByRole('menuitem', { name: move, exact: true })).toBeDisabled();
  await page.keyboard.press('Escape');
  await expect(page.getByRole('menu')).toHaveCount(0);
}

/**
 * Drags one card onto the top of another with the mouse, as a person would: press near the grip,
 * move a few steps, hold over the other card, then let go. `whileHeld` runs before the drop, so
 * a test can look at the landing gap.
 */
/** The cards drawn as the faint outline a picked-up card leaves in its old place (board E28). */
function liftedCards(page: Page): Locator {
  return page.locator('[data-testid="atlas-board-card"][class*="opacity-45"]');
}

/**
 * Drags a published chapter and waits for the note that asks first (board E28). A release that
 * lands nowhere changes nothing and asks nothing, so when no note comes the card is dragged again,
 * as a person would; the note itself must then show.
 */
async function dragUntilAsked(page: Page, fromTitle: string, ontoTitle: string, question: Locator) {
  await expect(async () => {
    await dragCard(page, fromTitle, ontoTitle);
    await expect(question).toBeVisible({ timeout: 3000 });
  }).toPass({ timeout: 30_000 });
}

async function dragCard(
  page: Page,
  fromTitle: string,
  ontoTitle: string,
  whileHeld?: () => Promise<void>,
) {
  const cardOf = (title: string) => page.getByTestId('atlas-board-card').filter({ hasText: title });
  const gap = page.getByTestId('atlas-board-gap');
  // dnd-kit works out what the pointer is over on its own frame, after the move, and a drag
  // started while the last drop is still settling does not pick the card up. So the test lets
  // go only once the landing gap shows, as a person would, and picks the card up again when no
  // gap came: a release with no gap lands nowhere and changes nothing. Each try measures the two
  // cards again, because a note opening or closing over the board moves them.
  await expect(async () => {
    const from = await cardOf(fromTitle).boundingBox();
    const onto = await cardOf(ontoTitle).boundingBox();
    if (from === null || onto === null) throw new Error('a card is not on screen');
    await page.mouse.move(from.x + 16, from.y + 20);
    await page.mouse.down();
    await page.mouse.move(from.x + 30, from.y + 30, { steps: 4 });
    // Held over the upper part of the other card, so the dragged card lands in front of it.
    await page.mouse.move(onto.x + onto.width / 2, onto.y + 5, { steps: 12 });
    try {
      // Both signs of a live drag: the landing gap, and the picked-up card's faint outline in its
      // old place (BoardCard, opacity-45), so a gap left from the last drop is never taken for one.
      await expect(gap).toBeVisible({ timeout: 1500 });
      await expect(liftedCards(page)).toHaveCount(1, { timeout: 1500 });
    } catch (noGap) {
      // Says what the page looked like, so a failure can be traced without a trace file.
      const state = await page.evaluate(() => ({
        focused: document.activeElement?.id ?? document.activeElement?.tagName,
        scrollY: window.scrollY,
        lifted: document.querySelectorAll('[data-testid="atlas-board-card"][class*="opacity"]')
          .length,
      }));
      await page.mouse.up();
      throw new Error(
        `no landing gap: from ${JSON.stringify(from)}, onto ${JSON.stringify(onto)}, ` +
          `page ${JSON.stringify(state)}`,
        { cause: noGap },
      );
    }
  }).toPass({ timeout: 15_000 });
  if (whileHeld !== undefined) await whileHeld();
  await page.mouse.up();
}

/** Opens the chapter plan's "More details" fold, where the point of view sits (CALM-9, D05). */
/**
 * Finds a chapter's column in the point-of-view lanes (board E30): the place of its number among
 * the chapter headings, each of which names the chapter in its title.
 */
async function columnOf(table: Locator, title: string): Promise<number> {
  const titles = await table
    .locator('thead th[scope="col"]')
    .evaluateAll((headings) => headings.map((heading) => heading.getAttribute('title') ?? ''));
  const index = titles.findIndex((heading) => heading.includes(title));
  expect(index).toBeGreaterThanOrEqual(0);
  return index;
}

async function openMoreDetails(page: Page) {
  // Board D05 (NEWLOOK-7b): the plan starts folded to its button.
  const plan = await openChapterPlan(page);
  await plan.getByText('More details', { exact: true }).click();
}

test.describe('Story Atlas storyline (S1-E17-19 to S1-E17-22)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedAll();
  });
  test.afterAll(cleanUp);

  test('the board shows each chapter as a card in its act, and a card opens the writing view', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    await showView(page, 'Board');
    for (const name of ['Act I', 'Act II', 'Act III', 'No act']) {
      await expect(actColumn(page, name)).toBeVisible();
    }
    expect(await columnTitles(page, 'Act I')).toEqual(['Furtuna', 'Calmul']);
    const storm = page.getByTestId('atlas-board-card').filter({ hasText: 'Furtuna' });
    await expect(storm).toContainText('Chapter 1');
    // The new look's card (board E28, NEWLOOK-8b): what readers see first, then who tells it.
    // MetaLine draws the middot with CSS, so the two facts are read as list items.
    await expect(storm.getByRole('list').first().getByRole('listitem')).toHaveText([
      'Published',
      'Chapter 1',
    ]);
    await expect(storm).toContainText('Told by Ana');
    await expect(storm).toContainText('4 words');
    // Story 6.9: the in-world date shows on the Timeline, not on the card.
    await expect(storm).not.toContainText('In-world date');
    const calm = page.getByTestId('atlas-board-card').filter({ hasText: 'Calmul' });
    await expect(calm).toContainText('Chapter 2');
    await expect(calm).not.toContainText('Published');
    await expect(calm.getByRole('list').first().getByRole('listitem')).toHaveText([
      'Draft',
      'Chapter 2',
    ]);
    await expect(page.getByTestId('atlas-board-card').filter({ hasText: 'Zorii' })).toContainText(
      'Epilogue',
    );
    await storm.getByRole('link', { name: 'Furtuna' }).click();
    await expect(page).toHaveURL(new RegExp(`/write/s/${slug}/c/e2estor1$`));
    await page.context().close();
  });

  test('on a phone the board scrolls sideways inside its box, not the page', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    await page.setViewportSize({ width: 390, height: 844 });
    await showView(page, 'Board');
    const board = page.getByRole('region', {
      name: 'Chapter board; scrolls sideways on small screens',
    });
    await expect(board).toBeVisible();
    // The four columns sit side by side, wider than the box, so the box scrolls.
    const widths = await board.evaluate((node) => [node.scrollWidth, node.clientWidth]);
    expect(widths[0]).toBeGreaterThan(widths[1] ?? 0);
    const pageWidths = await page.evaluate(() => [
      document.documentElement.scrollWidth,
      document.documentElement.clientWidth,
    ]);
    expect(pageWidths[0]).toBeLessThanOrEqual(pageWidths[1] ?? 0);
    await page.context().close();
  });

  test('the move buttons move a card within and between acts; a draft moves without asking', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    await moveByMenu(page, 'Calmul', 'Earlier');
    await expect.poll(() => columnTitles(page, 'Act I')).toEqual(['Calmul', 'Furtuna']);
    await expect(page.getByTestId('atlas-board-move-notice')).toHaveCount(0);
    await expect.poll(bookOrder).toBe('Calmul,Furtuna,Zorii');
    // The chapter numbers follow by themselves.
    await expect(page.getByTestId('atlas-board-card').filter({ hasText: 'Calmul' })).toContainText(
      'Chapter 1',
    );
    await expectMoveUnavailable(page, 'Calmul', 'Earlier');
    await moveByMenu(page, 'Calmul', 'Next act');
    await expect.poll(() => columnTitles(page, 'Act II')).toEqual(['Calmul']);
    await expect.poll(bookOrder).toBe('Furtuna,Calmul,Zorii');
    await expectMoveUnavailable(page, 'Zorii', 'Next act');
    await page.context().close();
  });

  test('with a keyboard, Space picks a card up by its grip, the arrow keys move it and Space puts it down', async ({
    browser,
  }) => {
    // Board E28 (NEWLOOK-8b). The test before leaves Calmul alone in Act II; this one takes it to
    // Act I and back, so the order the next tests start from stays the same.
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    const grip = page.getByRole('button', { name: 'Pick up Chapter 2: Calmul', exact: true });
    await grip.focus();
    await page.keyboard.press('Space');
    await expect(grip).toHaveAttribute('aria-pressed', 'true');
    await page.keyboard.press('ArrowLeft');
    await expect.poll(() => columnTitles(page, 'Act I')).toEqual(['Furtuna', 'Calmul']);
    // Focus stays on the grip, so the next arrow key moves the same card again.
    await expect(grip).toBeFocused();
    await page.keyboard.press('ArrowRight');
    await expect.poll(() => columnTitles(page, 'Act II')).toEqual(['Calmul']);
    await expect(grip).toBeFocused();
    await page.keyboard.press('Space');
    await expect(grip).toHaveAttribute('aria-pressed', 'false');
    await expect.poll(bookOrder).toBe('Furtuna,Calmul,Zorii');
    await page.context().close();
  });

  test('a move shows at once and goes back with a note when the save fails', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    // Hold the save for a second, then fail it, as a dropped connection would.
    await page.route('**/rest/v1/rpc/place_chapter_on_board', async (route) => {
      await new Promise((resolve) => setTimeout(resolve, 1000));
      await route.fulfill({ status: 500, body: '{"message":"broken on purpose"}' });
    });
    await moveByMenu(page, 'Calmul', 'Previous act');
    // Within the held second the card already sits in Act I (design books 13).
    await expect
      .poll(() => columnTitles(page, 'Act I'), { timeout: 500 })
      .toEqual(['Furtuna', 'Calmul']);
    await expect(page.getByText('We couldn’t move the chapter, so the board shows')).toBeVisible();
    await expect.poll(() => columnTitles(page, 'Act II')).toContain('Calmul');
    await expect.poll(bookOrder).toBe('Furtuna,Calmul,Zorii');
    await page.context().close();
  });

  test('a move that renumbers published chapters asks first, by drag or by button', async ({
    browser,
  }) => {
    // Two drags, two notes and three saves: on a busy CI runner a drag that starts while the last
    // drop settles is picked up again (dragCard), and the whole test ran past 30 s twice (#823,
    // shard 4), though it passes on a quieter machine. It gets three times the time, not fewer steps.
    test.slow();
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    await expect.poll(() => columnTitles(page, 'Act I')).toEqual(['Furtuna']);
    // While held, a dashed gap opens where the card will land; Zorii is the epilogue, so it has
    // no number to become.
    await dragCard(page, 'Zorii', 'Furtuna', async () => {
      await expect(page.getByTestId('atlas-board-gap')).toHaveText('Lands here');
    });
    // The yellow note over the board asks (board E28, NEWLOOK-8b); "Put it back" is the safe choice.
    const question = page.getByRole('group', { name: 'Move a published chapter?' });
    await expect(question).toBeVisible();
    await expect(question.getByRole('button', { name: 'Put it back' })).toBeFocused();
    await question.getByRole('button', { name: 'Put it back' }).click();
    await expect(question).toBeHidden();
    await expect.poll(bookOrder).toBe('Furtuna,Calmul,Zorii');
    // The second drag starts right after the note closes; on a busy runner it can be released
    // before the board takes it up (#823 shard 1 hung here once, then passed in 7 s on retry).
    await dragUntilAsked(page, 'Zorii', 'Furtuna', question);
    await question.getByRole('button', { name: 'Move it' }).click();
    await expect.poll(() => columnTitles(page, 'Act I')).toEqual(['Zorii', 'Furtuna']);
    await expect.poll(bookOrder).toBe('Zorii,Furtuna,Calmul');
    // Back again with a button: Furtuna earlier also changes what readers see.
    await moveByMenu(page, 'Furtuna', 'Earlier');
    await question.getByRole('button', { name: 'Move it' }).click();
    await expect.poll(() => columnTitles(page, 'Act I')).toEqual(['Furtuna', 'Zorii']);
    await expect.poll(bookOrder).toBe('Furtuna,Zorii,Calmul');
    await page.context().close();
  });

  test('"Add chapter" adds a draft at the end of its act', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    await page.getByRole('button', { name: 'Add chapter to Act I', exact: true }).click();
    await expect(actColumn(page, 'Act I').getByTestId('atlas-board-card')).toHaveCount(3);
    await expect.poll(bookOrder).toBe('Furtuna,Zorii,,Calmul');
    await expect(actColumn(page, 'Act I').getByTestId('atlas-board-card').last()).toContainText(
      'Untitled chapter',
    );
    await page.context().close();
  });

  test('the timeline sorts events with dated chapters, changes them in place, deletes with Undo, and remembers the view', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    await showView(page, 'Timeline');
    // Add event stays pressable and says what is missing beside each field (story 6.10).
    await page.getByRole('button', { name: 'Add event' }).click();
    const titleBox = page.getByRole('textbox', { name: 'Title' });
    await expect(titleBox).toBeFocused();
    await expect(titleBox).toHaveAccessibleDescription(/Give the event a title\./);
    await titleBox.fill('The war');
    await page.getByRole('button', { name: 'Add event' }).click();
    const sortBox = page.getByRole('textbox', { name: 'Sort value' });
    await expect(sortBox).toBeFocused();
    await expect(sortBox).toHaveAccessibleDescription(
      /Give the event a number to sort by, such as 2055\.3\./,
    );
    await sortBox.fill('2054');
    await page.getByRole('textbox', { name: 'Date as it shows' }).fill('2054');
    await page.getByRole('button', { name: 'Add event' }).click();
    await expect(titleBox).toHaveValue('');
    await titleBox.fill('Peace');
    await sortBox.fill('2056,5');
    await page.getByRole('button', { name: 'Add event' }).click();
    // One list, earliest first; the kind is a word on each row.
    const timeline = page.getByRole('list', { name: 'Events and chapters in story order' });
    const lines = timeline.getByTestId('atlas-timeline-item');
    await expect(lines).toHaveCount(3);
    await expect(lines.nth(0)).toContainText('Event');
    await expect(lines.nth(0)).toContainText('The war');
    await expect(lines.nth(0)).toContainText('sort 2054');
    await expect(lines.nth(1)).toContainText('Chapter');
    await expect(lines.nth(1)).toContainText('Spring 2055');
    await expect(lines.nth(1)).toContainText('Furtuna');
    await expect(lines.nth(1)).toContainText('Told by Ana');
    await expect(lines.nth(2)).toContainText('Peace');
    // Every row has More (board E29); a chapter's holds Open in the editor, where its plan lives.
    await page.getByRole('button', { name: /^More for Chapter \d+: Furtuna$/ }).click();
    await expect(page.getByRole('menuitem', { name: 'Open in the editor' })).toBeVisible();
    await page.keyboard.press('Escape');
    // The undated chapters are counted under the list, and Show them lists them.
    const undated = page.getByRole('region', { name: 'Chapters without a date' });
    await expect(undated).toContainText(/Chapters \d+ and \d+/);
    await undated.getByRole('button', { name: 'Show them' }).click();
    await expect(
      undated.getByRole('list', { name: 'Chapters without a date' }).getByRole('link', {
        name: /Calmul/,
      }),
    ).toBeVisible();
    // More, then Edit, opens the fields in place; a new sort value moves the event.
    await page.getByRole('button', { name: 'More for Peace' }).click();
    await page.getByRole('menuitem', { name: 'Edit' }).click();
    const editSort = timeline.getByRole('textbox', { name: 'Sort value' });
    await editSort.fill('2050');
    await editSort.blur();
    await expect(lines.nth(0)).toContainText('Peace');
    await timeline.getByRole('button', { name: 'Done' }).click();
    await expect(timeline.getByRole('textbox')).toHaveCount(0);
    // Delete deletes at once and offers Undo, which puts the event back.
    await page.getByRole('button', { name: 'More for Peace' }).click();
    await page.getByRole('menuitem', { name: 'Delete' }).click();
    await expect(lines).toHaveCount(2);
    await expect(page.getByText('Removed.')).toBeVisible();
    await page.getByRole('button', { name: 'Undo' }).click();
    await expect(lines).toHaveCount(3);
    await expect(lines.nth(0)).toContainText('Peace');
    // Deleted again, it stays gone.
    await page.getByRole('button', { name: 'More for Peace' }).click();
    await page.getByRole('menuitem', { name: 'Delete' }).click();
    await expect(lines).toHaveCount(2);
    // The view is remembered.
    await page.reload();
    await expect(page.getByRole('radio', { name: 'Timeline' })).toBeChecked();
    await expect(lines).toHaveCount(2);
    await page.context().close();
  });

  test('the lanes mark each chapter’s teller with “tells it”, with the shares above', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    await showView(page, 'Point of view');
    // Board E30: each voice's share, the numbers written beside the bar.
    const shares = page
      .getByRole('list', { name: 'Chapters told by each character' })
      .getByRole('listitem');
    await expect(shares).toHaveCount(2);
    await expect(shares.nth(0)).toContainText('Ana');
    await expect(shares.nth(0)).toContainText(/\d+ chapters? · [\d,]+ words?/);
    await expect(shares.nth(1)).toContainText('Bogdan');
    // One lane per voice, in a real table; the chapters are its columns in book order.
    const table = page.getByRole('table', { name: 'Chapters by point-of-view character' });
    await expect(table.getByTestId('atlas-lane-row')).toHaveCount(2);
    await expect(table.getByRole('rowheader')).toHaveText([/Ana$/, /Bogdan$/]);
    const storm = await columnOf(table, 'Furtuna');
    // The mark is the words "tells it" for a screen reader, never a colour alone.
    const anaLane = table.getByRole('row', { name: /Ana/ });
    const bogdanLane = table.getByRole('row', { name: /Bogdan/ });
    await expect(anaLane.getByRole('cell').nth(storm)).toContainText('tells it');
    await expect(bogdanLane.getByRole('cell').nth(storm)).toHaveText('');
    const calm = await columnOf(table, 'Calmul');
    await expect(bogdanLane.getByRole('cell').nth(calm)).toContainText('tells it');
    await page.context().close();
  });

  test('on a phone the lanes table scrolls sideways inside its box, not the page', async ({
    browser,
  }) => {
    // Opened at phone width from the start, as a person on a phone would: a page opened wide and
    // then narrowed can still hold the wide layout for a moment while it measures again.
    const page = await openAs(browser, 'adult_writer', storylineAddress, {
      width: 390,
      height: 844,
    });
    await showView(page, 'Point of view');
    const box = page.getByRole('region', { name: 'Chapters by point-of-view character' });
    await expect(box).toBeVisible();
    const widths = await box.evaluate((element) => ({
      scroll: element.scrollWidth,
      client: element.clientWidth,
      page: document.documentElement.scrollWidth,
      view: window.innerWidth,
    }));
    expect(widths.scroll).toBeGreaterThan(widths.client);
    // On a failure, name the innermost elements that reach past the screen's right edge.
    const widest = widths.page > widths.view ? await elementsPastTheEdge(page) : '';
    expect(widths.page, `the page scrolls sideways: ${widest}`).toBeLessThanOrEqual(widths.view);
    await page.context().close();
  });

  test('a chapter told by the Narrator shows so on the board and gets its own lane', async ({
    browser,
  }) => {
    // Pick the Narrator in the chapter's plan, in the writing view.
    const page = await openAs(browser, 'adult_writer', `/write/s/${slug}/c/e2estor3`);
    // The point of view folds under "More details" in the plan (CALM-9, board D05).
    await openMoreDetails(page);
    await page
      .locator('#atlas-chapter-pov')
      .selectOption({ label: 'Narrator (outside the story)' });
    await expect(page.locator('#atlas-chapter-pov-save')).toHaveText('Saved');
    // The board names the Narrator on the card.
    await page.goto(storylineAddress);
    await showView(page, 'Board');
    await expect(page.getByTestId('atlas-board-card').filter({ hasText: 'Zorii' })).toContainText(
      'Told by Narrator',
    );
    // The lanes give the Narrator the last lane and a share of their own.
    await showView(page, 'Point of view');
    const table = page.getByRole('table', { name: 'Chapters by point-of-view character' });
    await expect(table.getByRole('rowheader')).toHaveText([/Ana$/, /Bogdan$/, /Narrator$/]);
    const dawn = await columnOf(table, 'Zorii');
    await expect(
      table
        .getByRole('row', { name: /Narrator/ })
        .getByRole('cell')
        .nth(dawn),
    ).toContainText('tells it');
    const shares = page
      .getByRole('list', { name: 'Chapters told by each character' })
      .getByRole('listitem');
    await expect(shares).toHaveCount(3);
    await expect(shares.nth(2)).toContainText('Narrator');
    await expect(shares.nth(2)).toContainText('1 chapter');
    // A character takes the Narrator off again (one teller at a time).
    await page.goto(`/write/s/${slug}/c/e2estor3`);
    await openMoreDetails(page);
    await page.locator('#atlas-chapter-pov').selectOption({ label: 'Ana' });
    await expect(page.locator('#atlas-chapter-pov-save')).toHaveText('Saved');
    expect(
      runSql(`select pov_is_narrator from public.chapter_plans
        where chapter_id = (select id from public.chapters where code = 'e2estor3')`),
    ).toBe('f');
    await page.context().close();
  });

  test('a writer adds an act, renames it and deletes it; its chapter stays in the book (GAPS-2a)', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', storylineAddress);
    await showView(page, 'Board');
    const chapterCount = () =>
      runSql(`select count(*) from public.chapters where deleted_at is null
        and story_id = (select id from public.stories where slug = '${slug}')`);
    // "Add act" opens a small form; an empty name waits with a plain message.
    await page.getByRole('button', { name: 'Add act', exact: true }).click();
    await expect(page.getByRole('textbox', { name: 'Act name' })).toBeFocused();
    await page.getByRole('button', { name: 'Add', exact: true }).click();
    await expect(page.getByText('Give the act a name.')).toBeVisible();
    // Break test (10 Nov 2026): another act's name is refused in plain words, capitals aside,
    // and a double click on "Add" adds one act.
    await page.getByRole('textbox', { name: 'Act name' }).fill('act ii');
    await page.getByRole('button', { name: 'Add', exact: true }).click();
    await expect(page.getByText('Another act has that name. Try a different one.')).toBeVisible();
    await page.getByRole('textbox', { name: 'Act name' }).fill('Epilogue');
    await page.getByRole('button', { name: 'Add', exact: true }).dblclick();
    // The new act is a column after the others, before "No act".
    await expect(page.getByTestId('atlas-board-column').getByRole('heading')).toHaveText([
      'Act 1 · Act I',
      'Act 2 · Act II',
      'Act 3 · Act III',
      'Act 4 · Epilogue',
      'No act',
    ]);
    await page.getByRole('button', { name: 'Add chapter to Epilogue', exact: true }).click();
    const epilogue = actColumn(page, 'Epilogue');
    await expect(epilogue.getByTestId('atlas-board-card')).toHaveCount(1);
    const chaptersBefore = chapterCount();
    // "Edit act" renames it.
    await page.getByRole('button', { name: 'Edit act: Epilogue', exact: true }).click();
    await page.getByRole('textbox', { name: 'Act name' }).fill('Act I');
    await page.getByRole('button', { name: 'Save', exact: true }).click();
    await expect(page.getByText('Another act has that name. Try a different one.')).toBeVisible();
    await page.getByRole('textbox', { name: 'Act name' }).fill('Aftermath');
    await page.getByRole('button', { name: 'Save', exact: true }).click();
    const aftermath = actColumn(page, 'Aftermath');
    await expect(aftermath.getByTestId('atlas-board-card')).toHaveCount(1);
    // Deleting asks first; "Keep act" changes nothing.
    await page.getByRole('button', { name: 'Edit act: Aftermath', exact: true }).click();
    await aftermath.getByRole('button', { name: 'Delete act', exact: true }).click();
    const question = aftermath.getByRole('group', { name: 'Delete act' });
    await expect(question).toContainText(
      'Delete Aftermath? 1 chapter stays in the book, under No act.',
    );
    await question.getByRole('button', { name: 'Keep act' }).click();
    await expect(aftermath).toBeVisible();
    // Deleting it moves its chapter to "No act"; no chapter is deleted.
    const noActBefore = (await columnTitles(page, 'No act')).length;
    await aftermath.getByRole('button', { name: 'Delete act', exact: true }).click();
    await question.getByRole('button', { name: 'Delete act', exact: true }).click();
    await expect(aftermath).toHaveCount(0);
    await expect
      .poll(async () => (await columnTitles(page, 'No act')).length)
      .toBe(noActBefore + 1);
    expect(chapterCount()).toBe(chaptersBefore);
    await page.context().close();
  });

  everyView([axeAddress]).forEach((view, index) => {
    // Each view of the page gets its turn at every width: board, timeline, lanes, board …
    const storylineView = (['board', 'timeline', 'lanes'] as const)[index % 3] ?? 'board';
    test(`the ${storylineView} passes axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      runSql(
        `update public.profiles set locale = '${view.language}' where id = '${suspendedUserId}';`,
      );
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('suspended_user')).session);
      await context.addInitScript(([key, value]) => localStorage.setItem(key, value), [
        viewKey,
        storylineView,
      ] as const);
      const page = await context.newPage();
      await checkScreen(page, view);
      await expect(page.getByRole('group', { name: /^(View|Vizualizare)$/ })).toBeVisible();
      await expectNoDoodles(page);
      await context.close();
    });
  });
});

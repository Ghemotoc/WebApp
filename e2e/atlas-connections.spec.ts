/**
 * Story Atlas connections in a real browser (stories S1-E17-14 to S1-E17-16; bundle ATLAS,
 * part c).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a relationship added on a sheet, with a type and a note, is listed on both characters'
 *   sheets; the type list offers every type; a custom one needs its label; Delete asks twice
 *   (S1-E17-14);
 * - Change opens the relationship filled in; its type, direction and note change in the list, Undo
 *   puts the old one back, "Keep private" stays, a double is refused and a clash gets the same advice
 *   (S1-E17-41);
 * - the Connections page switches between the map, with the list under it, and the family tree; the
 *   map draws one line for each two people and names the characters not on it; a kind brings out
 *   its lines; a name opens the person's card, which leads to the sheet (S1-E17-15, S1-E17-39; the
 *   rest of the map is in relationship-map.spec.ts);
 * - "Add a relationship" at the head of this page is its one main button and opens the dialog of
 *   board E24 over the map and the tree alike, and ?add=1 opens it at once (NEWLOOK-8b, boards
 *   E25 and E26); the page is called Relationships (CALM-9a);
 * - the family tree opens on a character with a family and puts generations top to bottom with
 *   partners side by side, "Include turned or made" counts makers, "Whose tree" picks any
 *   character, the characters with no family links are named, and Generations says it in words
 *   (S1-E17-16; story 6.7, board E26); on a phone the tree scrolls sideways inside its box,
 *   opened on the chosen character, with the swipe line once;
 * - a family tree wider than its box can be reached to the last person with Previous and Next, with
 *   a mouse alone, on a computer and a phone (S1-E17-38);
 * - a character's gender picks the family word (mother, son), told from the child on the child's
 *   own sheet, and "Add a relationship" over the tree opens the same dialog as a sheet: a double
 *   click saves once, the same relationship again is refused, and a long name stays in its box
 *   (GAPS-3 and its break test, 10 Nov 2026; story 6.7);
 * - the page passes axe, doesn't scroll sideways and draws no doodle at 390, 768 and
 *   1440 px, light and night, Romanian and English.
 * Test data: adult_writer's seed story "Stația meteo" gets five characters (deleted at the end);
 * suspended_user (whose language no other spec changes) gets one seeded story with three
 * connected characters for the accessibility checks. A story of a parent with eight children, for
 * the wide drawings, is adult_writer's too and is deleted at the end.
 */
import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Page } from '@playwright/test';
import { expect, test } from './support/test';

import { checkScreen, everyView, LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expectNoDoodles } from './support/noDoodles';
import { signInPersona, useSessionInBrowser, type SignInPersonaName } from './support/personas';

const writerId = '00000000-0000-4000-8000-000000000001';
const writerStoryId = '00000000-0000-4000-9000-000000000001';
const planAddress = '/plan/s/statia-meteo-seed01';
const suspendedUserId = '00000000-0000-4000-8000-000000000013';
const axeAddress = '/plan/s/atlas-links-seed01/connections';

/** The writer's five characters, by name, with fixed IDs so the spec can open their sheets. */
const cast = {
  ana: 'e2e17140-0000-4000-8000-000000000001',
  ion: 'e2e17140-0000-4000-8000-000000000002',
  vali: 'e2e17140-0000-4000-8000-000000000003',
  mara: 'e2e17140-0000-4000-8000-000000000004',
  lupul: 'e2e17140-0000-4000-8000-000000000005',
};

/** Removes this spec's characters (their relationships go with them) and story, and puts the category colours back. */
function cleanUp() {
  runSql(`
    delete from public.story_characters where story_id = '${writerStoryId}';
    -- The colour test picks colours for the categories; back to the defaults, so a second run
    -- starts from orange again.
    update public.story_plans set relationship_colours = '{}'::jsonb
      where story_id = '${writerStoryId}';
    delete from public.stories where slug in ('atlas-links-seed01', 'atlas-wide-seed01');
    update public.profiles set locale = 'ro' where handle in ('adult_writer', 'suspended_user');`);
}

/** The writer's cast: Ana, Ion, Vali, Mara and Lupul, with no relationships yet. */
function seedWriterCast() {
  const rows = Object.entries({
    ana: 'Ana',
    ion: 'Ion',
    vali: 'Vali',
    mara: 'Mara',
    lupul: 'Lupul',
  })
    .map(
      ([key, name]) =>
        `('${cast[key as keyof typeof cast]}', '${writerStoryId}', '${writerId}', '${name}')`,
    )
    .join(', ');
  runSql(`insert into public.story_characters (id, story_id, user_id, name) values ${rows};`);
}

/** suspended_user's story with three connected characters, for the accessibility checks. */
function seedAxeStory() {
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating)
    values ('${suspendedUserId}', 'atlas-links-seed01', 'Farul de pe stâncă', 'Un far stins.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages');
    insert into public.story_characters (id, story_id, user_id, name)
    select ('e2e17141-0000-4000-8000-00000000000' || n)::uuid, stories.id, stories.user_id, names.name
    from public.stories, (values (1, 'Ileana Pescaru'), (2, 'Toma Pescaru'), (3, 'Radu')) as names (n, name)
    where stories.slug = 'atlas-links-seed01';
    insert into public.story_character_relationships (story_id, user_id, from_character_id, to_character_id, kind, note)
    select stories.id, stories.user_id, links.from_id::uuid, links.to_id::uuid, links.kind, ''
    from public.stories, (values
      ('e2e17141-0000-4000-8000-000000000001', 'e2e17141-0000-4000-8000-000000000002', 'partner_of'),
      ('e2e17141-0000-4000-8000-000000000001', 'e2e17141-0000-4000-8000-000000000003', 'parent_of'),
      ('e2e17141-0000-4000-8000-000000000003', 'e2e17141-0000-4000-8000-000000000002', 'resents')
    ) as links (from_id, to_id, kind)
    where stories.slug = 'atlas-links-seed01';`);
}

/** adult_writer's published story of a parent with eight children: a wide tree. */
function seedWideStory() {
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating, first_published_at)
    values ('${writerId}', 'atlas-wide-seed01', 'Opt frați', 'O familie mare.', 'ro',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status,
      published_title, published_body, first_published_at, last_published_at)
    select id, user_id, 'e2e38aaa', 1, 'Unu', 'Unu.', 'published', 'Unu', 'Unu.', now(), now()
    from public.stories where slug = 'atlas-wide-seed01';
    insert into public.story_characters (id, story_id, user_id, name)
    select ('e2e17380-0000-4000-8000-00000000000' || n)::uuid, stories.id, stories.user_id,
      case n when 0 then 'Mama' else 'Copil ' || n end
    from public.stories, generate_series(0, 8) as n where stories.slug = 'atlas-wide-seed01';
    insert into public.story_character_relationships (story_id, user_id, from_character_id, to_character_id, kind, note)
    select stories.id, stories.user_id, 'e2e17380-0000-4000-8000-000000000000',
      ('e2e17380-0000-4000-8000-00000000000' || n)::uuid, 'parent_of', ''
    from public.stories, generate_series(1, 8) as n where stories.slug = 'atlas-wide-seed01';
    insert into public.story_plans (story_id, user_id, public_areas)
    select id, user_id, array['relationship_map', 'family_tree'] from public.stories
    where slug = 'atlas-wide-seed01'
    on conflict (story_id) do update set public_areas = excluded.public_areas;`);
}

/** The box that holds a wide drawing. */
type DrawingId = 'atlas-family-tree';

/**
 * Whether the drawing's card furthest to one side sits whole inside the box, so a person can read
 * it. The furthest card is measured, because the children stand in no promised order.
 */
async function isOuterCardInView(page: Page, drawing: DrawingId, side: 'left' | 'right') {
  return page.getByTestId(drawing).evaluate((region, wantedSide) => {
    const cards = [...region.querySelectorAll('li')].map((item) => item.getBoundingClientRect());
    cards.sort((one, other) => one.left - other.left);
    const card = wantedSide === 'left' ? cards[0] : cards[cards.length - 1];
    if (card === undefined) return false;
    const box = region.getBoundingClientRect();
    const isAcross = card.left >= box.left - 1 && card.right <= box.right + 1;
    return isAcross && card.top >= box.top - 1 && card.bottom <= box.bottom + 1;
  }, side);
}

/**
 * Presses one of a drawing's two buttons until it says it is at its end.
 *
 * @param page - the page with the drawing
 * @param buttonName - "Next in Family tree", for example
 */
async function pressToTheEnd(page: Page, buttonName: string) {
  const button = page.getByRole('button', { name: buttonName, exact: true });
  await expect(button).toBeVisible();
  // Eight cards are never more than twelve presses wide, on the smallest phone too.
  for (let press = 0; press < 12; press += 1) {
    if ((await button.getAttribute('aria-disabled')) === 'true') break;
    await button.click();
    await page.waitForTimeout(50);
  }
  await expect(button).toHaveAttribute('aria-disabled', 'true');
}

/** Opens an address in English as a persona, at a width, in a fresh browser context. */
async function openAs(
  browser: Browser,
  persona: SignInPersonaName,
  path: string,
  width = 1440,
): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where handle = '${persona}';`);
  const context = await browser.newContext({ viewport: { width, height: 1000 } });
  await useSessionInBrowser(context, (await signInPersona(persona)).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/**
 * Waits for the Relationships group on a character's sheet: every group is open on the new-look
 * sheet (board E23, NEWLOOK-8a).
 */
async function openRelationshipsCard(page: Page) {
  await expect(page.getByRole('region', { name: 'Relationships', exact: true })).toBeVisible();
}

/** Opens "Add a relationship" over a character's sheet (story 6.5) and returns the dialog. */
async function openAddDialog(page: Page) {
  const section = page.getByRole('region', { name: 'Relationships', exact: true });
  await section.getByRole('button', { name: 'Add a relationship' }).click();
  const dialog = page.getByRole('dialog', { name: 'Add a relationship' });
  await expect(dialog).toBeVisible();
  return dialog;
}

/**
 * Opens "Add a relationship" from the head of the Relationships page (boards E25 and E26,
 * NEWLOOK-8b) and returns the dialog, over the Map and the Family tree alike.
 */
async function openAddOnConnections(page: Page) {
  await page.getByRole('button', { name: 'Add a relationship' }).click();
  const dialog = page.getByRole('dialog', { name: 'Add a relationship' });
  await expect(dialog).toBeVisible();
  return dialog;
}

/** Switches the Relationships page to one of its two views: Map or Family tree. */
async function showView(page: Page, name: 'Map' | 'Family tree') {
  // The radio itself is visually hidden; a person clicks the segment's label.
  await page.getByRole('group', { name: 'View' }).getByText(name, { exact: true }).click();
  await expect(page.getByRole('radio', { name, exact: true })).toBeChecked();
}

/** One relationship to add: from whom, which relationship, to whom. */
interface NewLink {
  from: string;
  kind: string;
  to: string;
}

/**
 * Fills in and sends "Add a relationship" from the head of the Relationships page, then closes
 * the dialog; the view underneath (Map or Family tree) stays as it was.
 */
async function addOnConnections(page: Page, { from, kind, to }: NewLink) {
  const dialog = await openAddOnConnections(page);
  await dialog.getByLabel('Character', { exact: true }).selectOption({ label: from });
  await dialog.getByLabel('Relationship', { exact: true }).selectOption({ label: kind });
  await dialog.getByLabel('Other character', { exact: true }).selectOption({ label: to });
  await dialog.getByRole('button', { name: 'Add relationship' }).click();
  await expect(dialog.getByText('Relationship added.')).toBeVisible();
  await dialog.getByRole('button', { name: 'Close' }).click();
  await expect(dialog).toBeHidden();
}

test.describe('Story Atlas connections (S1-E17-14 to S1-E17-16)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedWriterCast();
    seedAxeStory();
    seedWideStory();
  });
  test.afterAll(cleanUp);

  test('a relationship added on a sheet shows on both sheets', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/characters/${cast.ana}`);
    await openRelationshipsCard(page);
    const section = page.getByRole('region', { name: 'Relationships', exact: true });
    await expect(section.getByText('No relationships yet.')).toBeVisible();
    // Add a relationship opens a dialog over the sheet (story 6.5, board E24).
    const dialog = await openAddDialog(page);
    // The first character is the sheet's own, read-only with its face (board E24).
    await expect(dialog.getByRole('group', { name: 'Character', exact: true })).toContainText(
      'Ana',
    );
    // One Relationship drop-down: the twelve kinds, Cousin of and Custom.
    const kinds = dialog.getByLabel('Relationship', { exact: true });
    await expect(kinds.locator('option')).toHaveText([
      'Parent of',
      'Sibling of',
      'Partner or spouse of',
      'Cousin of',
      'Loves',
      'Turned or made',
      'Friend of',
      'Ally of',
      'Mentors',
      'Works for',
      'Enemy of',
      'Resents',
      'Killed',
      'Custom (your own label)',
    ]);
    // Nothing picked yet: the button says what is missing.
    await dialog.getByRole('button', { name: 'Add relationship' }).click();
    await expect(dialog.getByText('Pick both characters.')).toBeVisible();
    // Custom asks for the writer's own label, and needs it.
    await kinds.selectOption({ label: 'Custom (your own label)' });
    await dialog.getByLabel('Other character', { exact: true }).selectOption({ label: 'Lupul' });
    await expect(dialog.getByRole('textbox', { name: 'What is Ana to Lupul?' })).toBeVisible();
    await dialog.getByRole('button', { name: 'Add relationship' }).click();
    await expect(dialog.getByText('Write your label for this relationship.')).toBeVisible();
    // A parent with a note; no clash, so no warning and the button stays Add relationship.
    await kinds.selectOption('parent_of');
    await dialog.getByLabel('Other character', { exact: true }).selectOption({ label: 'Vali' });
    await dialog.getByRole('textbox', { name: 'Note (optional)' }).fill('Raised him alone.');
    await dialog.getByRole('button', { name: 'Add relationship' }).click();
    await expect(dialog.getByText('Relationship added.')).toBeVisible();
    await expect(dialog.getByRole('button', { name: 'Save anyway' })).toHaveCount(0);
    // Go back closes the dialog; the sheet lists the new relationship.
    await dialog.getByRole('button', { name: 'Go back' }).click();
    await expect(dialog).toBeHidden();
    await expect(
      section.getByText('Ana is the parent of Vali', { exact: true }).first(),
    ).toBeVisible();
    await expect(section.getByText('Raised him alone.')).toBeVisible();
    // ?add=relationship (the First steps link, NEWLOOK-8a) opens the same dialog here; Esc closes it.
    await page.goto(`${page.url().split('?')[0]}?add=relationship`);
    await expect(page.getByRole('dialog', { name: 'Add a relationship' })).toBeVisible();
    await page.keyboard.press('Escape');
    await expect(page.getByRole('dialog', { name: 'Add a relationship' })).toBeHidden();
    await expect(page).not.toHaveURL(/add=relationship/);
    // Listed on Vali's sheet too.
    await page.goto(`${planAddress}/characters/${cast.vali}`);
    // Listed on Vali's sheet too, told from his side (GAPS-3).
    await openRelationshipsCard(page);
    const valiSection = page.getByRole('region', { name: 'Relationships', exact: true });
    await expect(
      valiSection.getByText('Vali is the child of Ana', { exact: true }).first(),
    ).toBeVisible();
    await page.context().close();
  });

  test('Change opens a relationship filled in, saves it, and Undo puts the old one back', async ({
    browser,
  }) => {
    // Kept private first, to see that a change leaves that alone.
    runSql(`update public.story_character_relationships set is_private = true
      where from_character_id = '${cast.ana}' and to_character_id = '${cast.vali}';`);
    const page = await openAs(browser, 'adult_writer', `${planAddress}/connections`);
    const list = page.getByRole('region', { name: 'Relationships', exact: true });
    await list.getByRole('button', { name: 'Change Ana is the parent of Vali' }).click();
    const dialog = page.getByRole('dialog', { name: 'Change a relationship' });
    // Step 1: the form holds the relationship; only its own two characters can be picked.
    const first = dialog.getByLabel('Character', { exact: true });
    await expect(first).toHaveValue(cast.ana);
    await expect(first.locator('option')).toHaveText(['Ana', 'Vali']);
    await expect(dialog.getByRole('group', { name: 'Other character' })).toContainText('Vali');
    const kinds = dialog.getByLabel('Relationship', { exact: true });
    await expect(kinds).toHaveValue('parent_of');
    const note = dialog.getByRole('textbox', { name: 'Note (optional)' });
    await expect(note).toHaveValue('Raised him alone.');
    // Step 2: another type, the other way round; the note stays without typing it again.
    await kinds.selectOption('loves');
    await first.selectOption({ label: 'Vali' });
    await expect(dialog.getByRole('group', { name: 'Other character' })).toContainText('Ana');
    await dialog.getByRole('button', { name: 'Save', exact: true }).click();
    await expect(dialog).toBeHidden();
    await expect(list.getByText('Vali loves Ana', { exact: true }).first()).toBeVisible();
    await expect(list.getByText('Raised him alone.')).toBeVisible();
    await expect(list.getByText('Ana is the parent of Vali', { exact: true })).toHaveCount(0);
    expect(
      runSql(`select kind || ' ' || is_private from public.story_character_relationships
        where from_character_id = '${cast.vali}' and to_character_id = '${cast.ana}';`).trim(),
    ).toBe('loves true');
    // Step 3: Undo puts the old one back.
    await expect(page.getByText('Relationship changed.')).toBeVisible();
    await page.getByRole('button', { name: 'Undo' }).click();
    await expect(
      list.getByText('Ana is the parent of Vali', { exact: true }).first(),
    ).toBeVisible();
    runSql(`update public.story_character_relationships set is_private = false
      where from_character_id = '${cast.ana}' and to_character_id = '${cast.vali}';`);
    await page.context().close();
  });

  test('Change refuses a double and gives the same advice on a clash as Add', async ({
    browser,
  }) => {
    // Ana is also a friend and an enemy of Vali, beside the parent of the first test.
    runSql(`insert into public.story_character_relationships
        (story_id, user_id, from_character_id, to_character_id, kind)
      select '${writerStoryId}', '${writerId}', '${cast.ana}', '${cast.vali}', kind
      from unnest(array['friend_of', 'enemy_of']) as kind;`);
    const page = await openAs(browser, 'adult_writer', `${planAddress}/characters/${cast.ana}`);
    const section = page.getByRole('region', { name: 'Relationships', exact: true });
    await section.getByRole('button', { name: 'Change Ana is a friend of Vali' }).click();
    const dialog = page.getByRole('dialog', { name: 'Change a relationship' });
    const kinds = dialog.getByLabel('Relationship', { exact: true });
    const save = dialog.getByRole('button', { name: 'Save', exact: true });
    // A double: the same words as in Add.
    await kinds.selectOption('enemy_of');
    await save.click();
    await expect(dialog.getByText('That relationship is already there.')).toBeVisible();
    // A clash with the parent: the same advice, and Go back returns to the form.
    await kinds.selectOption('sibling_of');
    await save.click();
    await expect(dialog.getByText('This clashes with one already there')).toBeVisible();
    await expect(dialog.getByRole('button', { name: 'Save anyway' })).toBeVisible();
    await dialog.getByRole('button', { name: 'Go back' }).click();
    // Only the note: a relationship is never its own double.
    await kinds.selectOption('friend_of');
    await dialog.getByRole('textbox', { name: 'Note (optional)' }).fill('Since school.');
    await save.click();
    await expect(dialog).toBeHidden();
    await expect(section.getByText('Since school.')).toBeVisible();
    runSql(`delete from public.story_character_relationships
      where story_id = '${writerStoryId}' and kind in ('friend_of', 'enemy_of');`);
    await page.context().close();
  });

  test('Add a relationship at the head of the Relationships page opens the dialog over both views', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/connections`);
    await expect(page.getByRole('heading', { name: 'Relationships', level: 1 })).toBeVisible();
    // The head's main button opens the dialog of board E24; the map has no form at its foot.
    const dialog = await openAddOnConnections(page);
    await expect(dialog.getByLabel('Character', { exact: true })).toBeVisible();
    await expect(page.getByRole('region', { name: 'Add a relationship', exact: true })).toHaveCount(
      0,
    );
    await dialog.getByRole('button', { name: 'Close' }).click();
    await expect(dialog).toBeHidden();
    // The same button over the Family tree (board E26), the tree's only "Add a relationship".
    await showView(page, 'Family tree');
    await expect(page.getByRole('button', { name: 'Add a relationship' })).toHaveCount(1);
    await openAddOnConnections(page);
    await dialog.getByRole('button', { name: 'Close' }).click();
    // At a glance's "First steps" link (?add=1) opens it at once, and ?add=1 leaves the address.
    await page.goto(`${planAddress}/connections?add=1`);
    await expect(dialog).toBeVisible();
    await expect(page).toHaveURL(/\/connections$/);
    await page.context().close();
  });

  test('the map draws every relationship, a kind picks its lines and a name opens the sheet', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/connections`);
    await expect(page.getByRole('link', { name: 'Relationships' })).toHaveAttribute(
      'aria-current',
      'page',
    );
    await addOnConnections(page, {
      from: 'Ion',
      kind: 'Partner or spouse of',
      to: 'Ana',
    });
    await addOnConnections(page, { from: 'Ion', kind: 'Killed', to: 'Lupul' });
    const map = page.getByTestId('atlas-relationship-map');
    // At rest: one line for each two people, none of them in a category's color (S1-E17-39).
    await expect(map.locator('[data-map-line]')).toHaveCount(3);
    await expect(map.locator('[data-category]')).toHaveCount(0);
    // Mara has no relationship yet, so she is named under the map instead (G10b2).
    await expect(page.getByText('Not on the map yet: Mara', { exact: true })).toBeVisible();
    // The same relationships in words under the map (story 6.6), with their count and category.
    const list = page.getByRole('region', { name: 'Relationships', exact: true });
    await expect(list.getByText('3 relationships', { exact: true })).toBeVisible();
    await expect(list.getByText('Ion killed Lupul', { exact: true }).first()).toBeVisible();
    // The old List view (?view=list) opens the map, whose list is under it.
    await page.goto(`${planAddress}/connections?view=list`);
    await expect(page.getByRole('radio', { name: 'Map', exact: true })).toBeChecked();
    // Conflict brings out its one line; the list under the map keeps every relationship.
    const conflict = page.getByRole('button', { name: 'Conflict' });
    await conflict.click();
    await expect(conflict).toHaveAttribute('aria-pressed', 'true');
    await expect(map.locator('[data-category]')).toHaveCount(1);
    await expect(map.locator('[data-category="conflict"]')).toHaveCount(1);
    await expect(list.getByText('3 relationships', { exact: true })).toBeVisible();
    // Only the kinds this story uses have a chip.
    await expect(page.getByRole('button', { name: 'Love' })).toHaveCount(0);
    // A name opens the person's card with the keyboard too, and the card leads to the sheet.
    await map.getByRole('button', { name: 'Lupul', exact: true }).focus();
    await page.keyboard.press('Enter');
    await page.getByTestId('atlas-map-card').getByRole('link', { name: 'Open character' }).click();
    await expect(page).toHaveURL(new RegExp(`/characters/${cast.lupul}$`));
    await expect(page.getByRole('heading', { level: 2, name: 'Lupul' })).toBeVisible();
    await page.context().close();
  });

  test('a category colour picked under Category colors is kept for the story (CALM-9, E25)', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/connections`);
    const map = page.getByTestId('atlas-relationship-map');
    // Conflict stands out, so its line shows in its color.
    await page.getByRole('button', { name: 'Conflict' }).click();
    await expect(map.locator('[data-category="conflict"]')).toHaveCount(1);
    // Conflict starts orange, its default.
    await expect(map.locator('[data-category="conflict"]')).toHaveAttribute(
      'stroke',
      'var(--atlas-swatch-orange)',
    );
    // Open the fold and pick Red for Conflict.
    await page.getByText('Category colors', { exact: true }).click();
    const conflictColours = page.getByRole('radiogroup', { name: 'Color for Conflict' });
    await expect(conflictColours.getByRole('radio', { name: 'Orange' })).toHaveAttribute(
      'aria-checked',
      'true',
    );
    await conflictColours.getByRole('radio', { name: 'Red' }).click();
    await expect(conflictColours.getByRole('radio', { name: 'Red' })).toHaveAttribute(
      'aria-checked',
      'true',
    );
    await expect(map.locator('[data-category="conflict"]')).toHaveAttribute(
      'stroke',
      'var(--atlas-swatch-red)',
    );
    // Arrow keys move along the group and choose, as in any radio group: Red to Blue.
    await page.keyboard.press('ArrowRight');
    await expect(conflictColours.getByRole('radio', { name: 'Blue' })).toBeFocused();
    await expect(conflictColours.getByRole('radio', { name: 'Blue' })).toHaveAttribute(
      'aria-checked',
      'true',
    );
    // The choice is saved on the story: after a reload it is still there.
    await expect
      .poll(() =>
        runSql(
          `select plans.relationship_colours ->> 'conflict' from public.story_plans as plans
           join public.stories on stories.id = plans.story_id
           where stories.slug = 'statia-meteo-seed01';`,
        ).trim(),
      )
      .toBe('blue');
    await page.reload();
    await page.getByRole('button', { name: 'Conflict' }).click();
    await expect(map.locator('[data-category="conflict"]')).toHaveAttribute(
      'stroke',
      'var(--atlas-swatch-blue)',
    );
    await page.context().close();
  });

  for (const width of [390, 768, 1440]) {
    test(`every person on a wide family tree can be reached with the buttons at ${width} px`, async ({
      browser,
    }) => {
      const page = await openAs(
        browser,
        'adult_writer',
        '/s/atlas-wide-seed01/atlas/family-tree',
        width,
      );
      // The family tree opens on its chosen person, so both ends are tried.
      await pressToTheEnd(page, 'Next in Family tree');
      expect(await isOuterCardInView(page, 'atlas-family-tree', 'right')).toBe(true);
      await pressToTheEnd(page, 'Previous in Family tree');
      expect(await isOuterCardInView(page, 'atlas-family-tree', 'left')).toBe(true);
      // The drawing moves inside its box; the page itself never scrolls sideways.
      expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(
        width,
      );
      await page.context().close();
    });
  }

  test('the family tree lays out generations and names who is left off', async ({ browser }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/connections?view=tree`);
    const generations = page
      .getByRole('region', { name: 'Generations', exact: true })
      .getByRole('listitem');
    // It opens on the first character with a family, Ana (story 6.7: any character can have one).
    await expect(page.getByLabel('Whose tree', { exact: true })).toHaveValue(cast.ana);
    await expect(generations).toHaveText(['Generation 1: Ana, Ion', 'Generation 2: Vali']);
    await expect(
      page.getByText('2 characters with no family links are left off: Lupul and Mara.'),
    ).toBeVisible();
    // The key says what the tree is built from, in words (board E26).
    await expect(
      page.getByText(
        'Built from “Parent of”, “Partner or spouse of” and “Sibling of”. Oldest at the top.',
      ),
    ).toBeVisible();
    // A maker counts as lineage once the box is ticked (S1-E17-16).
    await addOnConnections(page, { from: 'Mara', kind: 'Turned or made', to: 'Lupul' });
    await expect(page.getByText(/2 characters with no family links are left off/)).toBeVisible();
    await page.getByLabel('Include turned or made').check();
    await expect(page.getByText(/left off/)).toHaveCount(0);
    // Whose tree: Mara's family, with her card ringed and opening her sheet.
    await page.getByLabel('Whose tree', { exact: true }).selectOption({ label: 'Mara' });
    await expect(generations).toHaveText(['Generation 1: Mara', 'Generation 2: Lupul']);
    const maraCard = page.getByTestId('atlas-family-tree').getByRole('link', { name: /^Mara\b/ });
    await expect(maraCard).toHaveAttribute('href', `${planAddress}/characters/${cast.mara}`);
    await expect(maraCard).toHaveClass(/ring-thread/);
    // Without makers Mara has no family, and the page says so instead of drawing nothing.
    await page.getByLabel('Include turned or made').uncheck();
    await expect(page.getByText('Mara has no family links yet.')).toBeVisible();
    await page.context().close();
  });

  test('on a phone the family tree scrolls sideways and opens on the chosen character', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/connections?view=tree`);
    await page.setViewportSize({ width: 390, height: 844 });
    await page.getByLabel('Whose tree', { exact: true }).selectOption({ label: 'Vali' });
    const swipe = page.getByText('Swipe sideways for the whole tree.');
    await expect(swipe).toBeVisible();
    // The chosen character's card sits inside the scrolling box's visible width.
    const drawing = page.getByTestId('atlas-family-tree');
    const valiCard = drawing.getByRole('link', { name: /^Vali\b/ });
    await expect
      .poll(async () => {
        const box = await drawing.boundingBox();
        const card = await valiCard.boundingBox();
        if (box === null || card === null) return false;
        return card.x >= box.x && card.x + card.width <= box.x + box.width;
      })
      .toBe(true);
    // The page itself never scrolls sideways (CLAUDE.md rule 21).
    const pageScrolls = await page.evaluate(
      () => document.documentElement.scrollWidth > document.documentElement.clientWidth,
    );
    expect(pageScrolls).toBe(false);
    // The swipe line shows once: the next visit leaves it out (story 6.7).
    await page.reload();
    await expect(drawing).toBeVisible();
    await expect(swipe).toHaveCount(0);
    await page.context().close();
  });

  test('Delete happens at once, Undo puts it back, and a second delete is gone from both sheets', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/connections`);
    const list = page.getByRole('region', { name: 'Relationships', exact: true });
    // Design books item 14: no question first; "Removed. Undo" shows for 8 seconds (story 6.6).
    await list.getByRole('button', { name: 'Delete Ion killed Lupul' }).click();
    await expect(list.getByText('Ion killed Lupul', { exact: true })).toHaveCount(0);
    const note = page.locator('[aria-live]').filter({ hasText: 'Removed.' });
    await note.getByRole('button', { name: 'Undo' }).click();
    await expect(list.getByRole('button', { name: 'Delete Ion killed Lupul' })).toBeVisible();
    await expect(note).toHaveCount(0);
    await list.getByRole('button', { name: 'Delete Ion killed Lupul' }).click();
    await expect(list.getByText('Ion killed Lupul', { exact: true })).toHaveCount(0);
    await page.goto(`${planAddress}/characters/${cast.lupul}`);
    await openRelationshipsCard(page);
    await expect(
      page
        .getByRole('region', { name: 'Relationships', exact: true })
        .getByText('Ion killed Lupul', { exact: true }),
    ).toHaveCount(0);
    expect(
      runSql(
        `select count(*) from public.story_character_relationships where story_id = '${writerStoryId}'`,
      ),
    ).toBe('3');
    await page.context().close();
  });

  test('a cousin says which cousin, and an "Other" one reads from each side', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/connections?view=list`);
    const form = await openAddOnConnections(page);
    const list = page.getByRole('region', { name: 'Relationships', exact: true });
    // A second cousin once removed (G10b: first to third cousins, up to three times removed).
    await form.getByLabel('Character', { exact: true }).selectOption({ label: 'Mara' });
    await form.getByLabel('Relationship', { exact: true }).selectOption({ label: 'Cousin of' });
    await form.getByLabel('Other character', { exact: true }).selectOption({ label: 'Vali' });
    await form.getByLabel('Which cousin', { exact: true }).selectOption({ label: 'Second cousin' });
    await form
      .getByLabel('Generations apart', { exact: true })
      .selectOption({ label: 'Once removed' });
    await form.getByRole('button', { name: 'Add relationship' }).click();
    await expect(
      list.getByText('Mara is the second cousin once removed of Vali', { exact: true }).first(),
    ).toBeVisible();
    // Custom: the writer's own label, both ways.
    await form.getByLabel('Character', { exact: true }).selectOption({ label: 'Ana' });
    await form
      .getByLabel('Relationship', { exact: true })
      .selectOption({ label: 'Custom (your own label)' });
    await form.getByLabel('Other character', { exact: true }).selectOption({ label: 'Mara' });
    await form.getByRole('textbox', { name: 'What is Ana to Mara?' }).fill('godmother of');
    await form
      .getByRole('textbox', { name: 'What is Mara to Ana? (optional)' })
      .fill('goddaughter of');
    await form.getByRole('button', { name: 'Add relationship' }).click();
    await expect(list.getByText('Ana: godmother of Mara', { exact: true }).first()).toBeVisible();
    await form.getByRole('button', { name: 'Close' }).click();
    // In Ana's tree, the younger cousin sits a generation below Mara; Mara joins the top row.
    await showView(page, 'Family tree');
    await expect(
      page.getByRole('region', { name: 'Generations', exact: true }).getByRole('listitem').first(),
    ).toHaveText('Generation 1: Ana, Ion, Mara');
    // Mara's sheet tells it from her side.
    await page.goto(`${planAddress}/characters/${cast.mara}`);
    await openRelationshipsCard(page);
    const maraSection = page.getByRole('region', { name: 'Relationships', exact: true });
    await expect(
      maraSection.getByText('Mara: goddaughter of Ana', { exact: true }).first(),
    ).toBeVisible();
    await page.context().close();
  });

  test('a clashing relationship warns, and Save anyway keeps it with a note', async ({
    browser,
  }) => {
    const page = await openAs(browser, 'adult_writer', `${planAddress}/characters/${cast.vali}`);
    await openRelationshipsCard(page);
    const section = page.getByRole('region', { name: 'Relationships', exact: true });
    const dialog = await openAddDialog(page);
    // Ana is Vali's parent; making them siblings too is a clash (G10b, handoff A5; story 6.5).
    await dialog.getByLabel('Relationship', { exact: true }).selectOption({ label: 'Sibling of' });
    await dialog.getByLabel('Other character', { exact: true }).selectOption({ label: 'Ana' });
    await dialog.getByRole('button', { name: 'Add relationship' }).click();
    await expect(dialog.getByText('This clashes with one already there')).toBeVisible();
    await expect(dialog.getByText(/“Ana is the parent of Vali” is already there/)).toBeVisible();
    // Go back closes the warning and saves nothing.
    await dialog.getByRole('button', { name: 'Go back' }).click();
    await expect(dialog.getByLabel('Relationship', { exact: true })).toBeFocused();
    await expect(section.getByText('Vali is the sibling of Ana', { exact: true })).toHaveCount(0);
    // Never a block: Save anyway keeps it, with the note (above the warning) on how both are true.
    await dialog.getByRole('button', { name: 'Add relationship' }).click();
    await dialog
      .getByRole('textbox', { name: 'Note (optional)' })
      .fill('A spell swapped their ages.');
    await dialog.getByRole('button', { name: 'Save anyway' }).click();
    await expect(dialog.getByText('Relationship added.')).toBeVisible();
    await dialog.getByRole('button', { name: 'Close' }).click();
    await expect(
      section.getByText('Vali is the sibling of Ana', { exact: true }).first(),
    ).toBeVisible();
    await expect(section.getByText('A spell swapped their ages.')).toBeVisible();
    await page.context().close();
  });

  test('a gender picks mother and son, and the tree’s Add a relationship adds a child', async ({
    browser,
  }) => {
    // Ana is Vali's parent. With a gender she is his mother (GAPS-3, board
    // AtlasCharacterRelationship).
    const page = await openAs(browser, 'adult_writer', `${planAddress}/characters/${cast.ana}`);
    const gender = page.getByLabel('Gender', { exact: true });
    await expect(gender.locator('option')).toHaveText(['Not set', 'She', 'He', 'They']);
    await gender.selectOption({ label: 'She' });
    await expect(page.locator('#atlas-character-gender-save')).toHaveText('Saved');
    await openRelationshipsCard(page);
    await expect(
      page
        .getByRole('region', { name: 'Relationships', exact: true })
        .getByText('Ana is the mother of Vali', { exact: true })
        .first(),
    ).toBeVisible();
    // On Vali's own sheet it is told from his side: the son.
    await page.goto(`${planAddress}/characters/${cast.vali}`);
    await page.getByLabel('Gender', { exact: true }).selectOption({ label: 'He' });
    await expect(page.locator('#atlas-character-gender-save')).toHaveText('Saved');
    await openRelationshipsCard(page);
    await expect(
      page
        .getByRole('region', { name: 'Relationships', exact: true })
        .getByText('Vali is the son of Ana', { exact: true })
        .first(),
    ).toBeVisible();
    // The head's main button opens the same dialog over the tree as on a sheet (story 6.7, boards
    // E24 and E26, NEWLOOK-8b). Reduced
    // motion, as checkScreen does, so axe measures the settled page and not one still fading in.
    await page.emulateMedia({ reducedMotion: 'reduce' });
    await page.goto(`${planAddress}/connections?view=tree`);
    await page.getByLabel('Whose tree', { exact: true }).selectOption({ label: 'Mara' });
    await page.getByRole('button', { name: 'Add a relationship' }).click();
    const dialog = page.getByRole('dialog', { name: 'Add a relationship' });
    // Both characters are picked here: the tree fixes neither.
    await dialog.getByRole('button', { name: 'Add relationship' }).click();
    await expect(dialog.getByText('Pick both characters.')).toBeVisible();
    const results = await new AxeBuilder({ page })
      .withTags(['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'])
      .analyze();
    expect(results.violations).toEqual([]);
    /** Picks Mara as Lupul's parent and sends it. */
    async function addMaraAsParent(click: 'click' | 'dblclick') {
      await dialog.getByLabel('Character', { exact: true }).selectOption({ label: 'Mara' });
      await dialog.getByLabel('Relationship', { exact: true }).selectOption({ label: 'Parent of' });
      await dialog.getByLabel('Other character', { exact: true }).selectOption({ label: 'Lupul' });
      await dialog.getByRole('button', { name: 'Add relationship' })[click]();
    }
    // A double click saves once (break test, 10 Nov 2026); the count below proves it.
    await addMaraAsParent('dblclick');
    await expect(dialog.getByText('Relationship added.')).toBeVisible();
    expect(
      runSql(`select count(*) from public.story_character_relationships
        where from_character_id = '${cast.mara}' and to_character_id = '${cast.lupul}' and kind = 'parent_of'`),
    ).toBe('1');
    // The same relationship a second time is refused in plain words, and nothing is added.
    await addMaraAsParent('click');
    await expect(dialog.getByText('That relationship is already there.')).toBeVisible();
    expect(
      runSql(`select count(*) from public.story_character_relationships
        where from_character_id = '${cast.mara}' and to_character_id = '${cast.lupul}' and kind = 'parent_of'`),
    ).toBe('1');
    // Close shuts the dialog, and Lupul joins Mara's tree.
    await dialog.getByRole('button', { name: 'Close' }).click();
    await expect(dialog).toHaveCount(0);
    await expect(
      page
        .getByRole('region', { name: 'Generations', exact: true })
        .getByRole('listitem')
        .filter({ hasText: 'Lupul' }),
    ).toHaveCount(1);
    // A very long name with no spaces stays inside its box on the tree.
    const longName = 'Pneumonoultramicroscopicsilicovolcanoconiosis'.repeat(2).slice(0, 80);
    runSql(`update public.story_characters set name = '${longName}' where id = '${cast.lupul}'`);
    await page.reload();
    await page.getByLabel('Whose tree', { exact: true }).selectOption({ label: 'Mara' });
    // The card's name is the character's name, then their line.
    const longBox = page
      .getByTestId('atlas-family-tree')
      .getByRole('link', { name: new RegExp(`^${longName}\\b`) });
    await expect(longBox).toBeVisible();
    expect(await longBox.evaluate((box) => box.scrollWidth <= box.clientWidth + 1)).toBe(true);
    runSql(`update public.story_characters set name = 'Lupul' where id = '${cast.lupul}'`);
    await page.context().close();
  });

  for (const view of everyView([axeAddress])) {
    test(`connections pass axe at ${view.width} px, ${view.theme}, ${view.language}`, async ({
      browser,
    }) => {
      runSql(
        `update public.profiles set locale = '${view.language}' where id = '${suspendedUserId}';`,
      );
      const context = await browser.newContext();
      await useSessionInBrowser(context, (await signInPersona('suspended_user')).session);
      const page = await context.newPage();
      await checkScreen(page, view);
      await expect(
        page
          .getByTestId('atlas-relationship-map')
          .getByRole('button', { name: 'Radu', exact: true }),
      ).toBeVisible();
      await expectNoDoodles(page);
      await context.close();
    });
  }
});

/**
 * The relationship map with faces, in a real browser (story S1-E17-39).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves, with the real cast of Hamlet (content/classics/atlases/en-hamlet.json):
 * - on a computer, a tablet and a phone no lines cross, no line runs through somebody else's face
 *   or name, nothing is cut off, nothing scrolls sideways, and the map is the same every time;
 * - each two people share one line; pointing at a name or reaching it with the keyboard brings out
 *   that person, and leaving it brings everybody back;
 * - a pressed name stays and opens a card, which Escape, "Show everyone", a second press and a
 *   press on the empty map close; the card never hides the name;
 * - a kind of relationship and a name are never picked together;
 * - the map with a person picked passes axe by day and at night.
 * Test data: one published story of adult_writer, deleted at the end.
 */
import { readFileSync } from 'node:fs';

import AxeBuilder from '@axe-core/playwright';
import { type Browser, type Locator, type Page } from '@playwright/test';

import { LANGUAGE_STORAGE_KEY } from './support/accessibility';
import { runSql } from './support/database';
import { expect, test } from './support/test';

const writerId = '00000000-0000-4000-8000-000000000001';
const slug = 'cast-map-seed01';
const address = `/s/${slug}/atlas/map`;

/** The parts of an atlas file this spec reads. */
interface AtlasFile {
  characters: { name: string; role: string; sheet: Record<string, string> }[];
  relationships: { from: string; to: string; kind: string; custom_label?: string }[];
}
const hamlet = JSON.parse(
  readFileSync('content/classics/atlases/en-hamlet.json', 'utf8'),
) as AtlasFile;

/** Writes a text for SQL, with its quotes doubled. */
const quoted = (text: string) => `'${text.replaceAll("'", "''")}'`;

/** One story with Hamlet's cast, whose map and characters are open to readers. */
function seedHamlet() {
  const people = hamlet.characters
    .map(
      ({ name, role, sheet }) =>
        `(${quoted(name)}, ${quoted(role)}, ${quoted(JSON.stringify(sheet))}::jsonb)`,
    )
    .join(', ');
  const ties = hamlet.relationships
    .map(
      ({ from, to, kind, custom_label: label }) =>
        `(${[from, to, kind, label ?? ''].map(quoted).join(', ')})`,
    )
    .join(', ');
  runSql(`insert into public.stories (user_id, slug, title, blurb, language_code, category_id, rating, first_published_at)
    values ('${writerId}', '${slug}', 'Hamlet', 'A prince.', 'en',
      (select id from public.categories where slug = 'fiction'), 'all_ages', now());
    insert into public.chapters (story_id, user_id, code, position, draft_title, draft_body, status,
      published_title, published_body, first_published_at, last_published_at)
    select id, user_id, 'e2e39aaa', 1, 'One', 'One.', 'published', 'One', 'One.', now(), now()
    from public.stories where slug = '${slug}';
    insert into public.story_characters (story_id, user_id, name, role, sheet)
    select stories.id, stories.user_id, people.name, people.role, people.sheet
    from public.stories, (values ${people}) as people (name, role, sheet)
    where stories.slug = '${slug}';
    insert into public.story_character_relationships
      (story_id, user_id, from_character_id, to_character_id, kind, custom_label, note)
    select stories.id, stories.user_id, one.id, other.id, ties.kind, ties.label, ''
    from public.stories, (values ${ties}) as ties (from_name, to_name, kind, label),
      public.story_characters as one, public.story_characters as other
    where stories.slug = '${slug}' and one.story_id = stories.id and other.story_id = stories.id
      and one.name = ties.from_name and other.name = ties.to_name;
    insert into public.story_plans (story_id, user_id, public_areas)
    select id, user_id, array['characters', 'relationship_map'] from public.stories
    where slug = '${slug}'
    on conflict (story_id) do update set public_areas = excluded.public_areas;`);
}

/** Removes the story; its cast and relationships go with it. */
function cleanUp() {
  runSql(`delete from public.stories where slug = '${slug}';`);
}

/** Opens the map as a visitor, in English, and waits until everybody has a place. */
async function openMap(browser: Browser, width: number, theme: 'light' | 'dark' = 'light') {
  const context = await browser.newContext({
    viewport: { width, height: 900 },
    colorScheme: theme,
    reducedMotion: 'reduce',
  });
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(address);
  const map = page.getByTestId('atlas-relationship-map');
  await expect(person(map, 'Hamlet')).toBeVisible();
  return { page, map };
}

/** A person's button on the map. */
const person = (map: Locator, name: string) => map.getByRole('button', { name, exact: true });

/** The card of the person picked. */
const cardOn = (page: Page) => page.getByTestId('atlas-map-card');

/**
 * Measures the map as it is drawn: which lines cross, which run through somebody's face or name,
 * who is cut off, and where everybody stands.
 */
function measure(map: Locator) {
  return map.evaluate((box) => {
    const frame = box.getBoundingClientRect();
    const drawing = (box.querySelector('svg') as SVGElement).getBoundingClientRect();
    const lines = [...box.querySelectorAll<SVGLineElement>('[data-map-line]')].map((line) => ({
      ids: (line.dataset.mapLine ?? '').split(' '),
      from: { x: line.x1.baseVal.value + drawing.left, y: line.y1.baseVal.value + drawing.top },
      to: { x: line.x2.baseVal.value + drawing.left, y: line.y2.baseVal.value + drawing.top },
    }));
    const people = [...box.querySelectorAll<HTMLElement>('[data-map-person]')].map((button) => ({
      id: button.dataset.mapPerson ?? '',
      name: button.querySelector('.sr-only')?.textContent ?? '',
      room: button.getBoundingClientRect(),
      parts: [...button.children].map((part) => part.getBoundingClientRect()),
    }));
    type Point = { x: number; y: number };
    const side = (a: Point, b: Point, c: Point) =>
      (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);
    const crossings = lines.flatMap((one, index) =>
      lines
        .slice(index + 1)
        .filter((other) => !one.ids.some((id) => other.ids.includes(id)))
        .filter(
          (other) =>
            side(one.from, one.to, other.from) * side(one.from, one.to, other.to) < 0 &&
            side(other.from, other.to, one.from) * side(other.from, other.to, one.to) < 0,
        )
        .map((other) => `${one.ids.join(' ')} x ${other.ids.join(' ')}`),
    );
    // Two hundred points along a line are closer together than any face or name is wide.
    const points = (line: (typeof lines)[number]) =>
      Array.from({ length: 201 }, (_, step) => ({
        x: line.from.x + ((line.to.x - line.from.x) * step) / 200,
        y: line.from.y + ((line.to.y - line.from.y) * step) / 200,
      }));
    const through = people.filter((who) =>
      lines.some(
        (line) =>
          !line.ids.includes(who.id) &&
          points(line).some((point) =>
            who.parts.some(
              (part) =>
                point.x > part.left &&
                point.x < part.right &&
                point.y > part.top &&
                point.y < part.bottom,
            ),
          ),
      ),
    );
    const cutOff = people.filter((who) =>
      who.parts.some(
        (part) => part.left < frame.left || part.right > frame.right || part.bottom > frame.bottom,
      ),
    );
    return {
      lines: lines.length,
      crossings,
      through: through.map((who) => who.name),
      cutOff: cutOff.map((who) => who.name),
      tooSmall: people.filter((who) => who.room.width < 44 || who.room.height < 44).length,
      places: people.map((who) => [
        who.name,
        Math.round(who.room.left - frame.left),
        Math.round(who.room.top - frame.top),
      ]),
      scrollsSideways: box.scrollWidth > box.clientWidth,
      pageWidth: document.documentElement.scrollWidth,
    };
  });
}

/** How many different pairs of people the file joins. */
const pairCount = new Set(hamlet.relationships.map(({ from, to }) => [from, to].sort().join('|')))
  .size;

test.describe('The relationship map with faces (S1-E17-39)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeAll(() => {
    cleanUp();
    seedHamlet();
  });
  test.afterAll(cleanUp);

  for (const width of [390, 768, 1024, 1440]) {
    test(`at ${width} px no lines cross, nothing is cut off and the map stays the same`, async ({
      browser,
    }) => {
      const { page, map } = await openMap(browser, width);
      const first = await measure(map);
      expect(first.lines).toBe(pairCount);
      expect(first.crossings).toEqual([]);
      expect(first.through).toEqual([]);
      expect(first.cutOff).toEqual([]);
      expect(first.tooSmall).toBe(0);
      expect(first.scrollsSideways).toBe(false);
      expect(first.pageWidth).toBeLessThanOrEqual(width);
      // Drawn again from nothing, everybody stands in the same place.
      await page.reload();
      await expect(person(map, 'Hamlet')).toBeVisible();
      expect((await measure(map)).places).toEqual(first.places);
      await page.context().close();
    });
  }

  test('pointing at a name brings out who they know, and leaving brings everybody back', async ({
    browser,
  }) => {
    const { page, map } = await openMap(browser, 1440);
    const before = (await measure(map)).places;
    await expect(map.locator('[data-category]')).toHaveCount(0);
    await person(map, 'Polonius').hover();
    // Two children, two people he works with, and Hamlet who killed him.
    await expect(map.locator('[data-category]')).toHaveCount(5);
    await expect(person(map, 'Voltimand')).toHaveClass(/is-faded/);
    await expect(person(map, 'Ophelia')).not.toHaveClass(/is-faded/);
    // Nobody moves, and no card opens yet.
    expect((await measure(map)).places).toEqual(before);
    await expect(cardOn(page)).toHaveCount(0);
    await page.mouse.move(2, 2);
    await expect(map.locator('[data-category]')).toHaveCount(0);
    await expect(map.locator('.is-faded')).toHaveCount(0);
    // The keyboard does the same.
    await page.getByRole('button', { name: 'Other', exact: true }).focus();
    await page.keyboard.press('Tab');
    await expect(map.locator('.is-faded')).not.toHaveCount(0);
    await page.context().close();
  });

  test('a pressed name opens the card in the right column, and four ways close it', async ({
    browser,
  }) => {
    const { page, map } = await openMap(browser, 1440);
    const polonius = person(map, 'Polonius');
    const card = cardOn(page);
    /** Presses the name with the keyboard and waits for the card. */
    const pick = async () => {
      await polonius.focus();
      await page.keyboard.press('Space');
      await expect(polonius).toHaveAttribute('aria-pressed', 'true');
      await expect(card.getByRole('heading', { name: 'Polonius' })).toBeVisible();
    };
    /** Everybody is back and the card is gone. */
    const expectAtRest = async () => {
      await expect(card).toHaveCount(0);
      await expect(polonius).toHaveAttribute('aria-pressed', 'false');
      await expect(map.locator('[data-category]')).toHaveCount(0);
    };
    await pick();
    await expect(card.getByRole('listitem')).toHaveCount(5);
    await expect(card.getByText('Hamlet killed Polonius', { exact: true })).toBeVisible();
    await expect(card.getByRole('link', { name: 'Open character' })).toHaveAttribute(
      'href',
      new RegExp(`^/s/${slug}/atlas/characters/`),
    );
    // The card stands in the right column, beside the map and above the story.
    const cardBox = await card.boundingBox();
    const mapBox = await map.boundingBox();
    expect(cardBox?.x ?? 0).toBeGreaterThan((mapBox?.x ?? 0) + (mapBox?.width ?? 0));
    await page.keyboard.press('Escape');
    await expectAtRest();
    await pick();
    await page.keyboard.press('Space');
    await expectAtRest();
    await pick();
    await card.getByRole('button', { name: 'Show everyone' }).click();
    await expectAtRest();
    // The card is gone, so the keyboard is back on the name.
    await expect(polonius).toBeFocused();
    await pick();
    await map.click({ position: { x: 3, y: 3 } });
    await expectAtRest();
    await page.context().close();
  });

  test('on a phone the card is a sheet at the bottom that never hides the name', async ({
    browser,
  }) => {
    const { page, map } = await openMap(browser, 390);
    for (const name of ['Marcellus', 'Hamlet', 'Osric', 'Claudius']) {
      await person(map, name).click();
      const card = cardOn(page);
      await expect(card.getByRole('heading', { name })).toBeVisible();
      await expect
        .poll(async () => {
          const cardBox = await card.boundingBox();
          const nameBox = await person(map, name).boundingBox();
          return (nameBox?.y ?? 0) + (nameBox?.height ?? 0) <= (cardBox?.y ?? 0);
        })
        .toBe(true);
      const box = await card.boundingBox();
      expect(Math.round((box?.y ?? 0) + (box?.height ?? 0))).toBe(900);
    }
    // Down at the list the map is gone from the screen, and the sheet with it.
    await page.evaluate(() => window.scrollTo(0, document.documentElement.scrollHeight));
    await expect(cardOn(page)).toHaveCount(0);
    await page.context().close();
  });

  test('a kind and a name are never picked together', async ({ browser }) => {
    const { page, map } = await openMap(browser, 1440);
    const love = page.getByRole('button', { name: 'Love', exact: true });
    await love.click();
    await expect(love).toHaveAttribute('aria-pressed', 'true');
    await expect(map.locator('[data-category]')).toHaveCount(1);
    await expect(person(map, 'Claudius')).toHaveClass(/is-faded/);
    await person(map, 'Claudius').click();
    await expect(love).toHaveAttribute('aria-pressed', 'false');
    await expect(cardOn(page)).toBeVisible();
    await love.click();
    await expect(cardOn(page)).toHaveCount(0);
    await love.click();
    await expect(map.locator('.is-faded')).toHaveCount(0);
    await page.context().close();
  });

  for (const theme of ['light', 'dark'] as const) {
    for (const width of [390, 1440]) {
      test(`with a person picked it passes axe at ${width} px, ${theme}`, async ({ browser }) => {
        const { page, map } = await openMap(browser, width, theme);
        await person(map, 'Polonius').click();
        await expect(cardOn(page)).toBeVisible();
        const { violations } = await new AxeBuilder({ page })
          .withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa'])
          .analyze();
        expect(violations).toEqual([]);
        await page.context().close();
      });
    }
  }
});

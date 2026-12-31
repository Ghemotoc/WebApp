/**
 * Tests for the links in the first HTML of a story page, a chapter page and the writing guides
 * (S1-E5-35, part 2): a crawler that runs no JavaScript finds what the screen links to, in the
 * page's language, and nothing a signed-out visitor may not see.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { startDataFor } from './start-data';
import { resetReadsAheadForTests } from './start-data-gate';

const host = {
  supabaseUrl: 'https://database.example',
  anonKey: 'public',
  cloudflareCountry: 'SE',
  signingSecret: 'test-secret',
};

/** A made-up classic of three chapters; the last one waits for its day. */
const classic = {
  slug: 'the-kite',
  title: 'The Kite',
  category_slug: 'fiction',
  tags: ['Sea', '17th century'],
  mature_gate: null,
  unavailable_here: false,
  app_only: false,
  writer: {
    handle: 'classics',
    display_name: 'Ada Invented',
    classic_author: { slug: 'ada-invented' },
  },
  chapters: [
    { code: 'aaaaaaaa', number: 1, title: 'The hill', status: 'published' },
    { code: 'bbbbbbbb', number: 2, title: '', status: 'published' },
    { code: 'cccccccc', number: 3, title: 'The string', status: 'scheduled' },
  ],
};

/** The same story by a member. */
const membersStory = {
  ...classic,
  writer: { handle: 'wren', display_name: 'Wren', classic_author: null },
};

/** Two areas with guides, one without, and a guide whose area isn't live. */
const guideRows = {
  guide_area: [
    { entry_key: 'home', content: { title: 'Writing guides', order: 0 } },
    { entry_key: 'start', content: { title: 'Start', order: 1 } },
    { entry_key: 'characters', content: { title: 'Characters', order: 2 } },
    { entry_key: 'empty', content: { title: 'Empty', order: 3 } },
  ],
  guide: [
    {
      entry_key: 'villains',
      show_from: '2020-01-01',
      content: { title: 'Villains', area: 'characters', order: 1, picks: ['guides_home'] },
    },
    {
      entry_key: 'first-line',
      show_from: '2020-01-01',
      content: { title: 'First line', area: 'start', order: 1, picks: [] },
    },
    {
      entry_key: 'second-line',
      show_from: '2020-01-01',
      content: { title: 'Second line', area: 'start', order: 2, picks: [] },
    },
    {
      entry_key: 'lost',
      show_from: '2020-01-01',
      content: { title: 'Lost', area: 'closed-area', order: 1, picks: ['guides_home'] },
    },
  ],
};

/** A database that answers each function with the given answer, and null for any other. */
function stubDatabase(answers: Record<string, unknown>) {
  vi.stubGlobal('fetch', async (address: string, options?: RequestInit) => {
    const name = address.split('/rpc/')[1] ?? '';
    if (name === 'guide_cards') return Response.json(guideRows.guide);
    if (name !== 'website_content') return Response.json(answers[name] ?? null);
    const { wanted_kind: kind } = JSON.parse(String(options?.body)) as { wanted_kind: string };
    return Response.json(guideRows[kind as keyof typeof guideRows]);
  });
}

/** The page's own links as a crawler finds them, the menus' left out. */
async function ownLinksOn(path: string): Promise<string[]> {
  const linksOf = async (address: string) => {
    const request = new Request(`https://site.example${address}`, {
      headers: { 'User-Agent': 'Mozilla/5.0 (compatible; Googlebot/2.1)' },
    });
    const built = new Response('<html><body></body></html>', {
      headers: { 'Content-Type': 'text/html' },
    });
    const page = await startDataFor(request, host).intoPage(Promise.resolve(built));
    return [...(await page.text()).matchAll(/<a href="([^"]+)">/g)].map((link) => link[1] ?? '');
  };
  // Contact us has the menus' links alone, in the same language.
  const language = /^\/[a-z]{2}\//.exec(path)?.[0].slice(0, 3) ?? '';
  const menus = new Set(await linksOf(`${language}/contact`));
  return (await linksOf(path)).filter((link) => !menus.has(link));
}

afterEach(() => {
  vi.unstubAllGlobals();
  resetReadsAheadForTests();
});

describe("a story page's links in the first HTML", () => {
  const works = { stories: [{ ...classic, slug: 'the-boat', title: 'The Boat' }] };

  it("lead to a classic's writer, its category, its tags and the writer's other works", async () => {
    stubDatabase({ get_story_page: classic, more_by_writer: works });
    expect(await ownLinksOn('/s/the-kite')).toEqual([
      '/authors/ada-invented',
      '/discover/c/fiction',
      '/discover/t/Sea',
      '/discover/t/17th%20century',
      '/s/the-boat',
    ]);
  });

  it("lead to a member's profile only when search engines may list it", async () => {
    const answers = { get_story_page: membersStory, more_by_writer: { stories: [] } };
    stubDatabase({ ...answers, profile_search_head: { indexable: true } });
    expect(await ownLinksOn('/s/the-kite')).toContain('/u/wren');
    stubDatabase({ ...answers, profile_search_head: { indexable: false } });
    expect(await ownLinksOn('/s/the-kite')).not.toContain('/u/wren');
    // No answer about the profile counts as no.
    stubDatabase(answers);
    expect(await ownLinksOn('/s/the-kite')).not.toContain('/u/wren');
  });

  it.each([
    ['a visitor may not see', null],
    ["that is hidden in the visitor's country", { ...classic, unavailable_here: true }],
    ['behind the mature gate', { ...classic, mature_gate: 'answer' }],
  ])('are none for a story %s', async (_which, story) => {
    stubDatabase({ get_story_page: story, more_by_writer: works });
    expect(await ownLinksOn('/s/the-kite')).toEqual([]);
    expect(await ownLinksOn('/s/the-kite/aaaaaaaa')).toEqual([]);
  });
});

describe("a chapter page's links in the first HTML", () => {
  it('lead to the story, its writer and the next chapter, never to one that waits', async () => {
    stubDatabase({ get_story_page: classic });
    expect(await ownLinksOn('/s/the-kite/aaaaaaaa')).toEqual([
      '/s/the-kite',
      '/authors/ada-invented',
      '/s/the-kite/bbbbbbbb',
    ]);
    expect(await ownLinksOn('/s/the-kite/bbbbbbbb')).not.toContain('/s/the-kite/cccccccc');
  });

  it("never lead to a member's next chapter", async () => {
    stubDatabase({ get_story_page: membersStory });
    expect(await ownLinksOn('/s/the-kite/aaaaaaaa')).toEqual(['/s/the-kite']);
  });
});

describe("the writing guides' links in the first HTML", () => {
  it('lead from the Guides home to the picked guides and to each area with guides', async () => {
    stubDatabase({});
    expect(await ownLinksOn('/guides')).toEqual([
      '/guides/characters/villains',
      '/guides/start',
      '/guides/characters',
    ]);
  });

  it('lead from an area to each of its guides, in the language of the page', async () => {
    stubDatabase({});
    expect(await ownLinksOn('/de/guides/start')).toEqual([
      '/de/guides/start/first-line',
      '/de/guides/start/second-line',
      '/de/guides/characters',
    ]);
  });

  it('are none on an address that is no area', async () => {
    stubDatabase({});
    expect(await ownLinksOn('/guides/nowhere')).toEqual([]);
  });
});

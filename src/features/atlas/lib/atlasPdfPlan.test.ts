/**
 * Tests for what goes into the Atlas PDF (story PREMIUM-3; board E43). The words are the keys
 * themselves, so each part can be checked by its heading key.
 */
import { describe, expect, it } from 'vitest';

import type { PlanWords } from '@/features/data-export/lib/planForWord';

import {
  atlasPdfFileName,
  atlasPdfPlan,
  type AtlasPdfBook,
  type AtlasPdfChoice,
} from './atlasPdfPlan';

const words: PlanWords = {
  atlas: (key) => key,
  own: (key) => key,
  chapterNumber: (position) => `Chapter ${position}`,
  formatDate: (isoDate) => isoDate.slice(0, 10),
  formatNumber: (count) => String(count),
};

const names = { title: 'Cărțile minei', writerName: 'Lia M.', emptyNote: 'plan.empty' };

/** A book with one public and one private character, a world entry and an idea. */
function book(id: string, title: string): AtlasPdfBook {
  return {
    id,
    slug: id,
    title,
    languageCode: 'ro',
    tables: {
      story_plans: [{ story_id: id, logline: 'Un cor sub pământ.', series_name: '' }],
      story_characters: [
        {
          id: `${id}-k1`,
          story_id: id,
          name: 'Mara Rus',
          role: 'protagonist',
          sheet: {},
          custom_values: {},
          is_private: false,
        },
        {
          id: `${id}-k2`,
          story_id: id,
          name: 'Secret',
          role: 'minor',
          sheet: {},
          custom_values: {},
          is_private: true,
        },
      ],
      story_character_relationships: [
        {
          id: `${id}-r1`,
          story_id: id,
          from_character_id: `${id}-k1`,
          to_character_id: `${id}-k2`,
          kind: 'friend',
          is_private: false,
        },
      ],
      story_bible_sections: [
        {
          id: `${id}-s1`,
          story_id: id,
          preset: 'places',
          name: '',
          position: 1,
          is_private: false,
        },
      ],
      story_bible_entries: [
        {
          id: `${id}-e1`,
          story_id: id,
          section_id: `${id}-s1`,
          title: 'Lacul sărat',
          tags: [],
          body: '',
          is_private: false,
        },
      ],
      story_ideas: [
        {
          id: `${id}-i1`,
          story_id: id,
          kind: 'idea',
          body: 'Tura de noapte',
          outcome: null,
          done_at: null,
          created_at: '2026-11-30T00:00:00Z',
        },
      ],
    },
  };
}

const everything: AtlasPdfChoice = {
  parts: ['cast', 'world', 'ideas', 'storyline', 'chapterPlans', 'marketing'],
  withPictures: true,
  withPrivate: true,
};

/** The headings of a plan's parts. */
function headings(choice: AtlasPdfChoice, books: AtlasPdfBook[]): string[] {
  return atlasPdfPlan(books, words, choice, names).parts.map((part) => part.heading);
}

describe('atlasPdfPlan', () => {
  it('only Cast gives the cover and the cast, nothing else', () => {
    expect(headings({ ...everything, parts: ['cast'] }, [book('b1', 'Corul')])).toEqual([
      'nav.glance',
      'characters.heading',
      'connections.heading',
    ]);
  });

  it('every part ticked keeps world and ideas too', () => {
    const found = headings(everything, [book('b1', 'Corul')]);
    expect(found).toContain('bible.heading');
    expect(found).toContain('ideas.heading');
  });

  it('Private notes off leaves out a private character and the relationship that names it', () => {
    const plan = atlasPdfPlan(
      [book('b1', 'Corul')],
      words,
      { ...everything, withPrivate: false },
      names,
    );
    const characters = plan.parts.find((part) => part.heading === 'characters.heading');
    expect(characters?.entries.map((entry) => entry.title)).toEqual(['Mara Rus']);
    expect(plan.parts.find((part) => part.heading === 'connections.heading')).toBeUndefined();
  });

  it('each character carries its face: the picture key and the initials', () => {
    const plan = atlasPdfPlan([book('b1', 'Corul')], words, everything, names);
    const characters = plan.parts.find((part) => part.heading === 'characters.heading');
    expect(characters?.entries[0]?.face).toEqual({ pictureKey: 'b1-k1', initials: 'MR' });
  });

  it('the whole series puts each book in order, each part headed with its book', () => {
    const found = headings({ ...everything, parts: ['ideas'] }, [
      book('b1', 'Corul'),
      book('b2', 'Lacul'),
    ]);
    expect(found).toEqual([
      'Corul: nav.glance',
      'Corul: ideas.heading',
      'Lacul: nav.glance',
      'Lacul: ideas.heading',
    ]);
  });

  it('prints a series character once, in the first book, and later books still name them', () => {
    // Book 2 uses book 1's Mara Rus (the same ID: a series character, PREMIUM-2b).
    const second = book('b2', 'Lacul');
    const secondCast = second.tables.story_characters as { id: string }[];
    const secondLinks = second.tables.story_character_relationships as {
      from_character_id: string;
    }[];
    secondCast[0] = { ...secondCast[0], id: 'b1-k1' } as { id: string };
    secondLinks[0] = { ...secondLinks[0], from_character_id: 'b1-k1' };
    // Words that keep their values, so the relationship's sentence shows whom it names.
    const wordsWithValues: PlanWords = {
      ...words,
      atlas: (key, values) => `${key} ${JSON.stringify(values ?? {})}`,
    };
    const plan = atlasPdfPlan([book('b1', 'Corul'), second], wordsWithValues, everything, names);
    const lacul = (heading: string) =>
      plan.parts.find((part) => part.heading.startsWith(`Lacul: ${heading}`));
    // Lacul lists only its own character; its relationship still names Mara Rus.
    expect(lacul('characters.heading')?.entries.map((entry) => entry.title)).toEqual(['Secret']);
    expect(lacul('connections.heading')?.entries[0]?.title).toContain('Mara Rus');
  });

  it('leaves the user ID out, because the file may go to an editor', () => {
    expect(atlasPdfPlan([book('b1', 'Corul')], words, everything, names).userId).toBe('');
  });
});

describe('atlasPdfFileName', () => {
  it('reads "<title> Atlas <date>.pdf" and keeps ș and ț', () => {
    expect(atlasPdfFileName('Cărțile minei', 'Atlas', '30 nov. 2026')).toBe(
      'Cărțile minei Atlas 30 nov. 2026.pdf',
    );
  });

  it('takes out the characters a file name can’t hold', () => {
    expect(atlasPdfFileName('Mină/Lac: "2"', 'Atlas', '30 Nov 2026')).toBe(
      'Mină Lac 2 Atlas 30 Nov 2026.pdf',
    );
  });

  it('cuts a very long title and keeps "Atlas" and the date whole', () => {
    // " Atlas 30 Nov 2026" takes 18 bytes, which leaves 182: 60 Chinese letters of 3 bytes.
    expect(atlasPdfFileName('書'.repeat(200), 'Atlas', '30 Nov 2026')).toBe(
      `${'書'.repeat(60)} Atlas 30 Nov 2026.pdf`,
    );
  });
});

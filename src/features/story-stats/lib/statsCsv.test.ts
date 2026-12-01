/**
 * Tests for the Story stats CSV (story PREMIUM-4; board D22): the same totals as the page, "fewer
 * than 5" in words, and no user ID.
 */
import { describe, expect, it } from 'vitest';

import type { StoryStats } from '../api/storyStats';

import { statsCsvText } from './statsCsv';

const total = (now: number | null) => ({ now, before: null, change: null });

const stats: StoryStats = {
  outcome: 'ok',
  deep: true,
  totals: {
    reads: total(40),
    finished: total(null),
    likes: total(6),
    comments: total(0),
    followers: total(0),
    shares: total(0),
    finishedPercent: null,
  },
  chapters: [
    {
      storyTitle: 'Corul, sărat',
      position: 1,
      title: 'Unu',
      reads: 40,
      likes: 6,
      comments: null,
      likesPer100: 15,
      commentsPer100: null,
    },
  ],
  readThrough: null,
  countries: [{ country: 'RO', reads: 12 }],
  editions: null,
  hours: null,
  sources: [{ source: 'discover', reads: 10 }],
  saves: null,
};

const words = {
  headings: ['Section', 'Item', 'Value'] as [string, string, string],
  fewerThanFive: 'fewer than 5',
  label: (key: string) => key,
};

describe('statsCsvText', () => {
  it('writes each total, with "fewer than 5" in words', () => {
    const lines = statsCsvText(stats, words).split('\r\n');
    expect(lines[0]).toBe('Section,Item,Value');
    expect(lines).toContain('section.totals,total.reads,40');
    expect(lines).toContain('section.totals,total.finished,fewer than 5');
  });

  it('quotes a story title with a comma', () => {
    expect(statsCsvText(stats, words)).toContain('"Corul, sărat · chapter.1 · total.likes",6');
  });

  it('adds the premium lists the writer has, and never a user ID', () => {
    const text = statsCsvText(stats, words);
    expect(text).toContain('section.countries,country.RO,12');
    expect(text).toContain('section.sources,source.discover,10');
    expect(text).not.toMatch(/[0-9a-f]{8}-[0-9a-f]{4}-/);
  });
});

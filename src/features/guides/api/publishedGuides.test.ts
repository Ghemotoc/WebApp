/**
 * Unit tests for reading live guides (story GUIDES-1): rows are parsed with the guide schema, and
 * a guide that doesn't fit is left out (and named) instead of breaking the list.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';
import { guidesFromRows } from './publishedGuides';

/** A guide as published_guides() returns it. */
const howToStart = {
  title: 'How to start a story',
  summary: 'Start when something changes, and end the first scene on a question.',
  area: 'start',
  level: 'first_steps',
  order: 1,
  minutes: 5,
  intro: 'A good opening makes one promise.',
  steps: [
    { heading: 'Start when something changes.', body: 'Begin on the day that is different.' },
  ],
  tryIt: { title: 'Your first 150 words', text: 'Write the first 150 words.', minutes: 10 },
  author: 'robert',
};

afterEach(() => {
  vi.restoreAllMocks();
});

describe('guidesFromRows', () => {
  it('turns a live guide into the app’s shape, with the optional parts filled in', () => {
    const guides = guidesFromRows([
      {
        entry_key: 'how-to-start-a-story',
        language_code: 'en',
        content: howToStart,
        updated_on: '2026-11-28',
      },
    ]);
    expect(guides).toHaveLength(1);
    expect(guides[0]?.key).toBe('how-to-start-a-story');
    expect(guides[0]?.updatedOn).toBe('2026-11-28');
    expect(guides[0]?.content.subtitle).toBe('');
    expect(guides[0]?.content.related).toEqual([]);
    expect(guides[0]?.content.picks).toEqual([]);
  });

  it('leaves out a guide that doesn’t fit, and names it, so the rest still show', () => {
    const warn = vi.spyOn(console, 'warn').mockImplementation(() => undefined);
    const guides = guidesFromRows([
      {
        entry_key: 'broken',
        language_code: 'en',
        content: { title: 'Only a title' },
        updated_on: '2026-11-28',
      },
      {
        entry_key: 'how-to-start-a-story',
        language_code: 'en',
        content: howToStart,
        updated_on: '2026-11-28',
      },
    ]);
    expect(guides.map((guide) => guide.key)).toEqual(['how-to-start-a-story']);
    expect(warn).toHaveBeenCalledWith(expect.stringContaining('"broken"'));
  });
});

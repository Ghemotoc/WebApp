/**
 * Tests for the story page's two lines of facts (S1-E20-02, board R4-SmallNumbers; S1-E20-13,
 * board R8-StoryPage): a reader never sees a zero, and the writer sees the exact totals.
 *
 * Who runs it: `npm test`. What it calls: StoryFactsLine.
 */
import { screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { StoryPageData } from '../api/storyPage';

import { StoryFactsLine } from './StoryFactsLine';

const missing = vi.hoisted(() => ({ parts: [] as string[] }));
vi.mock('../hooks/useMissingParts', () => ({ useMissingParts: () => missing.parts }));

/** One published chapter with its words. */
function chapter(words: number) {
  return { status: 'published', wordCount: words, publishedAt: null };
}

/**
 * A play of two chapters that nobody has read yet.
 *
 * @param changes - what a test needs different
 * @returns the story page's data, with only what these two parts read
 */
function storyWith(changes: object = {}): StoryPageData {
  return {
    id: '00000000-0000-4000-9000-000000000001',
    slug: 'the-north-window',
    title: 'The North Window',
    languageCode: 'en',
    categorySlug: 'plays',
    completionStatus: 'ongoing',
    lastChapterPublishedAt: null,
    isOwner: false,
    isPublic: true,
    chapters: [chapter(1200), chapter(800)],
    labels: {
      rating: 'all_ages',
      isFanFiction: false,
      isParody: false,
      aiUndisclosedLabelled: false,
    },
    stats: { reads: 0, likes: 0, comments: 0, libraries: 0 },
    writer: { displayName: 'inkwolf', handle: 'inkwolf', bio: '', classicAuthor: null },
    ...changes,
  } as unknown as StoryPageData;
}

/** Draws one part of the page in English. */
function draw(part: React.ReactElement) {
  renderWithProviders(<MemoryRouter>{part}</MemoryRouter>, 'en');
}

/**
 * The words of each fact in one of the two lines, in order, without the rating's "i".
 *
 * @param name - the line's name for a screen reader
 * @returns the words
 */
function factsIn(name: 'About this story' | 'Story numbers'): string[] {
  return within(screen.getByRole('list', { name }))
    .getAllByRole('listitem')
    .map((item) => item.firstChild?.textContent ?? '');
}

/** Three Fridays in a row, at noon in Romania. */
const fridays = ['2026-12-04', '2026-12-11', '2026-12-18'].map((day) => ({
  ...chapter(1000),
  publishedAt: `${day}T10:00:00Z`,
}));

describe('the two lines of facts under the writer', () => {
  it('say what the story is, then how long it is and how many found it', () => {
    draw(
      <StoryFactsLine
        story={storyWith({ stats: { reads: 9, likes: 2, comments: 0, libraries: 1021 } })}
      />,
    );
    expect(factsIn('About this story')).toEqual(['Plays', 'Ongoing', 'Everyone']);
    expect(factsIn('Story numbers')).toEqual([
      '2 chapters',
      '2,000 words',
      '9 reads',
      '2 likes',
      'In 1,021 libraries',
    ]);
  });

  it('name the weekday the chapters come out on', () => {
    draw(<StoryFactsLine story={storyWith({ chapters: fridays })} />);
    expect(factsIn('About this story')).toEqual([
      'Plays',
      'Ongoing',
      'Updates on Fridays',
      'Everyone',
    ]);
  });

  it('say when the last chapter came out where no weekday repeats', () => {
    draw(<StoryFactsLine story={storyWith({ lastChapterPublishedAt: '2026-12-18T10:00:00Z' })} />);
    expect(factsIn('About this story')[2]).toMatch(/^Updated .*18/);
  });

  it('say "1 library" for one reader', () => {
    draw(
      <StoryFactsLine
        story={storyWith({ stats: { reads: 0, likes: 0, comments: 0, libraries: 1 } })}
      />,
    );
    expect(factsIn('Story numbers')).toContain('In 1 library');
  });

  it('leave out every count that is zero, and the whole second line with no count', () => {
    draw(<StoryFactsLine story={storyWith({ chapters: [] })} />);
    expect(factsIn('About this story')).toEqual(['Plays', 'Ongoing', 'Everyone']);
    expect(screen.queryByRole('list', { name: 'Story numbers' })).not.toBeInTheDocument();
  });

  it('show the writer the exact reads and likes, zero included', () => {
    draw(<StoryFactsLine story={storyWith({ isOwner: true })} />);
    expect(factsIn('Story numbers')).toEqual(['2 chapters', '2,000 words', '0 reads', '0 likes']);
  });

  it('count poems in a poetry story', () => {
    draw(<StoryFactsLine story={storyWith({ categorySlug: 'poetry' })} />);
    expect(factsIn('Story numbers')).toContain('2 poems');
  });

  it('count the parts of a classic that is not whole, and give it no update day', () => {
    missing.parts = ['three'];
    const classicAuthor = { sourceTitle: 'Hamlet', sourceUrl: '', anthemKind: null };
    draw(
      <StoryFactsLine
        story={storyWith({
          lastChapterPublishedAt: '2026-12-18T10:00:00Z',
          writer: { displayName: 'A', handle: 'a', classicAuthor },
        })}
      />,
    );
    missing.parts = [];
    expect(factsIn('About this story')).toEqual(['Plays', 'Classic', 'Everyone']);
    expect(factsIn('Story numbers')[0]).toBe('2 of 3 parts');
  });
});

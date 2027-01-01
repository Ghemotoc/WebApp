/**
 * Tests for the story page's line of facts and its numbers (S1-E20-02, board R4-SmallNumbers):
 * a reader never sees a zero, and the writer sees the exact totals.
 *
 * Who runs it: `npm test`. What it calls: StoryFactsLine and StoryAtGlance.
 */
import { screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { StoryPageData } from '../api/storyPage';

import { StoryAtGlance } from './StoryAtGlance';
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

/** The words of each fact, in order, without the rating's "i". */
function facts(): string[] {
  const list = screen.getByRole('list', { name: 'About this story' });
  return within(list)
    .getAllByRole('listitem')
    .map((item) => item.firstChild?.textContent ?? '');
}

describe('the line of facts under the writer', () => {
  it('says what the story is, how long it is and who keeps it', () => {
    draw(
      <StoryFactsLine
        story={storyWith({ stats: { reads: 9, likes: 2, comments: 0, libraries: 1021 } })}
      />,
    );
    expect(facts()).toEqual([
      'Plays',
      'Ongoing',
      '2 chapters',
      '2,000 words',
      'Everyone',
      'In 1,021 libraries',
    ]);
  });

  it('says "1 library" for one reader and nothing for none', () => {
    draw(
      <StoryFactsLine
        story={storyWith({ stats: { reads: 0, likes: 0, comments: 0, libraries: 1 } })}
      />,
    );
    expect(facts()).toContain('In 1 library');
  });

  it('leaves out every count that is zero', () => {
    draw(<StoryFactsLine story={storyWith({ chapters: [] })} />);
    expect(facts()).toEqual(['Plays', 'Ongoing', 'Everyone']);
  });

  it('counts poems in a poetry story', () => {
    draw(<StoryFactsLine story={storyWith({ categorySlug: 'poetry' })} />);
    expect(facts()).toContain('2 poems');
  });

  it('counts the parts of a classic that is not whole', () => {
    missing.parts = ['three'];
    const classicAuthor = { sourceTitle: 'Hamlet', sourceUrl: '', anthemKind: null };
    draw(
      <StoryFactsLine
        story={storyWith({ writer: { displayName: 'A', handle: 'a', classicAuthor } })}
      />,
    );
    missing.parts = [];
    expect(facts().slice(1, 3)).toEqual(['Classic', '2 of 3 parts']);
  });
});

describe('the numbers under the cover', () => {
  it('are not drawn for a reader while they are zero', () => {
    draw(<StoryAtGlance story={storyWith()} />);
    expect(screen.queryByRole('group', { name: 'Story numbers' })).not.toBeInTheDocument();
  });

  it('show a reader only the totals that exist', () => {
    draw(
      <StoryAtGlance
        story={storyWith({ stats: { reads: 1, likes: 0, comments: 0, libraries: 0 } })}
      />,
    );
    expect(screen.getByText('Reads')).toBeInTheDocument();
    expect(screen.queryByText('Likes')).not.toBeInTheDocument();
  });

  it('show the writer the exact totals, zero included', () => {
    draw(<StoryAtGlance story={storyWith({ isOwner: true })} />);
    expect(screen.getByText('Reads').nextSibling).toHaveTextContent('0');
    expect(screen.getByText('Likes').nextSibling).toHaveTextContent('0');
  });
});

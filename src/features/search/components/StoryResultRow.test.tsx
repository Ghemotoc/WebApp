/**
 * Unit tests for one story row in the search results (user story 1.8; board A08 of the website new
 * look, NEWLOOK-4c: "inkwolf · Mystery · 18k reads · 15 chapters", then "Completed today"): the
 * reads join the pen name and the chapters, the state line says when the story last changed, a
 * list without reads leaves them out and the searched word is marked.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import type { DrawnCoverChoice } from '@/components/covers/coverDesigns';
import type { ListedStory } from '@/features/discovery/api/storyLists';
import { renderWithProviders } from '@/test/renderWithProviders';

import { StoryResultRow } from './StoryResultRow';

/** A story as a search gives it, read 18,200 times, its last chapter out yesterday. */
const story: ListedStory = {
  id: 'story-1',
  slug: 'the-salt-mine-choir',
  title: 'The Salt Mine Choir',
  blurb: 'A choir rehearses in an old salt mine.',
  writer: { handle: 'inkwolf', displayName: 'inkwolf', rank: null },
  categorySlug: 'fantasy',
  languageCode: 'en',
  completionStatus: 'completed',
  rating: 'all_ages',
  coverKind: 'automatic',
  drawnCover: null,
  chapterCount: 15,
  lastChapterPublishedAt: new Date(Date.now() - 26 * 60 * 60 * 1000).toISOString(),
  reads: 18200,
  appOnly: false,
  languages: [],
  translatorName: null,
};

/** Any automatic cover; the row's words don't depend on it. */
const cover: DrawnCoverChoice = { design: 'waves', background: 'violet', accent: 'gold' };

/**
 * Draws one row in its list.
 *
 * @param shown - the story to draw
 */
function drawRow(shown: ListedStory) {
  renderWithProviders(
    <MemoryRouter>
      <ul>
        <StoryResultRow story={shown} cover={cover} term="salt" />
      </ul>
    </MemoryRouter>,
    'en',
  );
}

/** A moment some days before now, as the database gives it. */
function daysAgo(days: number): string {
  return new Date(Date.now() - days * 24 * 60 * 60 * 1000 - 60 * 60 * 1000).toISOString();
}

describe('StoryResultRow', () => {
  it('shows the reads and the chapters, and when a completed story last changed', () => {
    drawRow(story);
    expect(screen.getByText('18K reads')).toBeInTheDocument();
    expect(screen.getByText('15 chapters')).toBeInTheDocument();
    expect(screen.getByText('Completed yesterday')).toBeInTheDocument();
  });

  it('says Ongoing for a story with a chapter this week, and Updated after that', () => {
    drawRow({ ...story, completionStatus: 'ongoing', lastChapterPublishedAt: daysAgo(2) });
    expect(screen.getByText('Ongoing')).toBeInTheDocument();
    drawRow({ ...story, completionStatus: 'ongoing', lastChapterPublishedAt: daysAgo(10) });
    expect(screen.getByText('Updated last week')).toBeInTheDocument();
  });

  it('leaves the reads out on a list that doesn’t give them', () => {
    drawRow({ ...story, reads: null, lastChapterPublishedAt: null });
    expect(screen.queryByText(/reads?$/)).not.toBeInTheDocument();
    expect(screen.getByText('Completed')).toBeInTheDocument();
  });

  it('marks the searched word in the title and the blurb', () => {
    drawRow(story);
    const marks = document.querySelectorAll('mark');
    expect(Array.from(marks, (mark) => mark.textContent)).toEqual(['Salt', 'salt']);
  });

  it('links a classic writer’s name to their page, and nobody else’s name (S1-E5-17)', () => {
    drawRow({ ...story, classicAuthorSlug: 'ion-creanga' });
    expect(screen.getByRole('link', { name: 'inkwolf' })).toHaveAttribute(
      'href',
      '/authors/ion-creanga',
    );
    expect(screen.getByRole('link', { name: /Salt/ })).toHaveAttribute(
      'href',
      '/s/the-salt-mine-choir',
    );
    drawRow(story);
    expect(screen.getAllByRole('link', { name: 'inkwolf' })).toHaveLength(1);
  });
});

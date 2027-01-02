/**
 * Tests that a classic's page names its source and license once (S1-E5-44): in the
 * box of facts (S1-E20-13), and not again in the line of facts.
 *
 * Who runs it: `npm test`. What it calls: StoryFactsLine and StoryLabels.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { StoryPageData } from '../api/storyPage';

import { StoryLabels } from './StoryLabels';
import { StoryFactsLine } from './StoryFactsLine';

/** What a test changes: where the text came from and on what ground it may be shown. */
interface ClassicFacts {
  sourceUrl: string;
  isOriginal?: boolean;
  rights?: 'public_domain' | 'signed_licence' | 'open_licence' | null;
}

/**
 * A classic in two languages, with only the facts these two parts of the page read.
 *
 * @param facts - the source and the rights
 * @returns the story page's data
 */
function classicWith({ sourceUrl, isOriginal = true, rights = null }: ClassicFacts): StoryPageData {
  return {
    id: '00000000-0000-4000-9000-000000000001',
    slug: 'hamlet',
    title: 'Hamlet',
    languageCode: 'en',
    categorySlug: 'plays',
    completionStatus: 'completed',
    lastChapterPublishedAt: '2026-11-01T10:00:00Z',
    isOwner: false,
    isPublic: true,
    chapters: [],
    tags: [],
    commentsEnabled: true,
    commentsPausedUntil: null,
    labels: { rating: 'all_ages', contentNote: '' },
    stats: { reads: 0, likes: 0, comments: 0, libraries: 0 },
    writer: {
      displayName: 'William Shakespeare',
      handle: 'classics',
      bio: '',
      classicAuthor: {
        sourceTitle: 'Hamlet',
        sourceUrl,
        translatorName: null,
        firstPublishedYear: null,
      },
    },
    editions: [
      { slug: 'hamlet', languageCode: 'en', isOriginal: true, isCurrent: true },
      { slug: 'hamlet-de', languageCode: 'de', isOriginal: false, isCurrent: false },
    ],
    edition: {
      isClassic: true,
      isOriginal,
      originalLanguage: 'en',
      translatorName: null,
      translationRights: rights,
      translationLicence: null,
    },
  } as unknown as StoryPageData;
}

/** Draws one part of the page in English. */
function draw(part: React.ReactElement) {
  renderWithProviders(<MemoryRouter>{part}</MemoryRouter>, 'en');
}

const standardEbooks = 'https://standardebooks.org/ebooks/william-shakespeare/hamlet';
const wikisource = 'https://en.wikisource.org/wiki/Hamlet';

describe('a classic’s source and license', () => {
  it('are not in the line of facts, because the box of facts has them', () => {
    const story = classicWith({ sourceUrl: standardEbooks });
    draw(<StoryFactsLine story={{ ...story, stats: { ...story.stats, reads: 3 } }} />);
    expect(screen.getByText('3 reads')).toBeInTheDocument();
    expect(screen.queryByText('Source')).not.toBeInTheDocument();
    expect(screen.queryByText('Standard Ebooks')).not.toBeInTheDocument();
  });

  it('are not repeated as "Public domain" beside a license that already says it', () => {
    draw(<StoryLabels story={classicWith({ sourceUrl: standardEbooks })} />);
    expect(screen.getByText('About this edition')).toBeInTheDocument();
    expect(screen.queryByText('Rights')).not.toBeInTheDocument();
  });

  it('are not repeated for a translation under an open license, which has its own row', () => {
    const story = classicWith({ sourceUrl: wikisource, isOriginal: false, rights: 'open_licence' });
    draw(<StoryLabels story={story} />);
    expect(screen.queryByText('Rights')).not.toBeInTheDocument();
  });

  it('keep the "Rights" row where it says something the license doesn’t', () => {
    draw(<StoryLabels story={classicWith({ sourceUrl: wikisource })} />);
    expect(screen.getByText('Rights')).toBeInTheDocument();
    expect(screen.getByText('Public domain')).toBeInTheDocument();
  });

  it('keep the "Rights" row of a translation used with a signed agreement', () => {
    const story = classicWith({
      sourceUrl: standardEbooks,
      isOriginal: false,
      rights: 'signed_licence',
    });
    draw(<StoryLabels story={story} />);
    expect(screen.getByText('Licensed translation')).toBeInTheDocument();
  });
});

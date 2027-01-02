/**
 * The box of facts on the story page (S1-E20-13): a row shows only when it says something, and each
 * fact stands once. The Comments row (S1-E3-05; bundle CALM-8) is there only while comments are off
 * or paused, until when in the reader's own local time (CALM-8b).
 *
 * Who runs it: `npm test`. What it calls: StoryLabels.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import type { SupportedLanguage } from '@/lib/i18n';
import { renderWithProviders } from '@/test/renderWithProviders';
import { inTimeZone, pinViewerTimeZone } from '@/test/viewerTimeZone';

import type { StoryEdition } from '../api/editions';
import type { StoryPageData } from '../api/storyPage';

import { StoryLabels } from './StoryLabels';

/**
 * A published story in one language, with comments on and no pause unless a test says otherwise.
 *
 * @param changes - what the test changes
 * @returns the story page's data
 */
function storyWith(changes: Partial<StoryPageData>): StoryPageData {
  return {
    id: '00000000-0000-4000-9000-000000000001',
    slug: 'statia-meteo-seed01',
    title: 'Stația meteo',
    blurb: 'O bunică notează vremea.',
    languageCode: 'ro',
    categorySlug: 'literary',
    tags: [],
    completionStatus: 'ongoing',
    lastChapterNumber: null,
    nextChapter: null,
    commentsEnabled: true,
    commentsPausedUntil: null,
    coverKind: 'automatic',
    drawnCover: null,
    writer: { displayName: 'Ana', handle: 'ana', bio: '', classicAuthor: null },
    firstPublishedAt: '2026-11-01T10:00:00Z',
    lastChapterPublishedAt: '2026-11-01T10:00:00Z',
    isOwner: false,
    isPublic: true,
    appOnly: false,
    unavailableHere: false,
    chapters: [],
    editions: [],
    edition: null,
    stats: { reads: 0, likes: 0, comments: 0, libraries: 0 },
    labels: {
      rating: 'all_ages',
      isFanFiction: false,
      isParody: false,
      dealsWithAbuseOrCoercion: false,
      contentNote: '',
      aiDisclosure: 'no_ai',
      aiUndisclosedLabelled: false,
      matureContent: false,
    },
    matureGate: null,
    ...changes,
  };
}

/**
 * Draws the labels and reads the Comments row's value.
 *
 * @param story - the story page's data
 * @param language - the interface language
 * @returns the row's value as text, or null without the row
 */
function commentsRowOf(story: StoryPageData, language: SupportedLanguage) {
  renderWithProviders(
    <MemoryRouter>
      <StoryLabels story={story} />
    </MemoryRouter>,
    language,
  );
  const label = screen.queryByText(language === 'en' ? 'Comments' : 'Comentarii');
  return label?.nextElementSibling?.textContent ?? null;
}

describe('StoryLabels, the Comments row', () => {
  // A reader in Stockholm, an hour behind Romania in November.
  pinViewerTimeZone('Europe/Stockholm');

  beforeEach(() => {
    vi.useFakeTimers({ toFake: ['Date'] });
    // Friday 20 November 2026, 17:40 in Stockholm.
    vi.setSystemTime(new Date('2026-11-20T16:40:00Z'));
  });
  afterEach(() => vi.useRealTimers());

  it('is left out while comments are open', () => {
    expect(commentsRowOf(storyWith({}), 'en')).toBeNull();
  });

  it('says Off when the writer turned comments off', () => {
    expect(commentsRowOf(storyWith({ commentsEnabled: false }), 'en')).toBe('Off');
  });

  it("says until when new comments are paused, in the reader's own time", () => {
    const story = storyWith({ commentsPausedUntil: '2026-11-21T16:40:00Z' });
    expect(commentsRowOf(story, 'en')).toBe('Paused until Saturday 21 November, 17:40');
  });

  it('gives a reader in New York the time on their own clock', () => {
    const story = storyWith({ commentsPausedUntil: '2026-11-21T16:40:00Z' });
    inTimeZone('America/New_York', () => {
      expect(commentsRowOf(story, 'en')).toBe('Paused until Saturday 21 November, 11:40');
    });
  });

  it('says it in Romanian with the date written the Romanian way', () => {
    const story = storyWith({ commentsPausedUntil: '2026-11-21T16:40:00Z' });
    expect(commentsRowOf(story, 'ro')).toBe('Oprite până sâmbătă, 21 noiembrie, 17:40');
  });

  it('goes away once the pause has ended, even before the page is read again', () => {
    const story = storyWith({ commentsPausedUntil: '2026-11-20T16:39:00Z' });
    expect(commentsRowOf(story, 'en')).toBeNull();
  });
});

/** A classic's author, as the story page receives it. */
const CLASSIC_AUTHOR = {
  name: 'Ion Creangă',
  diedYear: 1889,
  sourceTitle: null,
  sourceUrl: null,
  translatorName: null,
  firstPublishedYear: 1881,
  anthemKind: null,
  anthemFlag: null,
};

/** Draws the box in English. */
function draw(story: StoryPageData) {
  renderWithProviders(
    <MemoryRouter>
      <StoryLabels story={story} />
    </MemoryRouter>,
    'en',
  );
}

/** The labels of the rows, in order. */
function rowLabels(): (string | null)[] {
  return screen.getAllByRole('term').map((term) => term.textContent);
}

describe('StoryLabels, a member’s story', () => {
  it('shows only the rows that say something', () => {
    draw(storyWith({}));
    expect(screen.getByRole('region', { name: 'About this story' })).toBeInTheDocument();
    expect(rowLabels()).toEqual(['Rating', 'Language', 'AI use', 'First published']);
  });

  it('adds Fan fiction, Parody and the app only when they are true', () => {
    const { labels } = storyWith({});
    draw(storyWith({ appOnly: true, labels: { ...labels, isFanFiction: true, isParody: true } }));
    expect(rowLabels()).toEqual([
      'Rating',
      'Language',
      'Fan fiction',
      'Parody',
      'AI use',
      'Where to read',
      'First published',
    ]);
  });

  it('shows the writer’s content note in the same box', () => {
    const { labels } = storyWith({});
    draw(storyWith({ labels: { ...labels, contentNote: 'A storm at sea.' } }));
    const box = screen.getByRole('region', { name: 'About this story' });
    expect(box).toHaveTextContent('A storm at sea.');
  });
});

/** A classic by Ion Creangă, changed as a test needs. */
function classicWith(changes: Partial<StoryPageData>): StoryPageData {
  return storyWith({
    writer: {
      displayName: 'Ion Creangă',
      handle: 'classics',
      bio: '',
      classicAuthor: CLASSIC_AUTHOR,
    },
    ...changes,
  });
}

describe('StoryLabels, a classic', () => {
  it('is About this work, without the rows only a writer chooses', () => {
    draw(classicWith({}));
    expect(screen.getByRole('heading', { name: 'About this work' })).toBeInTheDocument();
    expect(rowLabels()).toEqual(['Rating', 'Language', 'First published', 'Source']);
  });

  it('is About this edition in several languages, and names the translator once', () => {
    draw(
      classicWith({
        languageCode: 'en',
        writer: {
          displayName: 'Ion Creangă',
          handle: 'classics',
          bio: '',
          classicAuthor: { ...CLASSIC_AUTHOR, translatorName: 'Ana Vlad' },
        },
        editions: [
          edition({ languageCode: 'ro', isOriginal: true }),
          edition({ languageCode: 'en', isCurrent: true, translatorName: 'Ana Vlad' }),
        ],
        edition: {
          originalLanguage: 'ro',
          isOriginal: false,
          chaptersHere: 1,
          chaptersInStory: 1,
          translatorName: 'Ana Vlad',
          isClassic: true,
          translationRights: 'made_for_platform',
        },
      }),
    );
    expect(screen.getByRole('heading', { name: 'About this edition' })).toBeInTheDocument();
    expect(rowLabels()).toEqual([
      'Rating',
      'Language',
      'First published',
      'Original language',
      'Translator',
      'Rights',
      'Source',
    ]);
  });
});

/** One language of a story, changed as a test needs. */
function edition(changes: Partial<StoryEdition>): StoryEdition {
  return {
    languageCode: 'en',
    slug: `edition-${changes.languageCode ?? 'en'}`,
    title: 'Memories',
    isOriginal: false,
    translatorName: null,
    isCurrent: false,
    chapterCode: null,
    ...changes,
  };
}

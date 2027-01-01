/**
 * The chapter reader's ad slot (story S1-E4-01b; S1-E4-01 criterion: "the banner slot sits only
 * below the chapter text, never inside it"; S1-E12-01, filled by page_ads() since SPONSORS-a1),
 * the work's credit under the title and in the browser tab (FOOTER-SEO-1), and the chapter's words in the bar and the next chapter's at the end
 * (V85, Robert, 12 Dec 2026; boards B04 and B05).
 */
import { screen } from '@testing-library/react';
import { MemoryRouter, Route, Routes } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { PageAdSlot } from '@/schemas/ads';
import { renderWithProviders } from '@/test/renderWithProviders';

import type { ReaderChapter } from '../api/chapter';
import type { StoryPageChapter, StoryPageData } from '../api/storyPage';

import { ChapterReaderPage } from './ChapterReaderPage';

/** A published chapter with two paragraphs. */
const publishedChapter: ReaderChapter = {
  story: {
    slug: 'statia-meteo',
    title: 'Stația meteo',
    languageCode: 'ro',
    writer: { displayName: 'Lia Scrie', handle: 'lia' },
    isClassic: false,
  },
  id: '7d1c5e4a-0000-4000-a000-000000000001',
  code: 'abcdefgh',
  title: 'Caietele bunicii',
  number: 1,
  total: 2,
  lastChapterNumber: 2,
  kind: 'chapter',
  kindNumber: 1,
  lastKindNumber: 2,
  nextKind: 'chapter',
  nextKindNumber: 2,
  nextChapter: null,
  previousCode: null,
  nextCode: 'ijklmnop',
  publishedAt: '2026-10-09T09:00:00Z',
  editedAt: null,
  minutesToRead: 3,
  isOwner: false,
  needsSignIn: false,
  isTeaser: false,
  appOnly: false,
  adultGate: null,
  matureGate: null,
  isPoem: false,
  layout: 'prose',
  playCast: [],
  isCentredPoem: false,
  hasLineNumbers: false,
  textContinues: false,
  body: 'Primul paragraf.\n\nAl doilea paragraf.',
  pictures: {},
  embeds: {},
  editions: [],
  edition: null,
  missingTranslation: null,
};

/** The chapter useChapter() answers in each test. */
let chapter: ReaderChapter = publishedChapter;

/** Chapter 5 of an English edition that stops at chapter 4 (TRANSLATE-1b; board TrMissing). */
const untranslatedChapter: ReaderChapter = {
  ...publishedChapter,
  story: { ...publishedChapter.story, slug: 'the-weather-station', languageCode: 'en' },
  id: '',
  code: 'rofive55',
  title: 'Furtuna',
  number: 5,
  total: 6,
  lastChapterNumber: 6,
  kindNumber: 5,
  lastKindNumber: 6,
  previousCode: 'enfour44',
  nextCode: null,
  body: '',
  editions: [
    {
      languageCode: 'ro',
      slug: 'statia-meteo',
      title: 'Stația meteo',
      isOriginal: true,
      translatorName: null,
      isCurrent: false,
      chapterCode: 'rofive55',
    },
    {
      languageCode: 'en',
      slug: 'the-weather-station',
      title: 'The Weather Station',
      isOriginal: false,
      translatorName: null,
      isCurrent: true,
      chapterCode: null,
    },
  ],
  missingTranslation: {
    original: { slug: 'statia-meteo', languageCode: 'ro', code: 'rofive55', title: 'Furtuna' },
    translatedThrough: 4,
    translatorName: null,
    previousNumber: 4,
  },
};

/** What page_ads() answers for the chapter page in each test. */
let slots: PageAdSlot[] = [];
/** What get_story_page() answers in each test: nothing (still loading) unless a test sets it. */
let storyPage: StoryPageData | null = null;
vi.mock('../hooks/useStoryPage', () => ({
  useStoryPage: () => ({ story: storyPage, isLoaded: storyPage !== null, loadFailed: false }),
}));
vi.mock('../hooks/useChapter', () => ({
  useChapter: () => ({ chapter, isLoaded: true, loadFailed: false }),
}));
vi.mock('@/features/ads/hooks/usePageAds', () => ({
  usePageAds: () => ({ isPending: false, data: slots }),
}));
// This test is about where the slot sits when ads are on, so the pause (ADS-PAUSE) is off here;
// PageAdSlot.test.tsx proves the paused slot draws nothing.
vi.mock('@/features/ads/hooks/useAdsPaused', () => ({ useAdsPaused: () => false }));
vi.mock('../hooks/useRecordRead', () => ({ useRecordRead: () => undefined }));
// The Like button and the comments read the database; this test is about the banner slot only.
vi.mock('./LikeButton', () => ({ LikeButton: () => null }));
vi.mock('./ChapterComments', () => ({ ChapterComments: () => null }));

/** Draws the reader at a chapter's address, in English. */
function renderReader() {
  return renderWithProviders(
    <MemoryRouter initialEntries={['/s/statia-meteo/abcdefgh']}>
      <Routes>
        <Route path="/s/:storySlug/:chapterCode" element={<ChapterReaderPage />} />
      </Routes>
    </MemoryRouter>,
    'en',
  );
}

describe('the chapter reader’s ad slot', () => {
  beforeEach(() => {
    slots = [];
    chapter = publishedChapter;
  });

  it('shows nothing at all where the page has no ad (a class-only story)', () => {
    const { container } = renderReader();
    expect(screen.getByText('Primul paragraf.')).toBeInTheDocument();
    expect(container.querySelector('[data-ad]')).toBeNull();
  });

  it('puts a banner below the chapter, after its text, never inside it', async () => {
    slots = [
      {
        slot_key: 'chapter_end',
        position: 1,
        format: 'wide',
        matched: { language: 'ro' },
        ad: {
          key: 'house:write',
          label: 'house',
          kind: 'write',
          page_slug: null,
          title_ro: null,
          title_en: null,
        },
      },
    ];
    const { container } = renderReader();
    // The parts under the paper draw one frame after the text (useAfterFirstPaint).
    await screen.findByRole('link', { name: 'Start writing' });
    const slot = container.querySelector('[data-ad="wide"]');
    const text = container.querySelector('.tmc-chapter-text');
    const article = container.querySelector('article');
    if (slot === null || text === null || article === null) throw new Error('missing part');
    // Outside the article (so outside the text), and after it in the page's order.
    expect(article.contains(slot)).toBe(false);
    expect(text.contains(slot)).toBe(false);
    expect(article.compareDocumentPosition(slot) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
    // Our own ad has no small label above its heading (S1-E20-21).
    expect(screen.queryByText('Ad', { exact: true })).toBeNull();
    expect(screen.getByRole('link', { name: 'Start writing' })).toHaveAttribute(
      'href',
      '/write/new',
    );
  });
});

describe('a chapter that isn’t in the chosen language yet', () => {
  beforeEach(() => {
    slots = [];
    chapter = untranslatedChapter;
  });

  it('says so, and offers the original and the last translated chapter', async () => {
    const { container } = renderReader();
    // The notice is fetched when needed, so it arrives a moment after the page.
    expect(
      await screen.findByRole('heading', { level: 1, name: 'This chapter isn’t in English yet' }),
    ).toBeInTheDocument();
    expect(screen.getByText(/Lia Scrie has translated chapters 1 to 4\./)).toBeInTheDocument();
    expect(screen.getByRole('link', { name: 'Read chapter 5 in Română' })).toHaveAttribute(
      'href',
      '/s/statia-meteo/rofive55',
    );
    expect(screen.getByRole('link', { name: 'Back to chapter 4' })).toHaveAttribute(
      'href',
      '/s/the-weather-station/enfour44',
    );
    // Board B08 (NEWLOOK-5b): the line under the heading names the chapter, and the reader's bar says the
    // chapter isn't in this language yet, with no language switch and no Report.
    expect(container.querySelector('.eyebrow')).toBeNull();
    expect(container.querySelector('h1 + p')?.textContent).toContain('Chapter 5');
    expect(screen.getByTestId('chapter-bar-meta')).toHaveTextContent('not in English yet');
    expect(screen.queryByRole('button', { name: /Read in/ })).toBeNull();
    expect(screen.queryByRole('button', { name: /^Report/ })).toBeNull();
    // No chapter text on a page with nothing to read.
    expect(container.querySelector('.tmc-chapter-text')).toBeNull();
  });
});

describe('the line under the title (board B02, NEWLOOK-5b; Q10; AUDIT-4)', () => {
  beforeEach(() => {
    slots = [];
  });

  it('names the work and its writer, who links to the profile, and leaves the minutes to the bar', () => {
    chapter = publishedChapter;
    renderReader();
    expect(document.querySelector('#chapter-title + p')?.textContent).toBe(
      'Stația meteo by Lia Scrie',
    );
    expect(screen.getByRole('link', { name: 'Lia Scrie' })).toHaveAttribute('href', '/u/lia');
    expect(document.title).toBe('Caietele bunicii · Stația meteo by Lia Scrie');
  });

  it('names a writer without a pen name by @username', () => {
    chapter = {
      ...publishedChapter,
      story: { ...publishedChapter.story, writer: { displayName: 'lia', handle: 'lia' } },
    };
    renderReader();
    expect(document.querySelector('#chapter-title + p')?.textContent).toBe('Stația meteo by @lia');
  });

  it('names a translated classic’s translator, in the page and in the browser tab', () => {
    chapter = {
      ...publishedChapter,
      title: 'Unu',
      story: { ...publishedChapter.story, isClassic: true, translatorName: 'Ana Vlad' },
    };
    renderReader();
    expect(document.querySelector('#chapter-title + p')?.textContent).toBe(
      'Stația meteo by Lia Scrie, translated by Ana Vlad',
    );
    expect(document.title).toBe('Unu · Stația meteo by Lia Scrie, translated by Ana Vlad');
  });

  it('names a chapter without a title by its number in the browser tab', () => {
    chapter = { ...publishedChapter, title: '' };
    renderReader();
    expect(document.title).toBe('Chapter 1 · Stația meteo by Lia Scrie');
  });

  it('says when a member writer edited the chapter after it came out', () => {
    chapter = { ...publishedChapter, editedAt: '2026-11-01T09:00:00Z' };
    renderReader();
    expect(document.querySelector('#chapter-title + p')?.textContent).toMatch(/2026/);
  });

  it('leaves the load date out on a classic, so it never reads as an edit date', () => {
    chapter = {
      ...publishedChapter,
      story: { ...publishedChapter.story, isClassic: true },
      editedAt: '2026-11-01T09:00:00Z',
    };
    renderReader();
    expect(document.querySelector('#chapter-title + p')?.textContent).toBe(
      'Stația meteo by Lia Scrie',
    );
  });
});

/** One chapter of the story page's list, with its published words. */
function listedChapter(code: string, number: number, wordCount: number): StoryPageChapter {
  return {
    code,
    number,
    kind: 'chapter',
    kindNumber: number,
    title: number === 1 ? 'Caietele bunicii' : 'Furtuna',
    status: 'published',
    publishedAt: '2026-10-09T09:00:00Z',
    editedAt: null,
    wordCount,
    isTranslated: true,
    layout: 'prose',
    layoutSummary: null,
  };
}

/** The story page for the published chapter's story: two chapters of 2,140 and 2,480 words. */
const storyWithWords: StoryPageData = {
  id: '7d1c5e4a-0000-4000-a000-000000000009',
  slug: 'statia-meteo',
  title: 'Stația meteo',
  blurb: 'x',
  languageCode: 'ro',
  categorySlug: 'fiction',
  tags: [],
  completionStatus: 'ongoing',
  lastChapterNumber: 2,
  nextChapter: null,
  commentsEnabled: true,
  commentsPausedUntil: null,
  coverKind: 'automatic',
  drawnCover: null,
  writer: { displayName: 'Lia Scrie', handle: 'lia', bio: '', classicAuthor: null },
  firstPublishedAt: '2026-10-09T09:00:00Z',
  lastChapterPublishedAt: '2026-10-09T09:00:00Z',
  isOwner: false,
  isPublic: true,
  appOnly: false,
  unavailableHere: false,
  chapters: [listedChapter('abcdefgh', 1, 2140), listedChapter('ijklmnop', 2, 2480)],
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
};

describe('the chapter words (V85; boards B04 and B05)', () => {
  beforeEach(() => {
    slots = [];
    chapter = publishedChapter;
  });

  it('puts the chapter words between its place and the minutes in the bar', () => {
    storyPage = storyWithWords;
    renderReader();
    expect(screen.getByTestId('chapter-bar-meta')).toHaveTextContent(
      'Chapter 1 of 2 · 2,140 words · 3 min left',
    );
    storyPage = null;
  });

  it('leaves the words out of the bar while the story page loads', () => {
    storyPage = null;
    renderReader();
    expect(screen.getByTestId('chapter-bar-meta')).not.toHaveTextContent('words');
  });

  it('adds the next chapter words to the line over the end row', () => {
    storyPage = storyWithWords;
    renderReader();
    expect(screen.getByText(/2,480 words · 13 min/)).toBeInTheDocument();
    storyPage = null;
  });
});

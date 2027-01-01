/**
 * Made-up classics for this folder's tests (story S1-E5-31). Never loaded by the site.
 *
 * Who uses it: the tests of the button, the dialog and the lib files. What it calls: nothing.
 */
import type { StoryPageChapter, StoryPageData } from '@/features/reading/api/storyPage';

import type { ClassicDownloadAnswer } from './api/classicDownload';

/**
 * One published chapter.
 *
 * @param number - its place in the book, counted from 1
 * @param changes - what is different about it
 */
export function classicChapter(
  number: number,
  changes: Partial<StoryPageChapter> = {},
): StoryPageChapter {
  return {
    code: `c${String(number)}`,
    number,
    kind: 'chapter',
    kindNumber: number,
    title: `Part ${String(number)} of the storm`,
    status: 'published',
    publishedAt: '2026-12-01T09:00:00Z',
    editedAt: null,
    wordCount: 900,
    isTranslated: true,
    layout: 'prose',
    layoutSummary: null,
    ...changes,
  };
}

/**
 * A public classic with three chapters.
 *
 * @param changes - what is different about it
 */
export function classicStory(changes: Partial<StoryPageData> = {}): StoryPageData {
  return {
    id: '00000000-0000-4000-9000-000000000031',
    slug: 'the-storm-abc123',
    title: 'The Storm',
    blurb: '',
    languageCode: 'en',
    categorySlug: 'fiction',
    tags: [],
    completionStatus: 'completed',
    lastChapterNumber: 3,
    nextChapter: null,
    commentsEnabled: true,
    commentsPausedUntil: null,
    coverKind: 'automatic',
    drawnCover: null,
    writer: {
      displayName: 'Ada Stone',
      handle: 'classics',
      bio: '',
      classicAuthor: {
        name: 'Ada Stone',
        diedYear: 1870,
        sourceTitle: null,
        sourceUrl: null,
        translatorName: null,
        firstPublishedYear: 1851,
        anthemKind: null,
        anthemFlag: null,
      },
    },
    firstPublishedAt: '2026-12-01T09:00:00Z',
    lastChapterPublishedAt: '2026-12-01T09:00:00Z',
    isOwner: false,
    isPublic: true,
    appOnly: false,
    unavailableHere: false,
    chapters: [classicChapter(1), classicChapter(2), classicChapter(3)],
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

/** What the database says about a classic from a free source. */
export const freeSourceFacts: ClassicDownloadAnswer = {
  version: 'v1',
  page_text: 'free_source',
  source_title: 'The Storm, first edition',
  source_url: 'https://example.org/the-storm',
  licence_name: null,
  licence_url: null,
  author: { name: 'Ada Stone', is_collection: false },
  is_translation: false,
  original_language: null,
  translator_name: null,
  first_published_year: 1851,
};

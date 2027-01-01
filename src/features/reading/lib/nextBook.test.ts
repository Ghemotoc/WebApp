/**
 * Tests for nextBook: the book a reader is offered at the end of a finished one (S1-E21-06).
 * Who runs it: `npm test`.
 */
import { describe, expect, it } from 'vitest';

import type { PublicSeriesBook } from '@/features/atlas/api/series';

import { nextBookAfter } from './nextBook';

/** A book of the series; the picking reads its address, number and first chapter only. */
function book(bookNumber: number, firstChapterCode: string | null): PublicSeriesBook {
  return {
    storyId: `id-${String(bookNumber)}`,
    slug: `book-${String(bookNumber)}`,
    title: `Book ${String(bookNumber)}`,
    bookNumber,
    blurb: '',
    completionStatus: 'ongoing',
    rating: 'all_ages',
    genreSlugs: [],
    languageCode: 'en',
    chapterCount: 1,
    firstChapterCode,
    coverKind: 'automatic',
    coverStyle: null,
    titleFont: null,
    drawnCover: null,
  };
}

describe('the next book of a series', () => {
  it('is the book that follows the finished one', () => {
    const books = [book(1, 'aaaa'), book(2, 'bbbb'), book(3, 'cccc')];
    expect(nextBookAfter(books, 'book-1')?.slug).toBe('book-2');
  });

  it('skips a book without a chapter to open', () => {
    const books = [book(1, 'aaaa'), book(2, null), book(3, 'cccc')];
    expect(nextBookAfter(books, 'book-1')?.slug).toBe('book-3');
  });

  it('is nothing after the last book, so an earlier one is never offered', () => {
    expect(nextBookAfter([book(1, 'aaaa'), book(2, 'bbbb')], 'book-2')).toBeNull();
  });

  it('is nothing when the finished book is not on the list', () => {
    expect(nextBookAfter([book(2, 'bbbb')], 'book-1')).toBeNull();
  });
});

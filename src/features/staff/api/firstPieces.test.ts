/**
 * Tests for reading the first pieces that wait for a comment (story S1-E15-08).
 */
import { describe, expect, it } from 'vitest';

import { firstPiecesFromAnswer } from './firstPieces';

const piece = {
  story_title: 'The lighthouse',
  chapter_title: 'Fog',
  story_slug: 'the-lighthouse',
  chapter_code: 'abcd1234',
  writer_name: '@inkwolf',
  published_at: '2026-12-20T10:00:00+00:00',
};

describe('the first pieces waiting for a comment', () => {
  it('links each piece to its chapter', () => {
    const waiting = firstPiecesFromAnswer({ total: 1, pieces: [piece] });
    expect(waiting.total).toBe(1);
    expect(waiting.pieces).toEqual([
      {
        storyTitle: 'The lighthouse',
        chapterTitle: 'Fog',
        address: '/s/the-lighthouse/abcd1234',
        writerName: '@inkwolf',
        publishedAt: '2026-12-20T10:00:00+00:00',
      },
    ]);
  });

  it('keeps a chapter without a title as one without a title', () => {
    const waiting = firstPiecesFromAnswer({
      total: 1,
      pieces: [{ ...piece, chapter_title: null }],
    });
    expect(waiting.pieces.at(0)?.chapterTitle).toBeNull();
  });

  it('reads an empty list as nothing waiting', () => {
    expect(firstPiecesFromAnswer({ total: 0, pieces: [] })).toEqual({ total: 0, pieces: [] });
  });
});

/**
 * fetchParagraphCounts turns paragraph_comment_counts()'s answer into a lookup by paragraph
 * (story S1-E6-06).
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { fetchParagraphCounts } from './paragraphComments';

/**
 * A client whose rpc() answers the given data.
 *
 * @param data - what the database answers
 * @returns the client and its rpc spy
 */
function clientAnswering(data: unknown) {
  const rpc = vi.fn().mockResolvedValue({ data, error: null });
  return { client: { rpc } as unknown as AppSupabaseClient, rpc };
}

const address = { storySlug: 'statia-meteo', chapterCode: 'abc12345' };

describe('fetchParagraphCounts', () => {
  it('gives each paragraph its count and keeps the earlier-version count', async () => {
    const { client, rpc } = clientAnswering({
      comments_enabled: true,
      paragraphs: [
        { block: 2, count: 3 },
        { block: 5, count: 1 },
      ],
      earlier: 2,
    });
    const counts = await fetchParagraphCounts(client, address);
    expect(rpc).toHaveBeenCalledWith('paragraph_comment_counts', {
      story_slug: 'statia-meteo',
      chapter_code: 'abc12345',
    });
    expect(counts).toEqual({
      commentsEnabled: true,
      byParagraph: { 2: 3, 5: 1 },
      earlier: 2,
      commentsPausedUntil: null,
      parts: [],
      answeredBlocks: [],
      chapterComments: 0,
      readersReachedEnd: null,
    });
  });

  it('reads the writer-answered paragraphs, the chapter comments and the readers at the end (NEWLOOK-5b)', async () => {
    const { client } = clientAnswering({
      comments_enabled: true,
      paragraphs: [{ block: 2, count: 12 }],
      earlier: 0,
      answered: [2],
      chapter_comments: 86,
      readers_reached_end: 1240,
    });
    const counts = await fetchParagraphCounts(client, address);
    expect(counts?.answeredBlocks).toEqual([2]);
    expect(counts?.chapterComments).toBe(86);
    expect(counts?.readersReachedEnd).toBe(1240);
  });

  it('says when a pause of new comments ends, while one runs (CALM-8)', async () => {
    const { client } = clientAnswering({
      comments_enabled: true,
      paragraphs: [{ block: 1, count: 2 }],
      earlier: 0,
      comments_paused_until: '2026-11-22T16:40:00+00:00',
    });
    const counts = await fetchParagraphCounts(client, address);
    expect(counts?.commentsPausedUntil).toBe('2026-11-22T16:40:00+00:00');
    expect(counts?.byParagraph).toEqual({ 1: 2 });
  });

  it('answers null when the reader may not read the chapter', async () => {
    const { client } = clientAnswering(null);
    expect(await fetchParagraphCounts(client, address)).toBeNull();
  });
});

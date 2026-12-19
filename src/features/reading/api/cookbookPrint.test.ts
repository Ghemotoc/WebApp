/**
 * Tests for reading a cookbook for printing (COOK-4d, board K07b): the answer of cookbook_print()
 * turned into printed chapters through the reader's field schemas.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { fetchCookbookPrint, printChapterFrom } from './cookbookPrint';

/** A client whose rpc answers once with the given data and error. */
function clientAnswering(data: unknown, error: { message: string } | null = null) {
  const rpc = vi.fn().mockResolvedValue({ data, error });
  return { client: { rpc } as unknown as AppSupabaseClient, rpc };
}

describe('printChapterFrom', () => {
  it('reads a recipe through the recipe schema', () => {
    const chapter = printChapterFrom({
      code: 'c2',
      number: 2,
      title: 'Sour cherry jam',
      layout: 'recipe',
      fields: { prep_minutes: 20, steps: [{ text: 'Stone the cherries.' }] },
    });
    expect(chapter?.layout).toBe('recipe');
    expect(chapter?.fields.steps).toHaveLength(1);
  });

  it('reads a how-to through the how-to schema', () => {
    const chapter = printChapterFrom({
      code: 'c3',
      number: 3,
      title: 'A stool',
      layout: 'how_to',
      fields: { total_minutes: 240, tools: ['saw'], steps: [{ text: 'Saw it.' }] },
    });
    expect(chapter?.layout).toBe('how_to');
  });

  it('leaves out a prose chapter and fields that don’t read', () => {
    expect(
      printChapterFrom({ code: 'c1', number: 1, title: 'Intro', layout: 'prose', fields: null }),
    ).toBeNull();
    expect(
      printChapterFrom({ code: 'c4', number: 4, title: 'Bad', layout: 'recipe', fields: 'x' }),
    ).toBeNull();
  });
});

describe('fetchCookbookPrint', () => {
  it('asks cookbook_print for the story and keeps the book order', async () => {
    const { client, rpc } = clientAnswering({
      title: 'The Sunday Kitchen',
      writer_handle: 'lia.writes',
      chapters: [
        {
          code: 'c2',
          number: 2,
          title: 'Jam',
          layout: 'recipe',
          fields: { steps: [{ text: 'Boil.' }] },
        },
        {
          code: 'c3',
          number: 3,
          title: 'Stool',
          layout: 'how_to',
          fields: { steps: [{ text: 'Saw.' }] },
        },
      ],
    });
    const book = await fetchCookbookPrint(client, 'the-sunday-kitchen');
    expect(rpc).toHaveBeenCalledWith('cookbook_print', { story_slug: 'the-sunday-kitchen' });
    expect(book?.writerHandle).toBe('lia.writes');
    expect(book?.chapters.map((chapter) => chapter.code)).toEqual(['c2', 'c3']);
  });

  it('answers null when the reader may not print the book', async () => {
    const { client } = clientAnswering(null);
    expect(await fetchCookbookPrint(client, 'x')).toBeNull();
  });

  it('throws with the database message when the call fails', async () => {
    const { client } = clientAnswering(null, { message: 'offline' });
    await expect(fetchCookbookPrint(client, 'x')).rejects.toThrow(
      'Could not read the book: offline',
    );
  });
});

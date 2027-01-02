/**
 * Tests for the passage on the home page (S1-E11-114): which database function answers, and how a
 * member's paragraph differs from a classic's. Who may be shown is decided in the database and tested
 * in supabase/tests/database/777.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { fetchLandingPassage, type PassagePlace } from './landingPassage';

const classic = {
  passage: 'The boatman lit his lamp.',
  story_slug: 'harbor',
  story_title: 'The Quiet Harbor',
  author: 'Ann Lee',
  chapter_code: 'aaaa1111',
  chapter_title: 'One',
  choices: [{ title: 'The Quiet Harbor', author: 'Ann Lee' }],
};

/** Asks for a passage and gives the passage and the name of the function that was asked. */
async function ask(place: PassagePlace, answer: Record<string, unknown>) {
  const rpc = vi.fn().mockResolvedValue({ data: answer, error: null });
  const client = { rpc } as unknown as AppSupabaseClient;
  const passage = await fetchLandingPassage(client, { language: 'en', skipSlug: null, place });
  return { passage, asked: rpc.mock.calls[0]?.[0] as string };
}

describe('fetchLandingPassage', () => {
  it('asks only the game for paragraphs that can be a member’s', async () => {
    expect((await ask('anywhere', classic)).asked).toBe('landing_passage');
    expect((await ask('opening', classic)).asked).toBe('first_chapter_passage');
    expect((await ask('game', classic)).asked).toBe('game_passage');
  });

  it('gives a classic no chapter to report', async () => {
    expect((await ask('game', classic)).passage?.memberChapterId).toBeNull();
  });

  it('gives a member’s paragraph its chapter to report and never changes the member’s name', async () => {
    // "Anonymous" as a classic's author is a description, which the page translates; as a member's
    // name it is a name.
    const { passage } = await ask('game', {
      ...classic,
      author: 'Anonymous',
      is_member: true,
      chapter_id: '00000000-0000-4000-9000-000000000001',
      choices: [{ title: 'The Quiet Harbor', author: 'Anonymous', is_member: true }],
    });
    expect(passage?.memberChapterId).toBe('00000000-0000-4000-9000-000000000001');
    expect(passage?.author).toBe('Anonymous');
    expect(passage?.choices[0]?.author).toBe('Anonymous');
  });
});

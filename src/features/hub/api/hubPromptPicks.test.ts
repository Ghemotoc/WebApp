/**
 * Tests for Prompt picks' reads and changes (NEWLOOK-3c): the hub hides the section on null,
 * the rows take the app's shape, and a refused change keeps its message.
 */
import { describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { fetchHubPromptPicks, savePromptPicks } from './hubPromptPicks';
import { HubStaffError } from './hubStaffErrors';

/**
 * A fake client whose rpc() answers once with the given data or error.
 *
 * @returns the client and the rpc spy
 */
function fakeClient(answer: { data?: unknown; error?: { code?: string; message: string } }) {
  const rpc = vi.fn().mockResolvedValue({ data: answer.data ?? null, error: answer.error ?? null });
  return { client: { rpc } as unknown as AppSupabaseClient, rpc };
}

const oneStory = {
  story_id: 's1',
  slug: 'the-glass-orchard',
  title: 'The Glass Orchard',
  writer_handle: 'ilinca.r',
  likes: 412,
  reads: 2140,
};

describe('fetchHubPromptPicks', () => {
  it('answers null when the section is switched off or nothing is picked', async () => {
    const { client } = fakeClient({ data: null });
    await expect(fetchHubPromptPicks(client)).resolves.toBeNull();
  });

  it('gives the picks with the writer, likes and reads', async () => {
    const { client } = fakeClient({
      data: {
        prompt_id: 'p1',
        prompt_ro: 'O scrisoare.',
        prompt_en: 'A letter.',
        stories: [oneStory],
      },
    });
    const picks = await fetchHubPromptPicks(client);
    expect(picks?.stories[0]).toEqual({
      storyId: 's1',
      slug: 'the-glass-orchard',
      title: 'The Glass Orchard',
      writerHandle: 'ilinca.r',
      likes: 412,
      reads: 2140,
    });
  });
});

describe('savePromptPicks', () => {
  it('sends the prompt, the stories in order and the reason', async () => {
    const { client, rpc } = fakeClient({});
    await savePromptPicks(client, { promptId: 'p1', storyIds: ['b', 'a'], reason: 'Best' });
    expect(rpc).toHaveBeenCalledWith('admin_set_prompt_picks', {
      prompt_id: 'p1',
      story_ids: ['b', 'a'],
      reason: 'Best',
    });
  });

  it('turns a refused list into the staff page error', async () => {
    const { client } = fakeClient({ error: { code: '23514', message: 'At most 3.' } });
    await expect(
      savePromptPicks(client, { promptId: 'p1', storyIds: [], reason: 'x' }),
    ).rejects.toBeInstanceOf(HubStaffError);
  });
});

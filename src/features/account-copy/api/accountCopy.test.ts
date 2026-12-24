/**
 * Tests for reading a banned person's copy link and its pictures (S1-E13-10). Supabase and fetch are
 * small fakes; the database rules are pgTAP test 623.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import { downloadCopyPicture, fetchAccountCopyLink, openAccountCopy } from './accountCopy';
import { fetchStaffAccountCopy, sendAccountCopyLink } from './staffAccountCopy';

/** A client whose every call answers the same. */
function clientAnswering(data: unknown, error: unknown = null): AppSupabaseClient {
  return { rpc: async () => ({ data, error }) } as unknown as AppSupabaseClient;
}

afterEach(() => vi.unstubAllGlobals());

describe('the link', () => {
  it('gives the state, the days and the left-out items', async () => {
    const link = await fetchAccountCopyLink(
      clientAnswering({
        outcome: 'ok',
        state: 'ready',
        language: 'ro',
        expires_at: '2026-12-30T10:00:00Z',
        hours: 1,
        left_out: [
          {
            item_type: 'story',
            reason: 'terrorism',
            reference: 'C-1',
            story_title: 'Sarea',
            chapter_position: null,
          },
        ],
      }),
      'token',
    );
    expect(link).toMatchObject({ state: 'ready', hours: 1, language: 'ro' });
    expect(link?.leftOut[0]).toMatchObject({ itemType: 'story', storyTitle: 'Sarea' });
  });

  it('answers null for a link that does not work, and fails when the database does', async () => {
    expect(await fetchAccountCopyLink(clientAnswering({ outcome: 'gone' }), 'x')).toBeNull();
    await expect(fetchAccountCopyLink(clientAnswering(null, {}), 'x')).rejects.toThrow();
  });

  it('opening a used link says so', async () => {
    expect(await openAccountCopy(clientAnswering({ outcome: 'used' }), 'x')).toEqual({
      outcome: 'used',
    });
  });
});

describe('a picture of the copy', () => {
  const picture = {
    id: 'p',
    bucket: 'chapter-images',
    path: 'u/p.webp',
    status: 'passed',
  } as const;

  it('comes from the address our server gives', async () => {
    const fetching = vi
      .fn()
      .mockResolvedValueOnce(Response.json({ address: 'https://db.test/p.webp' }))
      .mockResolvedValueOnce(new Response('bytes'));
    vi.stubGlobal('fetch', fetching);
    expect(await downloadCopyPicture('token', picture)).not.toBeNull();
    expect(fetching).toHaveBeenLastCalledWith('https://db.test/p.webp');
  });

  it('is left out when the server refuses it', async () => {
    vi.stubGlobal('fetch', async () => Response.json({ error: 'not_found' }, { status: 404 }));
    expect(await downloadCopyPicture('token', picture)).toBeNull();
  });
});

describe('the staff side', () => {
  it('an account without a copy answers null', async () => {
    expect(await fetchStaffAccountCopy(clientAnswering(null), 'user')).toBeNull();
  });

  it('a refusal keeps the reason the database names', async () => {
    const refusedFor = (error: unknown) =>
      sendAccountCopyLink(clientAnswering(null, error), 'user', 'note');
    await expect(refusedFor({ code: '23514', hint: 'case_open' })).rejects.toMatchObject({
      failure: 'case_open',
    });
    await expect(refusedFor({ code: '42501' })).rejects.toMatchObject({ failure: 'not_allowed' });
    await expect(refusedFor({ code: '57014' })).rejects.toMatchObject({ failure: 'unreachable' });
  });
});

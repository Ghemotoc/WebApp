/**
 * Tests for the address of one picture of a banned person's data copy (S1-E13-10). Storage is a fake
 * fetch; who may read which picture is pgTAP test 623. Who runs it: `npm test`.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { handleAccountCopyPicture } from './account-copy-picture';

const database = { supabaseUrl: 'http://db', anonKey: 'anon' };
const picture = { token: 'copy-token', path: 'user-1/story-1/picture.webp' };

/** The page's call. */
function post(body: unknown): Request {
  return new Request('https://site.test/api/account-copy/picture', {
    method: 'POST',
    body: JSON.stringify(body),
  });
}

afterEach(() => vi.unstubAllGlobals());

describe('POST /api/account-copy/picture', () => {
  it('hands the link’s token to Storage and gives back a one-minute address', async () => {
    const storage = vi
      .fn<(url: string, init: RequestInit) => Promise<Response>>()
      .mockResolvedValue(Response.json({ signedURL: '/object/sign/x?token=t' }));
    vi.stubGlobal('fetch', storage);
    const response = await handleAccountCopyPicture(post(picture), database);
    expect(await response.json()).toEqual({
      address: 'http://db/storage/v1/object/sign/x?token=t',
    });
    const [address, init] = storage.mock.calls[0] ?? [];
    expect(address).toBe(`http://db/storage/v1/object/sign/chapter-images/${picture.path}`);
    expect(init?.headers).toMatchObject({ 'x-account-copy-token': 'copy-token' });
    expect(init?.body).toBe(JSON.stringify({ expiresIn: 60 }));
  });

  it('gives no address when Storage refuses or is down', async () => {
    vi.stubGlobal('fetch', () => Promise.resolve(Response.json({}, { status: 400 })));
    expect((await handleAccountCopyPicture(post(picture), database)).status).toBe(404);
    vi.stubGlobal('fetch', () => Promise.reject(new Error('down')));
    expect((await handleAccountCopyPicture(post(picture), database)).status).toBe(503);
  });

  it('never asks Storage with a path of another shape, and answers only POST', async () => {
    const storage = vi.fn();
    vi.stubGlobal('fetch', storage);
    const climbing = post({ ...picture, path: '../exports/other.zip' });
    expect((await handleAccountCopyPicture(climbing, database)).status).toBe(400);
    const opened = new Request('https://site.test/api/account-copy/picture');
    expect((await handleAccountCopyPicture(opened, database)).status).toBe(405);
    expect(storage).not.toHaveBeenCalled();
  });
});

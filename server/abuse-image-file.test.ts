/**
 * Unit tests for deleting a suspected abuse image's file (stories S1-E10-27 and S1-E10-28;
 * Nora, SAFETY, 23 Dec 2026): three tries, "already gone" counts as done, and a refusal never does;
 * for a waiting record the database is asked first and told last.
 * Who runs it: `npm test`. The database and Storage are a fake fetch.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { handleAbuseImageFile } from './abuse-image-file';

const options = { supabaseUrl: 'http://db', anonKey: 'anon', secret: undefined };
const file = { bucket: 'avatars', path: 'a/1.png' };
const notFound = () => Response.json({ statusCode: '404' }, { status: 400 });

/** "Try again" as the staff pages send it. */
function retry(sent: unknown = file, token: string | null = 'staff-token'): Request {
  const headers: Record<string, string> = { 'Content-Type': 'application/json' };
  if (token !== null) headers.Authorization = `Bearer ${token}`;
  return new Request('http://localhost/api/abuse-image', {
    method: 'DELETE',
    headers,
    body: JSON.stringify(sent),
  });
}

/** A fake Storage and database: remove is told which try it is. Returns the addresses called. */
function fakeBackend(backend: {
  remove: (attempt: number) => Response;
  mayGo?: boolean;
  info?: () => Response;
}) {
  const removals: string[] = [];
  vi.stubGlobal(
    'fetch',
    vi.fn(async (address: string, init?: RequestInit) => {
      if (init?.method === 'DELETE') return backend.remove(removals.push(address));
      if (address.endsWith('/rpc/abuse_image_file_may_go'))
        return Response.json(backend.mayGo ?? true);
      return backend.info?.() ?? Response.json({});
    }),
  );
  return removals;
}

afterEach(() => vi.unstubAllGlobals());

describe('"Try again" for a file that is not deleted yet', () => {
  it('deletes only the file', async () => {
    const removals = fakeBackend({ remove: () => Response.json({}) });
    expect((await handleAbuseImageFile(retry(), options)).status).toBe(200);
    expect(removals).toEqual(['http://db/storage/v1/object/avatars/a/1.png']);
  });

  it('is done when the third try works', async () => {
    const removals = fakeBackend({
      remove: (attempt) => new Response(null, { status: attempt < 3 ? 500 : 200 }),
    });
    expect((await handleAbuseImageFile(retry(), options)).status).toBe(200);
    expect(removals).toHaveLength(3);
  });

  it('counts a file that is already gone as done', async () => {
    fakeBackend({ remove: notFound, info: notFound });
    expect((await handleAbuseImageFile(retry(), options)).status).toBe(200);
  });

  it('says the file is still there when Storage keeps refusing', async () => {
    fakeBackend({ remove: () => new Response(null, { status: 500 }) });
    const response = await handleAbuseImageFile(retry(), options);
    expect(response.status).toBe(503);
    expect(await response.json()).toEqual({ error: 'file_not_deleted' });
  });

  it('never says "gone" to someone who may not reach the file', async () => {
    fakeBackend({ remove: notFound, info: notFound, mayGo: false });
    expect((await handleAbuseImageFile(retry(), options)).status).toBe(503);
  });

  it('reaches a file whose name holds signs that mean something in an address', async () => {
    const removals = fakeBackend({ remove: () => Response.json({}) });
    await handleAbuseImageFile(retry({ bucket: 'avatars', path: 'a/b?c#d%.png' }), options);
    expect(removals).toEqual(['http://db/storage/v1/object/avatars/a/b%3Fc%23d%25.png']);
  });

  it('refuses a signed-out caller and a path that leaves the bucket, and calls nothing', async () => {
    const removals = fakeBackend({ remove: () => Response.json({}) });
    expect((await handleAbuseImageFile(retry(file, null), options)).status).toBe(401);
    const outside = retry({ bucket: 'avatars', path: '../exports/a.zip' });
    expect((await handleAbuseImageFile(outside, options)).status).toBe(400);
    expect(removals).toHaveLength(0);
  });
});

describe('"Try again" for a record on Today or the case page', () => {
  const evidenceId = 'e0000000-0000-4000-8000-000000000001';

  /** A fake database and Storage that note each call's name. */
  function fakeRecord(start: () => Response, remove = () => Response.json({})) {
    const calls: string[] = [];
    vi.stubGlobal(
      'fetch',
      vi.fn(async (address: string, init?: RequestInit) => {
        const name = init?.method === 'DELETE' ? 'delete' : (address.split('/').pop() ?? '');
        calls.push(name);
        if (name === 'delete') return remove();
        return name === 'admin_start_abuse_file_delete' ? start() : Response.json(true);
      }),
    );
    return calls;
  }

  it('starts in the database, deletes the file, then logs that it is gone', async () => {
    const calls = fakeRecord(() => Response.json(file));
    expect((await handleAbuseImageFile(retry({ evidenceId }), options)).status).toBe(200);
    expect(calls).toEqual([
      'admin_start_abuse_file_delete',
      'delete',
      'admin_log_abuse_file_deleted',
    ]);
  });

  it('is done when the file went in the meantime', async () => {
    const calls = fakeRecord(() => Response.json(null));
    expect((await handleAbuseImageFile(retry({ evidenceId }), options)).status).toBe(200);
    expect(calls).toEqual(['admin_start_abuse_file_delete']);
  });

  it('deletes nothing for someone without the picture review permission', async () => {
    const calls = fakeRecord(() => Response.json({ code: '42501' }, { status: 403 }));
    expect((await handleAbuseImageFile(retry({ evidenceId }), options)).status).toBe(403);
    expect(calls).toEqual(['admin_start_abuse_file_delete']);
  });

  it('never logs a file as deleted while it is still there', async () => {
    const calls = fakeRecord(
      () => Response.json(file),
      () => new Response(null, { status: 500 }),
    );
    expect((await handleAbuseImageFile(retry({ evidenceId }), options)).status).toBe(503);
    expect(calls).not.toContain('admin_log_abuse_file_deleted');
  });
});

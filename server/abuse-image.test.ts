/**
 * Unit tests for "Sexual image of a minor" on the server (story S1-E10-18, REPORT-1).
 * Who runs it: `npm test`. The database and Storage are a fake fetch, so these tests check the
 * order of the steps and what happens when one fails: the picture is hidden first, and its file is
 * deleted only once the record is saved. The database's own checks are in pgTAP test 593.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';

import { handleAbuseImage } from './abuse-image';
import { sha256Hex } from './picture-check';
import { hmacHex } from './signup-context';

const pictureId = '11111111-1111-4111-8111-111111111111';
const options = { supabaseUrl: 'http://db', anonKey: 'anon', secret: 'test-secret' };
const body = {
  caseId: '22222222-2222-4222-8222-222222222222',
  policeDescription: 'A photo.',
  pictureMessage: 'We removed a picture.',
  accountMessage: 'We closed the account.',
  note: 'Clear.',
};

/** A request as the staff screens send it. */
function post(sent: unknown = body, token: string | null = 'staff-token'): Request {
  const headers: Record<string, string> = { 'Content-Type': 'application/json' };
  if (token !== null) headers.Authorization = `Bearer ${token}`;
  return new Request('http://localhost/api/abuse-image', {
    method: 'POST',
    headers,
    body: JSON.stringify(sent),
  });
}

/** What the fake backend answers; each part works unless a test breaks it. */
interface Backend {
  hide?: () => Response;
  download?: () => Response;
  record?: () => Response;
  remove?: () => Response;
  hasHash?: boolean;
}

/** A fake database and Storage that writes down each call. */
function fakeBackend(backend: Backend = {}) {
  const calls: { step: string; init: RequestInit | undefined }[] = [];
  const answers: Record<string, () => Response> = {
    hide:
      backend.hide ??
      (() =>
        Response.json({
          pictureId,
          bucket: 'avatars',
          path: 'a/1.png',
          hasHash: backend.hasHash ?? false,
        })),
    download: backend.download ?? (() => new Response(new Uint8Array([1]))),
    record:
      backend.record ?? (() => Response.json({ accountClosed: true, uploaderIsStaff: false })),
    remove: backend.remove ?? (() => Response.json({})),
  };
  vi.stubGlobal(
    'fetch',
    vi.fn(async (address: string, init?: RequestInit) => {
      let step = 'download';
      if (address.endsWith('/admin_hide_abuse_image')) step = 'hide';
      if (address.endsWith('/admin_reject_abuse_image')) step = 'record';
      if (init?.method === 'DELETE') step = 'remove';
      calls.push({ step, init });
      return answers[step]?.() ?? Response.error();
    }),
  );
  return calls;
}

/** The steps taken, in order. */
const stepsOf = (calls: { step: string }[]) => calls.map((call) => call.step);

afterEach(() => vi.unstubAllGlobals());

describe('"Sexual image of a minor" on the server', () => {
  it('refuses a request without words for the police and a signed-out caller, and calls nothing', async () => {
    const calls = fakeBackend();
    const blank = await handleAbuseImage(post({ ...body, policeDescription: ' ' }), options);
    expect(blank.status).toBe(400);
    expect((await handleAbuseImage(post(body, null), options)).status).toBe(401);
    expect(calls).toHaveLength(0);
  });

  it('hides the picture, saves the signed fingerprint, then deletes the file, all as the moderator', async () => {
    const calls = fakeBackend();
    const response = await handleAbuseImage(post(), options);
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      accountClosed: true,
      uploaderIsStaff: false,
      undeletedFile: null,
    });
    expect(stepsOf(calls)).toEqual(['hide', 'download', 'record', 'remove']);
    for (const call of calls)
      expect((call.init?.headers as Record<string, string>).Authorization).toBe(
        'Bearer staff-token',
      );
    const saved = JSON.parse(String(calls[2]?.init?.body)) as Record<string, string>;
    const payload = saved.hash_payload ?? '';
    expect(saved.hash_signature).toBe(await hmacHex(payload, 'test-secret'));
    expect(JSON.parse(payload)).toMatchObject({
      purpose: 'abuse_image',
      pictureId,
      fileSha256: await sha256Hex(new Uint8Array([1])),
    });
  });

  it('says when the uploader is staff, whose account stays open', async () => {
    fakeBackend({ record: () => Response.json({ accountClosed: false, uploaderIsStaff: true }) });
    const response = await handleAbuseImage(post(), options);
    expect(await response.json()).toEqual({
      accountClosed: false,
      uploaderIsStaff: true,
      undeletedFile: null,
    });
  });

  it('keeps the file when the database answers something else than what happened', async () => {
    const calls = fakeBackend({ record: () => Response.json(null) });
    const response = await handleAbuseImage(post(), options);
    expect(await response.json()).toEqual({ error: 'hidden_not_recorded' });
    expect(stepsOf(calls)).not.toContain('remove');
  });

  it('keeps the file and says the picture is only hidden when the record is refused', async () => {
    const calls = fakeBackend({ record: () => Response.json({ code: '23514' }, { status: 400 }) });
    const response = await handleAbuseImage(post(), options);
    expect(await response.json()).toEqual({ error: 'hidden_not_recorded' });
    expect(stepsOf(calls)).not.toContain('remove');
  });

  it('sends no fingerprint when the file or the secret is missing, so the database refuses', async () => {
    const unreadable = fakeBackend({ download: () => new Response(null, { status: 404 }) });
    await handleAbuseImage(post(), options);
    expect(String(unreadable[2]?.init?.body)).not.toContain('hash_payload');
    const withoutSecret = fakeBackend();
    await handleAbuseImage(post(), { ...options, secret: undefined });
    expect(String(withoutSecret[1]?.init?.body)).not.toContain('hash_payload');
  });

  it('needs no download when the picture check kept the fingerprint', async () => {
    const calls = fakeBackend({ hasHash: true });
    expect((await handleAbuseImage(post(), options)).status).toBe(200);
    expect(stepsOf(calls)).toEqual(['hide', 'record', 'remove']);
  });

  it('names the file when Storage refuses to delete it three times, and the record stays saved', async () => {
    const calls = fakeBackend({ remove: () => new Response(null, { status: 500 }) });
    const response = await handleAbuseImage(post(), options);
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({
      accountClosed: true,
      undeletedFile: { bucket: 'avatars', path: 'a/1.png' },
    });
    expect(stepsOf(calls).filter((step) => step === 'remove')).toHaveLength(3);
  });

  it('says why the picture could not be hidden, and does nothing more', async () => {
    const refused = fakeBackend({ hide: () => Response.json({ code: '42501' }, { status: 403 }) });
    expect(await (await handleAbuseImage(post(), options)).json()).toEqual({
      error: 'not_allowed',
    });
    expect(stepsOf(refused)).toEqual(['hide']);
    fakeBackend({ hide: () => Response.json({ code: '23514' }, { status: 400 }) });
    expect((await handleAbuseImage(post(), options)).status).toBe(409);
    fakeBackend({ hide: () => new Response(null, { status: 502 }) });
    expect(await (await handleAbuseImage(post(), options)).json()).toEqual({
      error: 'unreachable',
    });
  });
});

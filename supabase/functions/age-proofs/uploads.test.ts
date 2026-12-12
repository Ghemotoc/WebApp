/**
 * Unit tests for the age-proofs Edge Function (DIDIT-1b, board H21): it checks the request, asks
 * the database for the link's two file names and signs one upload address for each. A fake fetch
 * stands in for the database and the Storage API. What the database does with the link is pgTAP
 * test 502.
 */
import { describe, expect, it } from 'vitest';

import { handleAgeProofUploads, type UploadOptions } from './uploads';

/** A call the fake fetch saw. */
interface SeenCall {
  url: string;
  body: unknown;
}

/** The link's token in the tests; any long enough text. */
const linkToken = 'a-link-token-that-is-long-enough';

/**
 * Options with a fake fetch: the database answers `namesAnswer`, Storage signs every address.
 *
 * @returns the options and the calls seen
 */
function fakeProject(namesAnswer: unknown, storageWorks = true) {
  const calls: SeenCall[] = [];
  const fetchFunction = (async (url: string, init: RequestInit) => {
    calls.push({ url, body: init.body === undefined ? null : JSON.parse(String(init.body)) });
    if (url.endsWith('/rpc/issue_guardian_age_proof_names')) return Response.json(namesAnswer);
    if (!storageWorks) return new Response('no', { status: 500 });
    const name = url.split('/').pop() ?? '';
    return Response.json({ url: `/object/upload/sign/age-proofs/${name}?token=signed-${name}` });
  }) as typeof fetch;
  const options: UploadOptions = {
    supabaseUrl: 'https://project.example',
    serviceRoleKey: 'service-key',
    fetchFunction,
  };
  return { options, calls };
}

/** A request from the page. */
function uploadRequest(body: unknown): Request {
  return new Request('https://project.example/functions/v1/age-proofs', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
}

const goodBody = { token: linkToken, idEnding: 'JPG', certificateEnding: 'pdf' };
const issued = { outcome: 'ok', guardian_id: 'one.jpg', birth_certificate: 'two.pdf' };

describe('the parent or guardian upload addresses', () => {
  it('signs one upload address for each of the two names the link was given', async () => {
    const { options, calls } = fakeProject(issued);
    const response = await handleAgeProofUploads(uploadRequest(goodBody), options);
    expect(response.status).toBe(200);
    expect(await response.json()).toEqual({
      id: { path: 'one.jpg', token: 'signed-one.jpg' },
      certificate: { path: 'two.pdf', token: 'signed-two.pdf' },
    });
    expect(calls[0]?.body).toEqual({
      token: linkToken,
      guardian_id_ending: 'jpg',
      certificate_ending: 'pdf',
    });
    expect(calls[1]?.url).toBe(
      'https://project.example/storage/v1/object/upload/sign/age-proofs/one.jpg',
    );
  });

  it('refuses a file that isn’t a picture or a PDF without asking the database', async () => {
    const { options, calls } = fakeProject(issued);
    const response = await handleAgeProofUploads(
      uploadRequest({ ...goodBody, certificateEnding: 'exe' }),
      options,
    );
    expect(response.status).toBe(400);
    expect(calls).toHaveLength(0);
  });

  it('says why when the link no longer works, signing nothing', async () => {
    const { options, calls } = fakeProject({ outcome: 'used' });
    const response = await handleAgeProofUploads(uploadRequest(goodBody), options);
    expect(response.status).toBe(409);
    expect(await response.json()).toEqual({ error: 'used' });
    expect(calls).toHaveLength(1);
  });

  it('answers 503 when Storage can’t sign an address', async () => {
    const { options } = fakeProject(issued, false);
    const response = await handleAgeProofUploads(uploadRequest(goodBody), options);
    expect(response.status).toBe(503);
  });

  it('answers the browser’s CORS check and nothing but POST', async () => {
    const { options } = fakeProject(issued);
    const check = await handleAgeProofUploads(
      new Request('https://project.example/functions/v1/age-proofs', { method: 'OPTIONS' }),
      options,
    );
    const read = await handleAgeProofUploads(
      new Request('https://project.example/functions/v1/age-proofs'),
      options,
    );
    expect(check.status).toBe(204);
    expect(check.headers.get('Access-Control-Allow-Methods')).toContain('POST');
    expect(read.status).toBe(404);
  });
});

/**
 * Unit tests for the Didit adapter (bundle DIDIT-1; ADR 0010, Didit section).
 * Who runs it: `npm test`. They check the parts of server/age-check/didit.ts that need no
 * network: the session body carries no personal data, Didit's decision maps to ours, and only a
 * fresh webhook signed with our secret is accepted. The database's judgement of the estimate is
 * in pgTAP test 501.
 */
import { describe, expect, it } from 'vitest';

import { hmacHex } from '../signup-context';

import {
  diditSessionBody,
  diditWorkflowFor,
  diditSignatureHeader,
  diditTimestampHeader,
  isSignedByDidit,
  resultFromDidit,
} from './didit';

const secret = 'didit-test-secret';
const now = 1_800_000_000;

/** Headers as Didit sends them: the signature of the raw body and the moment it signed. */
async function signedHeaders(rawBody: string, signedAt: number, key = secret): Promise<Headers> {
  return new Headers({
    [diditSignatureHeader]: await hmacHex(rawBody, key),
    [diditTimestampHeader]: String(signedAt),
  });
}

describe('a Didit session', () => {
  it('sends the workflow, a reference with no personal data and the return page', () => {
    const body = diditSessionBody(
      {
        referenceId: 'ref-1',
        returnUrl: 'https://example.test/age-check/return',
        notificationUrl: 'https://example.test/api/age-check/webhook',
        threshold: 13,
      },
      'workflow-1',
    );
    expect(body).toEqual({
      workflow_id: 'workflow-1',
      vendor_data: 'ref-1',
      callback: 'https://example.test/age-check/return',
    });
  });
});

describe('choosing the workflow', () => {
  const credentials = {
    apiKey: 'key',
    webhookSecret: secret,
    workflowId: 'thirteen',
    workflowIdSixteen: 'sixteen',
  };
  const session = {
    referenceId: 'ref-1',
    returnUrl: 'https://example.test/age-check/return',
    notificationUrl: 'https://example.test/api/age-check/webhook',
    threshold: 13,
  };

  it('starts the 16+ workflow where a face must look 16, as in Australia', () => {
    expect(diditWorkflowFor({ ...session, faceMinimumAge: 16 }, credentials)).toBe('sixteen');
  });

  it('starts the 13+ workflow in the UK and Brazil, and when the line is unknown', () => {
    expect(diditWorkflowFor({ ...session, faceMinimumAge: 13 }, credentials)).toBe('thirteen');
    expect(diditWorkflowFor(session, credentials)).toBe('thirteen');
  });
});

describe('reading Didit’s decision', () => {
  it('passes an approved face with its estimate in whole years', () => {
    const result = resultFromDidit({
      status: 'Approved',
      liveness_checks: [{ status: 'Approved', age_estimation: 27.8 }],
    });
    expect(result).toEqual({ outcome: 'passed', method: 'facial_estimation', estimatedAge: 27 });
  });

  it('fails a declined check and one left in review', () => {
    expect(resultFromDidit({ status: 'Declined' })?.outcome).toBe('failed');
    expect(resultFromDidit({ status: 'In Review' })?.outcome).toBe('failed');
  });

  it('fails an approval that carries no estimate, so nothing passes unjudged', () => {
    expect(resultFromDidit({ status: 'Approved', liveness_checks: [] })?.outcome).toBe('failed');
    expect(resultFromDidit({ status: 'Approved', liveness_checks: null })?.outcome).toBe('failed');
  });

  it('stores nothing while the check isn’t finished', () => {
    expect(resultFromDidit({ status: 'Not Started' })).toBeNull();
    expect(resultFromDidit({ status: 'In Progress' })).toBeNull();
    expect(resultFromDidit({})).toBeNull();
  });

  it('never sends an estimate above 120', () => {
    const result = resultFromDidit({
      status: 'Approved',
      liveness_checks: [{ age_estimation: 400 }],
    });
    expect(result?.estimatedAge).toBe(120);
  });
});

describe('a Didit webhook', () => {
  const rawBody = JSON.stringify({ session_id: 's1', status: 'Approved' });

  it('is accepted when it is fresh and signed with our secret', async () => {
    expect(await isSignedByDidit(rawBody, await signedHeaders(rawBody, now), secret, now)).toBe(
      true,
    );
  });

  it('is refused when it was signed with another secret', async () => {
    const headers = await signedHeaders(rawBody, now, 'someone-else');
    expect(await isSignedByDidit(rawBody, headers, secret, now)).toBe(false);
  });

  it('is refused when the body was changed after signing', async () => {
    const headers = await signedHeaders(rawBody, now);
    expect(await isSignedByDidit(`${rawBody} `, headers, secret, now)).toBe(false);
  });

  it('is refused when it is older than five minutes', async () => {
    const headers = await signedHeaders(rawBody, now - 301);
    expect(await isSignedByDidit(rawBody, headers, secret, now)).toBe(false);
  });

  it('is refused without a signature or a timestamp', async () => {
    expect(await isSignedByDidit(rawBody, new Headers(), secret, now)).toBe(false);
  });
});

/**
 * Unit tests for the Google, Apple and Microsoft return page's decisions (story S1-E2-09).
 * Who runs it: `npm test`. Supabase is a small fake, so these tests check only the order of the
 * cases in socialReturn.ts; the database rules behind finish_social_sign_up() are pgTAP test 203.
 */
import { afterEach, describe, expect, it } from 'vitest';

import type { AppSupabaseClient } from '@/lib/supabase';

import {
  messageForError,
  readSocialReturnAddress,
  settleSocialReturn,
  type SocialReturnAddress,
} from './socialReturn';

/** An address with no mode and no error. */
const plainReturn: SocialReturnAddress = { mode: null, errorCode: null, errorDescription: null };

/**
 * A fake client: signed in or not, answering the two database functions as told.
 *
 * @param options - the session, finish_social_sign_up()'s answer, cancel_social_sign_up()'s error code
 *   and whether finish_staff_sign_in() says the account is staff (S1-E2-07c)
 * @returns the fake and the database functions it was asked to run
 */
function fakeClient(options: {
  isSignedIn: boolean;
  finish?: unknown;
  cancelErrorCode?: string;
  isStaff?: boolean;
}) {
  const called: string[] = [];
  const client = {
    auth: {
      getSession: () =>
        Promise.resolve({ data: { session: options.isSignedIn ? { user: {} } : null } }),
      signOut: () => Promise.resolve({ error: null }),
    },
    rpc: (name: string) => {
      called.push(name);
      if (name === 'finish_social_sign_up')
        return Promise.resolve({ data: options.finish, error: null });
      if (name === 'finish_staff_sign_in')
        return Promise.resolve({
          data: options.isStaff === true ? 'staff' : 'not_staff',
          error: null,
        });
      const error =
        options.cancelErrorCode === undefined
          ? null
          : { code: options.cancelErrorCode, message: 'no' };
      return Promise.resolve({ data: null, error });
    },
  };
  return { client: client as unknown as AppSupabaseClient, called };
}

afterEach(() => window.sessionStorage.clear());

describe('the social return page', () => {
  it('reads an error from after the # as well as from the query', () => {
    const address = readSocialReturnAddress({
      search: '?mode=link',
      hash: '#error=server_error&error_description=identity_link_not_requested%3A+log+in',
    });
    expect(address).toEqual({
      mode: 'link',
      errorCode: 'server_error',
      errorDescription: 'identity_link_not_requested: log in',
    });
  });

  it('says the email already has an account when the database refused to join them', () => {
    expect(
      messageForError({ ...plainReturn, errorDescription: 'identity_link_not_requested: …' }),
    ).toBe('alreadyHasAccount');
    expect(messageForError({ ...plainReturn, errorCode: 'access_denied' })).toBe('cancelled');
    expect(messageForError({ ...plainReturn, errorCode: 'identity_already_exists' })).toBe(
      'linkTaken',
    );
  });

  it('says the email already has an account when Supabase hides the reason on a log-in', () => {
    const address = readSocialReturnAddress({
      search:
        '?error=server_error&error_code=unexpected_failure&error_description=Error+creating+identity',
      hash: '',
    });
    expect(messageForError(address)).toBe('alreadyHasAccount');
    expect(messageForError({ ...plainReturn, errorCode: 'unexpected_failure' })).toBe('failed');
  });

  it('drops kept answers after an error, so they are never used twice', async () => {
    window.sessionStorage.setItem('social-sign-up-answers', '{"handle":"ana"}');
    const { client } = fakeClient({ isSignedIn: true });
    const outcome = await settleSocialReturn(client, {
      ...plainReturn,
      errorCode: 'access_denied',
    });
    expect(outcome).toEqual({ kind: 'say', message: 'cancelled' });
    expect(window.sessionStorage.getItem('social-sign-up-answers')).toBeNull();
  });

  it('finishes a sign-up with the kept answers and goes home', async () => {
    window.sessionStorage.setItem('social-sign-up-answers', '{"handle":"ana"}');
    const { client, called } = fakeClient({ isSignedIn: true, finish: { outcome: 'ok' } });
    expect(await settleSocialReturn(client, plainReturn)).toEqual({ kind: 'go', to: '/' });
    expect(called).toEqual(['finish_staff_sign_in', 'finish_social_sign_up']);
  });

  it('cancels the account when a sign-up rule refuses, and says which rule', async () => {
    window.sessionStorage.setItem('social-sign-up-answers', '{"handle":"ana"}');
    const { client, called } = fakeClient({
      isSignedIn: true,
      finish: { outcome: 'refused', rule: 'age' },
    });
    expect(await settleSocialReturn(client, plainReturn)).toEqual({ kind: 'refused', rule: 'age' });
    expect(called).toEqual([
      'finish_staff_sign_in',
      'finish_social_sign_up',
      'cancel_social_sign_up',
    ]);
  });

  it('asks someone who never joined to join first', async () => {
    const { client } = fakeClient({ isSignedIn: true });
    expect(await settleSocialReturn(client, plainReturn)).toEqual({
      kind: 'say',
      message: 'notJoined',
    });
  });

  it('lets an account that is set up go home', async () => {
    const { client } = fakeClient({ isSignedIn: true, cancelErrorCode: '23514' });
    expect(await settleSocialReturn(client, plainReturn)).toEqual({ kind: 'go', to: '/' });
  });

  it('sends a staff account straight to the staff site, dropping kept answers (S1-E2-07c)', async () => {
    window.sessionStorage.setItem('social-sign-up-answers', '{"handle":"ana"}');
    const { client, called } = fakeClient({ isSignedIn: true, isStaff: true });
    expect(await settleSocialReturn(client, plainReturn)).toEqual({ kind: 'go', to: '/staff' });
    expect(called).toEqual(['finish_staff_sign_in']);
    expect(window.sessionStorage.getItem('social-sign-up-answers')).toBeNull();
  });

  it('goes back to Settings after connecting from there', async () => {
    const { client } = fakeClient({ isSignedIn: true });
    expect(await settleSocialReturn(client, { ...plainReturn, mode: 'link' })).toEqual({
      kind: 'go',
      to: '/settings#ways-to-log-in',
    });
  });

  it('goes back to Delete account after logging in again to confirm (S1-E13-03)', async () => {
    const { client, called } = fakeClient({ isSignedIn: true });
    expect(await settleSocialReturn(client, { ...plainReturn, mode: 'confirm' })).toEqual({
      kind: 'go',
      to: '/settings?delete=confirm#delete-account',
    });
    expect(called).not.toContain('cancel_social_sign_up');
  });

  it('returns a staff member to the staff page they asked for before signing in (board S13)', async () => {
    window.sessionStorage.setItem('staff-sign-in-return', '/staff/moderation?tier=1');
    const { client } = fakeClient({ isSignedIn: true, isStaff: true });
    expect(await settleSocialReturn(client, { ...plainReturn, mode: 'staff' })).toEqual({
      kind: 'go',
      to: '/staff/moderation?tier=1',
    });
    expect(window.sessionStorage.getItem('staff-sign-in-return')).toBeNull();
  });

  it('never returns a staff member to an address off the staff site (board S13)', async () => {
    window.sessionStorage.setItem('staff-sign-in-return', '//elsewhere.example/staff');
    const { client } = fakeClient({ isSignedIn: true, isStaff: true });
    expect(await settleSocialReturn(client, plainReturn)).toEqual({ kind: 'go', to: '/staff' });
  });

  it('refuses a member account on the staff sign-in page and signs it out (board S13)', async () => {
    const { client, called } = fakeClient({ isSignedIn: true, cancelErrorCode: '23514' });
    expect(await settleSocialReturn(client, { ...plainReturn, mode: 'staff' })).toEqual({
      kind: 'go',
      to: '/staff/sign-in?account=not-staff',
    });
    expect(called).toEqual(['finish_staff_sign_in', 'cancel_social_sign_up']);
  });
});

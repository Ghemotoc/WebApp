/**
 * The stored session's user ID, read before the Supabase library has loaded (reader speed).
 */
import { afterEach, describe, expect, it } from 'vitest';

import { AUTH_SESSION_STORAGE_KEY } from './auth-session-key';
import { isSurelySignedOut, storedSessionUserId } from './storedSessionUser';

/** Stores a session the way the Supabase client would. */
function storeSession(session: unknown): void {
  window.localStorage.setItem(AUTH_SESSION_STORAGE_KEY, JSON.stringify(session));
}

describe('storedSessionUserId', () => {
  afterEach(() => window.localStorage.clear());

  it('gives the user ID of a stored session that can be renewed', () => {
    storeSession({ user: { id: 'user-1' }, refresh_token: 'refresh-1' });
    expect(storedSessionUserId()).toBe('user-1');
  });

  it('gives nothing when no session is stored', () => {
    expect(storedSessionUserId()).toBeNull();
  });

  it('gives nothing for a session without a refresh token, so Supabase decides', () => {
    storeSession({ user: { id: 'user-1' } });
    expect(storedSessionUserId()).toBeNull();
  });

  it('gives nothing for a session without a user ID', () => {
    storeSession({ user: {}, refresh_token: 'refresh-1' });
    expect(storedSessionUserId()).toBeNull();
  });

  it('reads broken stored text as nothing stored', () => {
    window.localStorage.setItem(AUTH_SESSION_STORAGE_KEY, '{not json');
    expect(storedSessionUserId()).toBeNull();
  });
});

describe('isSurelySignedOut', () => {
  afterEach(() => {
    window.localStorage.clear();
    window.history.replaceState(null, '', '/');
  });

  it('says yes for a visitor with no stored session', () => {
    expect(isSurelySignedOut()).toBe(true);
  });

  it('says no when any session is stored, even a broken one, so Supabase decides', () => {
    window.localStorage.setItem(AUTH_SESSION_STORAGE_KEY, '{not json');
    expect(isSurelySignedOut()).toBe(false);
  });

  it('says no on a sign-in link, which is about to bring a session', () => {
    window.history.replaceState(null, '', '/?code=example');
    expect(isSurelySignedOut()).toBe(false);
    window.history.replaceState(null, '', '/#access_token=example');
    expect(isSurelySignedOut()).toBe(false);
  });
});

/**
 * Unit tests for which Settings group an address opens (bundle PROFILE-1, 6 Nov 2026).
 */
import { describe, expect, it } from 'vitest';

import { settingsGroupKeys, settingsGroupOfHash } from './settingsGroups';

describe('the Settings groups', () => {
  it('opens Profile when the address names no group', () => {
    expect(settingsGroupOfHash('')).toBe('profile');
    expect(settingsGroupOfHash('#')).toBe('profile');
  });

  it('opens the group the address names', () => {
    for (const key of settingsGroupKeys) expect(settingsGroupOfHash(`#${key}`)).toBe(key);
  });

  it('opens the group that holds a panel older links point to', () => {
    expect(settingsGroupOfHash('#teacher-badge')).toBe('profile');
    expect(settingsGroupOfHash('#forum-signature')).toBe('profile');
    expect(settingsGroupOfHash('#ways-to-log-in')).toBe('account');
    expect(settingsGroupOfHash('#parent-consent')).toBe('privacy');
    expect(settingsGroupOfHash('#download-my-stories')).toBe('download-my-data');
    expect(settingsGroupOfHash('#data-requests')).toBe('download-my-data');
  });

  it('keeps the seven groups of the new look, in the menu order of the boards (NEWLOOK-12a)', () => {
    expect(settingsGroupKeys).toEqual([
      'account',
      'profile',
      'reading',
      'privacy',
      'notifications',
      'plan',
      'download-my-data',
    ]);
  });

  it('opens the group that now holds an older group (NEWLOOK-12a)', () => {
    expect(settingsGroupOfHash('#appearance')).toBe('reading');
    expect(settingsGroupOfHash('#language')).toBe('account');
    expect(settingsGroupOfHash('#support')).toBe('account');
    expect(settingsGroupOfHash('#delete-account')).toBe('account');
    expect(settingsGroupOfHash('#messages')).toBe('privacy');
  });

  it('opens Reading and look from its sections (READSET-1)', () => {
    expect(settingsGroupOfHash('#reading-days')).toBe('reading');
    expect(settingsGroupOfHash('#reader-layout')).toBe('reading');
  });

  it('falls back to Profile for an address it does not know', () => {
    expect(settingsGroupOfHash('#markets')).toBe('profile');
    expect(settingsGroupOfHash('#<script>')).toBe('profile');
  });
});

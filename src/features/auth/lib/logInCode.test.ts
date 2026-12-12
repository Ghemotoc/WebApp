/**
 * Tests for the log-in code helpers (SOCIAL-2, boards H05c and H05d): the digits a code may hold,
 * when a sent code counts as expired, and the "m:ss" countdown words.
 * Who runs it: `npm test` (Vitest).
 */
import { describe, expect, it } from 'vitest';

import {
  codeDigits,
  isCodePastLifetime,
  logInCodeLifetimeSeconds,
  minutesAndSeconds,
} from './logInCode';

describe('codeDigits', () => {
  it('keeps only digits, up to six, so a pasted "123 456" or "Code: 123456" still fits', () => {
    expect(codeDigits('123 456')).toBe('123456');
    expect(codeDigits('Code: 1234567')).toBe('123456');
    expect(codeDigits('ab')).toBe('');
  });
});

describe('isCodePastLifetime', () => {
  it('counts a code as expired only after its hour has passed', () => {
    const sentAt = 1_000_000;
    const lifetimeMs = logInCodeLifetimeSeconds * 1000;
    expect(isCodePastLifetime(sentAt, sentAt + lifetimeMs - 1)).toBe(false);
    expect(isCodePastLifetime(sentAt, sentAt + lifetimeMs + 1)).toBe(true);
  });
});

describe('minutesAndSeconds', () => {
  it('writes the wait as m:ss', () => {
    expect(minutesAndSeconds(60)).toBe('1:00');
    expect(minutesAndSeconds(9)).toBe('0:09');
  });
});

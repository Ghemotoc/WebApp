/**
 * Unit tests for recordFromAddress (story S1-E11-42, criteria 3 and 4): which staff addresses are
 * one record, kept under Recent by kind and ID only.
 */
import { describe, expect, it } from 'vitest';

import { recordFromAddress } from './staffPreferences';

describe('recordFromAddress', () => {
  it('reads each kind of record page', () => {
    expect(recordFromAddress('/staff/users/6f1c')).toEqual({ kind: 'account', id: '6f1c' });
    expect(recordFromAddress('/staff/moderation/cases/R-123')).toEqual({
      kind: 'case',
      id: 'R-123',
    });
    expect(recordFromAddress('/staff/stories/abc')).toEqual({ kind: 'story', id: 'abc' });
    expect(recordFromAddress('/staff/support/42')).toEqual({ kind: 'ticket', id: '42' });
    expect(recordFromAddress('/staff/data-requests/d1')).toEqual({
      kind: 'data_request',
      id: 'd1',
    });
    expect(recordFromAddress('/staff/moderator-mail/M-7')).toEqual({ kind: 'mail', id: 'M-7' });
  });

  it('a list page or a page that is not one record is not remembered', () => {
    expect(recordFromAddress('/staff/users')).toBeNull();
    expect(recordFromAddress('/staff/users/')).toBeNull();
    expect(recordFromAddress('/staff/users/age-checks')).toBeNull();
    expect(recordFromAddress('/staff/users/invites')).toBeNull();
    expect(recordFromAddress('/staff/support/canned')).toBeNull();
    expect(recordFromAddress('/staff/data-requests/new')).toBeNull();
    expect(recordFromAddress('/staff/moderator-mail/new')).toBeNull();
    expect(recordFromAddress('/staff/audit-log')).toBeNull();
  });

  it('a deeper address, an ID over 64 characters or broken encoding is handled safely', () => {
    expect(recordFromAddress('/staff/users/6f1c/notes')).toBeNull();
    expect(recordFromAddress(`/staff/stories/${'a'.repeat(65)}`)).toBeNull();
    expect(recordFromAddress('/staff/support/50%')).toEqual({ kind: 'ticket', id: '50%' });
  });
});

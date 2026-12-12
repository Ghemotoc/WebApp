/**
 * Tests for calledNameOf() (PARENTNAME-1): parent emails call a member by pen name, else @username.
 */
import { describe, expect, it } from 'vitest';
import { calledNameOf } from './calledName';

describe('calledNameOf', () => {
  it('uses the name the database worked out', () => {
    expect(calledNameOf({ name: 'Maya Reads', handle: 'maya.reads' })).toBe('Maya Reads');
  });

  it('falls back to @username when the answer has no name', () => {
    expect(calledNameOf({ handle: 'maya.reads' })).toBe('@maya.reads');
    expect(calledNameOf({ name: '  ', handle: 'maya.reads' })).toBe('@maya.reads');
  });

  it('gives an empty text when neither came back', () => {
    expect(calledNameOf({})).toBe('');
  });
});

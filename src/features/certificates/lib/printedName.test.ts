/** Tests for printedNameOf (CERT-1): the pen name, or the @username without one. */
import { describe, expect, it } from 'vitest';

import { printedNameOf } from './printedName';

describe('printedNameOf', () => {
  it('a pupil with a pen name prints the pen name', () => {
    expect(printedNameOf({ handle: 'lia.writes', displayName: 'Lia Scrie' })).toBe('Lia Scrie');
  });

  it('a pupil without a pen name prints the @username', () => {
    expect(printedNameOf({ handle: 'lia.writes', displayName: 'lia.writes' })).toBe('@lia.writes');
  });
});

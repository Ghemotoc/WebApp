/**
 * Tests for isAtPageEnd (S1-E11-108): when the space past the page's edge takes the footer's
 * colour. The colours themselves are checked in a browser, e2e/footer-colour.spec.ts.
 */
import { describe, expect, it } from 'vitest';

import { isAtPageEnd } from './useFooterColourPastTheEnd';

describe('isAtPageEnd', () => {
  it('is true once the footer is on screen', () => {
    expect(isAtPageEnd(500, 844, 1200)).toBe(true);
  });

  it('is false while the footer is still below the window', () => {
    expect(isAtPageEnd(844, 844, 600)).toBe(false);
  });

  it('is false at the top of a short page that shows its footer at once', () => {
    expect(isAtPageEnd(500, 844, 0)).toBe(false);
  });

  it('is false while the top of a short page is pulled down', () => {
    expect(isAtPageEnd(560, 844, -60)).toBe(false);
  });
});

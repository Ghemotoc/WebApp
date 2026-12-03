/**
 * Tests for the remembered record page sections (story S1-E11-48): a change to one kind of page
 * keeps every other choice.
 */
import { describe, expect, it } from 'vitest';

import { withSectionsChanged } from './useRecordSections';

describe('withSectionsChanged', () => {
  it('closing a section on a case keeps the account page choices and other case sections', () => {
    const before = { case: { decide: true }, account: { notes: false } };
    expect(withSectionsChanged(before, 'case', { account_history: true })).toEqual({
      case: { decide: true, account_history: true },
      account: { notes: false },
    });
  });

  it('the first choice for a kind starts its own list', () => {
    expect(withSectionsChanged({}, 'story', { chapters: false })).toEqual({
      story: { chapters: false },
    });
  });

  it('a later choice for the same section wins', () => {
    expect(withSectionsChanged({ case: { decide: true } }, 'case', { decide: false })).toEqual({
      case: { decide: false },
    });
  });
});

/**
 * Test for quotationMarksOf (S1-E11-86): each language gets its own marks.
 */
import { describe, expect, it } from 'vitest';

import { quotationMarksOf } from './quotationMarks';

describe('quotation marks', () => {
  it('Romanian opens low and closes high; English and unlisted languages use the English marks', () => {
    expect(quotationMarksOf('ro')).toEqual({ opening: '„', closing: '”' });
    expect(quotationMarksOf('en')).toEqual({ opening: '“', closing: '”' });
    expect(quotationMarksOf('xx')).toEqual({ opening: '“', closing: '”' });
  });
});

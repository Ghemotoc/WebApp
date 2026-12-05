/**
 * Unit tests for the landing editor's word count (NEWLOOK-3b).
 * Who runs it: `npm test` (Vitest).
 */
import { describe, expect, it } from 'vitest';

import { countSketchWords } from './sketchWords';

describe('countSketchWords', () => {
  it('counts nothing in empty or blank text', () => {
    expect(countSketchWords('')).toBe(0);
    expect(countSketchWords('   \n  ')).toBe(0);
  });

  it('counts words across spaces and line breaks, with Romanian letters', () => {
    expect(countSketchWords('Era odată\n  o fată   în țară.')).toBe(6);
  });
});

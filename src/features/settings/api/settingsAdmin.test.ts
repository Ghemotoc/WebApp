/** Unit tests for the staff settings' errors (stories S1-E11-03 and S1-E18-16). */
import { describe, expect, it } from 'vitest';

import { settingsErrorFrom } from './settingsAdmin';

describe('settingsErrorFrom', () => {
  it('keeps the reason and the number it counts', () => {
    const error = settingsErrorFrom({
      code: '23514',
      message: '230 names are missing in this language.',
      hint: 'names_missing',
      details: '230',
    });
    expect(error).toMatchObject({ failure: 'invalid', reason: 'names_missing', count: 230 });
  });

  it('has no number when the detail is words or missing', () => {
    expect(settingsErrorFrom({ message: 'x', details: 'Failing row contains …' }).count).toBeNull();
    expect(settingsErrorFrom({ message: 'x' }).count).toBeNull();
  });
});

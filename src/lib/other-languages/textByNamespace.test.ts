/**
 * Tests for sorting a language's text files (story S1-E18-01).
 * What they call: textByNamespace() from ./textByNamespace.
 */
import { describe, expect, it } from 'vitest';

import { textByNamespace } from './textByNamespace';

describe('the texts of a language', () => {
  it('are named by their file', () => {
    const files = { '../../locales/sv/common.json': { save: 'Spara' } };

    expect(textByNamespace(files)).toEqual({ common: { save: 'Spara' } });
  });

  it('are none while the language has no files', () => {
    expect(textByNamespace({})).toEqual({});
  });
});

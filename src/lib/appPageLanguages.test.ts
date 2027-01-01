/**
 * Tests for the list of app pages with an address in every language (LANG-2, S1-E18-54).
 *
 * Who runs it: Vitest. What it checks: isAppPagePath().
 */
import { describe, expect, it } from 'vitest';

import { isAppPagePath } from './appPageLanguages';

describe('isAppPagePath', () => {
  it.each(['/prompts', '/discover/g/romance', '/forums', '/contact', '/legal/terms'])(
    '%s has a copy in every open language',
    (path) => {
      expect(isAppPagePath(path)).toBe(true);
    },
  );

  it.each(['/write', '/settings', '/forums/writing-craft', '/prompts-old'])(
    '%s has one address only',
    (path) => {
      expect(isAppPagePath(path)).toBe(false);
    },
  );
});

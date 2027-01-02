/** Tests for the texts of a page's first HTML in any language (stories S1-E18-02 and S1-E19-04). */
import { describe, expect, it } from 'vitest';

import { textsInLanguage } from './otherLanguageTexts';

describe('the texts of one file in a language', () => {
  it('reads a word that Romanian does not have yet in English', () => {
    const written = {
      en: { list: { title: 'Prompts', note: 'New every week' } },
      ro: { list: { title: 'Teme' } },
    };
    expect(textsInLanguage('ro-RO', 'hub', written)).toEqual({
      list: { title: 'Teme', note: 'New every week' },
    });
  });
});

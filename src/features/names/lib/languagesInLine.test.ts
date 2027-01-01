/** languagesInLine: how the languages of a name stand in one line (S1-E3-28). */
import { describe, expect, it } from 'vitest';

import { languagesInLine } from './languagesInLine';

describe('the languages of a name in one line', () => {
  it('keep both capitals in English and German', () => {
    expect(languagesInLine(['Danish', 'Norwegian'], 'en')).toBe('Danish, Norwegian');
    expect(languagesInLine(['Dänisch', 'Norwegisch'], 'de')).toBe('Dänisch, Norwegisch');
  });

  it('start with a small letter after the first one in the other languages', () => {
    expect(languagesInLine(['Danois', 'Norvégien'], 'fr')).toBe('Danois, norvégien');
    expect(languagesInLine(['Estniska', 'Älvdalska'], 'sv')).toBe('Estniska, älvdalska');
  });

  it('leave one language as it is', () => {
    expect(languagesInLine(['Daneză'], 'ro')).toBe('Daneză');
  });
});

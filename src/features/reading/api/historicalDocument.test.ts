/**
 * Tests for reading a historical document's facts from the database's answer (story HISTDOC-1,
 * board B25): what counts as one, and which per-work line the gate shows in each language.
 */
import { describe, expect, it } from 'vitest';

import { historicalDocumentOf, historicalViewLine } from './historicalDocument';

describe('a historical document from the database', () => {
  it('is nothing for a work that is not one', () => {
    expect(historicalDocumentOf(null)).toBeNull();
    expect(historicalDocumentOf({ kind: 'extremist_historical' })).toBeNull();
  });

  it('keeps the kind, year, wording version and the non-empty lines', () => {
    expect(
      historicalDocumentOf({
        kind: 'extremist_historical',
        year: 1925,
        views: { en: ' A line. ', ro: '', sv: 3 },
        text_version: '2026-12-18',
      }),
    ).toEqual({
      kind: 'extremist_historical',
      year: 1925,
      views: { en: 'A line.' },
      textVersion: '2026-12-18',
    });
  });

  it('shows the line in the interface language, else in English, else nothing', () => {
    const document = {
      kind: 'extremist_historical',
      year: null,
      views: { en: 'English line.', ro: 'Rândul român.' },
      textVersion: '2026-12-18',
    };
    expect(historicalViewLine(document, 'ro-RO')).toBe('Rândul român.');
    expect(historicalViewLine(document, 'sv')).toBe('English line.');
    expect(historicalViewLine({ ...document, views: {} }, 'en')).toBe('');
  });
});

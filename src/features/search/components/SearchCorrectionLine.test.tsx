/**
 * Tests for SearchCorrectionLine (SEARCH-2a, boards A08b and A08c): both links carry the words
 * they lead to, in English and Romanian.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { SearchCorrectionLine, type SearchCorrectionInfo } from './SearchCorrectionLine';

const correction: SearchCorrectionInfo = {
  kind: 'replace',
  typed: 'slat mine',
  suggestion: 'salt mine',
  typedAddress: '/search?q=slat+mine&exact=1',
  suggestionAddress: '/search?q=salt+mine',
};

describe('SearchCorrectionLine', () => {
  it('"Search for … instead" is a link named with the words as typed', () => {
    renderWithProviders(
      <MemoryRouter>
        <SearchCorrectionLine correction={correction} />
      </MemoryRouter>,
      'en',
    );
    const link = screen.getByRole('link', { name: 'slat mine' });
    expect(link.getAttribute('href')).toBe('/search?q=slat+mine&exact=1');
    expect(link.parentElement?.textContent).toBe('Search for slat mine instead');
  });

  it('"Did you mean …?" is a link named with the corrected words', () => {
    renderWithProviders(
      <MemoryRouter>
        <SearchCorrectionLine correction={{ ...correction, kind: 'offer' }} />
      </MemoryRouter>,
      'en',
    );
    const link = screen.getByRole('link', { name: 'salt mine' });
    expect(link.getAttribute('href')).toBe('/search?q=salt+mine');
  });

  it('the Romanian lines keep their links too', () => {
    renderWithProviders(
      <MemoryRouter>
        <SearchCorrectionLine correction={correction} />
        <SearchCorrectionLine correction={{ ...correction, kind: 'offer' }} />
      </MemoryRouter>,
    );
    expect(screen.getByRole('link', { name: 'slat mine' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'salt mine' })).toBeTruthy();
  });
});

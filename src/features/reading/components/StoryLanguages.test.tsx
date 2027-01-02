/**
 * Tests for the other languages of a story on its page (S1-E20-13): "Also in …" under the blurb
 * (AlsoInLine) and a classic's "Editions" (ClassicEditions).
 *
 * Who runs it: `npm test`. What it calls: the two components and lib/rememberedEdition.ts.
 */
import { fireEvent, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { StoryEdition } from '../api/editions';
import { readRememberedEdition } from '../lib/rememberedEdition';

import { AlsoInLine } from './AlsoInLine';
import { ClassicEditions } from './ClassicEditions';

/** One language of a book, with its address made from the code. */
function edition(languageCode: string, changes: Partial<StoryEdition> = {}): StoryEdition {
  return {
    languageCode,
    slug: `iliad-${languageCode}`,
    title: 'The Iliad',
    isOriginal: false,
    translatorName: null,
    isCurrent: false,
    chapterCode: null,
    ...changes,
  };
}

/** A Greek book read in English, also in French and Romanian. */
const editions = [
  edition('el', { isOriginal: true }),
  edition('en', { isCurrent: true, translatorName: 'Ana Vlad' }),
  edition('fr', { translatorName: 'Odette Quai' }),
  edition('ro'),
];

/** Draws one part of the page in English. */
function draw(part: React.ReactElement) {
  return renderWithProviders(<MemoryRouter>{part}</MemoryRouter>, 'en');
}

beforeEach(() => localStorage.clear());

describe('"Also in"', () => {
  it('names each other language once as a link, the original last', () => {
    const { container } = draw(<AlsoInLine editions={editions} />);
    expect(container).toHaveTextContent('Also in Français, Română, and Ελληνικά, the original');
    const addresses = screen.getAllByRole('link').map((link) => link.getAttribute('href'));
    expect(addresses).toEqual(['/s/iliad-fr', '/s/iliad-ro', '/s/iliad-el']);
  });

  it('remembers the language that a reader opens', () => {
    draw(<AlsoInLine editions={editions} />);
    fireEvent.click(screen.getByRole('link', { name: 'Français' }));
    expect(readRememberedEdition('iliad-el')).toBe('fr');
  });

  it('is not there for a story in one language', () => {
    draw(<AlsoInLine editions={[]} />);
    expect(screen.queryByText(/Also in/)).toBeNull();
  });
});

describe('"Editions" of a classic', () => {
  it('has a row for each language, and no link on the one being read', () => {
    draw(<ClassicEditions editions={editions} />);
    const rows = screen.getAllByRole('listitem').map((row) => row.textContent);
    expect(rows).toEqual([
      'ΕλληνικάOriginal',
      'EnglishTranslated by Ana VladReading now',
      'FrançaisTranslated by Odette Quai',
      'Română',
    ]);
    expect(screen.getAllByRole('link')).toHaveLength(3);
  });

  it('remembers the language that a reader opens', () => {
    draw(<ClassicEditions editions={editions} />);
    fireEvent.click(screen.getByRole('link', { name: /Română/ }));
    expect(readRememberedEdition('iliad-el')).toBe('ro');
  });

  it('is not there for a book in one language', () => {
    draw(<ClassicEditions editions={[]} />);
    expect(screen.queryByText('Editions')).toBeNull();
  });
});

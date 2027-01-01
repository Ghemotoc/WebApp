/** NameRows: the columns of a list follow the reading direction of its language (S1-E3-28). */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { NamesList } from '../api/characterNames';

import { NameRows } from './NameRows';

/** A list with one name, in a language with this code. */
function listIn(code: string, name: string): NamesList {
  return {
    language: { slug: 'a-language', code },
    letter: 'other',
    page: 1,
    pages: [],
    names: [{ name, meaning: null, meaning_language: 'en', is_uncertain: false }],
  } as unknown as NamesList;
}

describe('a list of names', () => {
  it.each([
    ['ar', 'آرون', 'rtl'],
    ['he', 'אבי', 'rtl'],
    ['ja', 'あき', null],
  ])('in the language %s has its first column where its readers start', (code, name, direction) => {
    render(
      <I18nextProvider i18n={createI18n('en')}>
        <MemoryRouter>
          <NameRows list={listIn(code, name)} />
        </MemoryRouter>
      </I18nextProvider>,
    );
    expect(screen.getByText(name)).toBeInTheDocument();
    expect(screen.getByRole('list').getAttribute('dir')).toBe(direction);
  });
});

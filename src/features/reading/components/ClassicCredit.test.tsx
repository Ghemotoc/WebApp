/**
 * The credit under a classic's blurb (S1-E11-16) and the one an open license asks for (S1-E5-40).
 */
import { screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { ClassicAuthor } from '../api/storyPage';

import { ClassicCredit } from './ClassicCredit';

/** A translated classic from Wikisource; each test changes what it is about. */
function authorWith(changes: Partial<ClassicAuthor>): ClassicAuthor {
  return {
    name: 'Odette Quai',
    diedYear: 1890,
    sourceTitle: 'The Lamp of the Quay',
    sourceUrl: 'https://en.wikisource.org/wiki/Lamp',
    translatorName: 'Mira Lane',
    firstPublishedYear: 1880,
    anthemKind: null,
    anthemFlag: null,
    ...changes,
  };
}

describe('the credit of a classic', () => {
  it('names the translator and links the license of an open-license translation', () => {
    const url = 'https://creativecommons.org/licenses/by/4.0/';
    renderWithProviders(
      <ClassicCredit author={authorWith({ translationLicence: { name: 'CC BY 4.0', url } })} />,
      'en',
    );
    const licence = screen.getByRole('link', { name: 'CC BY 4.0' });
    expect(licence).toHaveAttribute('href', url);
    expect(licence).toHaveAttribute('rel', 'nofollow ugc noopener');
    expect(licence.closest('p')).toHaveTextContent(
      'Translated by Mira Lane · License of the translation: CC BY 4.0 · Layout changed',
    );
  });

  it('says nothing more for any other translation', () => {
    renderWithProviders(<ClassicCredit author={authorWith({ translationLicence: null })} />, 'en');
    expect(screen.getByRole('link', { name: 'The Lamp of the Quay' })).toBeInTheDocument();
    expect(screen.queryByText(/Translated by/)).not.toBeInTheDocument();
  });

  it('shows a CC0 translation that names nobody by its license alone', () => {
    const translationLicence = {
      name: 'CC0 1.0',
      url: 'https://creativecommons.org/publicdomain/zero/1.0/',
    };
    renderWithProviders(
      <ClassicCredit author={authorWith({ translatorName: null, translationLicence })} />,
      'en',
    );
    const line = screen.getByRole('link', { name: 'CC0 1.0' }).closest('p');
    expect(line).toHaveTextContent(/^License of the translation: CC0 1.0$/);
  });
});

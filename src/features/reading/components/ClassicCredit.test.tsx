/**
 * The source and license rows of a classic (S1-E11-16) and the ones an open license asks for (S1-E5-40).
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

/** Draws the rows in their list, in English, and reads them as "label: value". */
function rowsOf(author: ClassicAuthor): string[] {
  renderWithProviders(
    <dl>
      <ClassicCredit author={author} />
    </dl>,
    'en',
  );
  return screen
    .getAllByRole('term')
    .map((term) => `${term.textContent}: ${term.nextElementSibling?.textContent}`);
}

describe('the credit of a classic', () => {
  it('names the translator and links the license of an open-license translation', () => {
    const url = 'https://creativecommons.org/licenses/by/4.0/';
    const rows = rowsOf(authorWith({ translationLicence: { name: 'CC BY 4.0', url } }));
    expect(rows).toEqual([
      'Translator: Mira Lane',
      'Source: The Lamp of the Quay',
      'License: CC BY-SA 4.0',
      'License of the translation: CC BY 4.0 · Layout changed',
    ]);
    const license = screen.getByRole('link', { name: 'CC BY 4.0' });
    expect(license).toHaveAttribute('href', url);
    expect(license).toHaveAttribute('rel', 'nofollow ugc noopener');
  });

  it('has no license of the translation for any other translation', () => {
    expect(rowsOf(authorWith({ translationLicence: null }))).toEqual([
      'Translator: Mira Lane',
      'Source: The Lamp of the Quay',
      'License: CC BY-SA 4.0',
    ]);
  });

  it('shows a CC0 translation that names nobody by its license alone', () => {
    const translationLicence = {
      name: 'CC0 1.0',
      url: 'https://creativecommons.org/publicdomain/zero/1.0/',
    };
    const rows = rowsOf(authorWith({ translatorName: null, translationLicence }));
    expect(rows).toContain('License of the translation: CC0 1.0');
  });

  it('says that a source is still to come', () => {
    const rows = rowsOf(authorWith({ translatorName: null, sourceTitle: null, sourceUrl: null }));
    expect(rows).toEqual(['Source: Source to be added.']);
  });
});

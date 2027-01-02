/**
 * Tests for a classic's author box (ANTHEM-FLAGS-1; DESIGN, 16 Dec 2026, 20:37 UTC, boards B09,
 * B21 and B24; S1-E20-13): the name, the year of death, the count in the library and the way to the
 * writer's page.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { afterEach, describe, expect, it } from 'vitest';

// The Romanian words for an unknown author, as the app has them from its first text.
import '@/lib/first-text/romanianFirstText';
import { renderWithProviders } from '@/test/renderWithProviders';

import type { ClassicAuthor } from '../api/storyPage';
import { ClassicAuthorCard } from './ClassicAuthorCard';

/** Ion Creangă with 12 works in the library, changed as each test needs. */
function author(changes: Partial<ClassicAuthor>): ClassicAuthor {
  return {
    name: 'Ion Creangă',
    diedYear: 1889,
    sourceTitle: null,
    sourceUrl: null,
    translatorName: null,
    firstPublishedYear: null,
    anthemKind: null,
    anthemFlag: null,
    classicsCount: 12,
    ...changes,
  };
}

afterEach(() => {
  document.documentElement.lang = '';
});

describe('a classic’s author box', () => {
  it('shows the name, the year of death and the count as a link to the author’s works', () => {
    renderWithProviders(
      <MemoryRouter>
        <ClassicAuthorCard author={author({})} />
      </MemoryRouter>,
      'en',
    );

    expect(screen.getByRole('heading', { name: 'The author' })).toBeInTheDocument();
    expect(screen.getByText('Ion Creangă')).toBeVisible();
    expect(screen.getByText('Died 1889')).toBeVisible();
    expect(screen.getByRole('link', { name: '12 classics' })).toHaveAttribute(
      'href',
      `/search/stories?q=${encodeURIComponent('Ion Creangă')}`,
    );
    // Lighter than a member's box: no Follow and no profile link.
    expect(screen.queryByRole('button', { name: /Follow/ })).toBeNull();
  });

  it('links to the author’s page when there is one, and the count is plain (S1-E5-17)', () => {
    renderWithProviders(
      <MemoryRouter>
        <ClassicAuthorCard author={author({ pageSlug: 'ion-creanga' })} />
      </MemoryRouter>,
      'en',
    );

    expect(screen.getByText('12 classics')).toBeVisible();
    expect(screen.getAllByRole('link')).toHaveLength(1);
    expect(screen.getByRole('link', { name: 'Open the writer’s page' })).toHaveAttribute(
      'href',
      '/authors/ion-creanga',
    );
  });

  it('writes a year before Christ the way people say it', () => {
    renderWithProviders(
      <MemoryRouter>
        <ClassicAuthorCard author={author({ name: 'Plato', diedYear: -348 })} />
      </MemoryRouter>,
      'en',
    );

    expect(screen.getByText('Died 348 BC')).toBeVisible();
  });

  it('leaves out the year for a living or unknown author and the count when it is unknown', () => {
    renderWithProviders(
      <MemoryRouter>
        <ClassicAuthorCard author={author({ diedYear: null, classicsCount: null })} />
      </MemoryRouter>,
      'en',
    );

    expect(screen.queryByText(/^Died/)).toBeNull();
    expect(screen.queryByRole('link')).toBeNull();
  });

  it('says it in Romanian with the right plural', () => {
    renderWithProviders(
      <MemoryRouter>
        <ClassicAuthorCard author={author({ classicsCount: 4 })} />
      </MemoryRouter>,
      'ro',
    );

    expect(screen.getByText('A murit în 1889')).toBeVisible();
    expect(screen.getByRole('link', { name: '4 clasice' })).toBeVisible();
  });

  it('translates a description but searches for it as the database writes it (S1-E18-29)', () => {
    document.documentElement.lang = 'ro';
    renderWithProviders(
      <MemoryRouter>
        <ClassicAuthorCard author={author({ name: 'Hindu scripture', diedYear: null })} />
      </MemoryRouter>,
      'ro',
    );

    expect(screen.getByText('Text sacru hindus')).toBeVisible();
    expect(screen.getByRole('link')).toHaveAttribute('href', '/search/stories?q=Hindu%20scripture');
  });
});

/**
 * Tests for one section of a legal page (S1-E14-01): the fold with a short version, the plain text
 * without one, and drafting notes that stay off the page.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { LegalSection } from '../lib/parseLegalDocument';

import { LegalSectionCard } from './LegalSectionCard';

/** Shows one section in English. */
function showSection(section: LegalSection) {
  return renderWithProviders(
    <MemoryRouter>
      <LegalSectionCard section={section} textLanguage="en" />
    </MemoryRouter>,
    'en',
  );
}

describe('LegalSectionCard', () => {
  it('folds the full text when the section has a short version', () => {
    showSection({ number: 1, title: 'Who we are', shortMarkdown: 'Short.', fullMarkdown: 'Long.' });
    expect(screen.getByRole('heading', { name: '1. Who we are' })).toBeInTheDocument();
    expect(screen.getByText('Short.')).toBeInTheDocument();
    expect(screen.getByText('Full text')).toBeInTheDocument();
  });

  it('shows the whole text at once when there is no short version', () => {
    showSection({ number: 5, title: 'Play fair', shortMarkdown: '', fullMarkdown: 'Don’t cheat.' });
    expect(screen.getByRole('heading', { name: '5. Play fair' })).toBeInTheDocument();
    expect(screen.getByText('Don’t cheat.')).toBeInTheDocument();
    expect(screen.queryByText('Full text')).toBeNull();
  });

  it('leaves out a note without a number', () => {
    showSection({ number: null, title: 'Proposed', shortMarkdown: '', fullMarkdown: 'A note.' });
    expect(screen.queryByText('A note.')).toBeNull();
  });
});

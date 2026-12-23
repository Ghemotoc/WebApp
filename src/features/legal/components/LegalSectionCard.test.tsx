/**
 * Tests for one section of a legal page (S1-E14-01): the fold with a short version, the plain text
 * without one, a part without a number, and drafting notes that stay off the page (S1-E14-10).
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { LegalSection } from '../lib/parseLegalDocument';

import { LegalSectionCard } from './LegalSectionCard';

/** A section of the approved text, for each test to fill in. */
const approved = { isDraftingNote: false, shortMarkdown: '' };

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
    showSection({
      ...approved,
      number: 1,
      title: 'Who we are',
      shortMarkdown: 'Short.',
      fullMarkdown: 'Long.',
    });
    expect(screen.getByRole('heading', { name: '1. Who we are' })).toBeInTheDocument();
    expect(screen.getByText('Short.')).toBeInTheDocument();
    expect(screen.getByText('Full text')).toBeInTheDocument();
  });

  it('shows the whole text at once when there is no short version', () => {
    showSection({ ...approved, number: 5, title: 'Play fair', fullMarkdown: 'Don’t cheat.' });
    expect(screen.getByRole('heading', { name: '5. Play fair' })).toBeInTheDocument();
    expect(screen.getByText('Don’t cheat.')).toBeInTheDocument();
    expect(screen.queryByText('Full text')).toBeNull();
  });

  it('shows a part without a number under its own heading', () => {
    showSection({
      ...approved,
      number: null,
      title: 'What we believe',
      fullMarkdown: 'Writers keep their work.',
    });
    expect(screen.getByRole('heading', { name: 'What we believe' })).toBeInTheDocument();
    expect(screen.getByText('Writers keep their work.')).toBeInTheDocument();
  });

  it('leaves out a drafting note', () => {
    showSection({
      number: null,
      title: 'Proposed additional sections',
      shortMarkdown: '',
      fullMarkdown: 'A note.',
      isDraftingNote: true,
    });
    expect(screen.queryByText('A note.')).toBeNull();
  });
});

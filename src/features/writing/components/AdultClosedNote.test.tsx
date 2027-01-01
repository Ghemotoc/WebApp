/**
 * Tests for AdultClosedNote (ADULT-18b): only a writer under 18 with a private 18+ story sees it.
 */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it, vi } from 'vitest';

import { useMyAgeBand, type AgeBand } from '@/features/account/hooks/useMyAgeBand';
import { createI18n } from '@/lib/i18n';

import type { MyStory } from '../api/stories';

import { AdultClosedNote } from './AdultClosedNote';

vi.mock('@/features/account/hooks/useMyAgeBand', () => ({ useMyAgeBand: vi.fn() }));

/** Draws the note for a writer of this age group and looks for its first sentence. */
function noteFor(ageBand: AgeBand | null, story: Pick<MyStory, 'rating' | 'visibility'>) {
  vi.mocked(useMyAgeBand).mockReturnValue(ageBand);
  render(
    <I18nextProvider i18n={createI18n('en')}>
      <AdultClosedNote story={story} />
    </I18nextProvider>,
  );
  return screen.queryByText(/Readers can't see this story now/);
}

describe('AdultClosedNote', () => {
  it('a writer of 17 with a private Adult story reads why nobody else sees it', () => {
    expect(noteFor('16_to_17', { rating: '18_plus', visibility: 'private' })).toBeInTheDocument();
  });

  it('an adult with a private Adult story sees no note', () => {
    expect(noteFor('18_plus', { rating: '18_plus', visibility: 'private' })).toBeNull();
  });

  it('while the age is not known no note is shown', () => {
    expect(noteFor(null, { rating: '18_plus', visibility: 'private' })).toBeNull();
  });

  it('a private story with a lower rating has no note', () => {
    expect(noteFor('16_to_17', { rating: '13_plus', visibility: 'private' })).toBeNull();
  });
});

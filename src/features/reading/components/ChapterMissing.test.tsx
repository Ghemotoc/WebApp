/**
 * What the reader says when a chapter stayed empty (S1-E4-01a, COUNTRY-1, S1-E5-51).
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { ChapterMissing } from './ChapterMissing';

const country = { isHere: false, isMissing: false };
vi.mock('@/features/country-block/hooks/useUnavailableHere', () => ({
  useUnavailableHere: () => ({ isHere: country.isHere, isSettled: true }),
}));
vi.mock('@/features/country-block/hooks/useCountryMissing', () => ({
  useCountryMissing: () => ({ isMissing: country.isMissing, isSettled: true }),
}));
vi.mock('../hooks/useStoryPreview', () => ({
  useStoryPreview: () => ({ hidden: null, isSettled: true }),
}));

/** Draws the page in English. */
function draw() {
  renderWithProviders(
    <MemoryRouter>
      <ChapterMissing storySlug="statia-meteo" chapterCode="abcdefgh" />
    </MemoryRouter>,
    'en',
  );
}

describe('ChapterMissing', () => {
  beforeEach(() => {
    country.isHere = false;
    country.isMissing = false;
  });

  it('says "try again" when the country isn’t known, and not that the book is closed here', () => {
    country.isMissing = true;
    draw();
    expect(screen.getByText('Couldn’t load this chapter. Try again.')).toBeVisible();
    expect(screen.queryByRole('heading')).toBeNull();
  });

  it('says the book isn’t available in this country when that is the reason', () => {
    country.isHere = true;
    draw();
    expect(
      screen.getByRole('heading', { name: 'This book isn’t available in this country' }),
    ).toBeVisible();
  });

  it('says the chapter isn’t available for every other reason, as before', () => {
    draw();
    expect(screen.getByRole('heading', { name: 'This chapter isn’t available' })).toBeVisible();
  });
});

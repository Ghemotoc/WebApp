/**
 * Tests for the genre in the footer's sentence (story S1-E18-05): it comes in the story's own language,
 * so a sentence in another language leaves it out. Who runs it: `npm test`.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { StoryFooterAbout } from './StoryFooterAbout';

/** The statement of a romance written in one language. */
function romanceIn(languageCode: string) {
  return {
    facts: {
      title: 'The Harbour',
      categorySlug: 'fiction',
      genre: 'Romance',
      writerName: 'Ana',
      languageCode,
      isMature: false,
    },
    blurb: '',
    writerHandle: 'ana',
  };
}

/** Draws the footer's sentence in the reader's language. */
function drawFooter(storyLanguage: string, readerLanguage: 'en' | 'ro') {
  renderWithProviders(
    <MemoryRouter>
      <StoryFooterAbout statement={romanceIn(storyLanguage)} />
    </MemoryRouter>,
    readerLanguage,
  );
}

describe('the sentence about the story in the footer', () => {
  it('names the genre when the story and the page are in the same language', () => {
    drawFooter('en', 'en');
    expect(screen.getByText(/romance story/)).toBeInTheDocument();
  });

  it('leaves the genre out when the story is in another language', () => {
    drawFooter('en', 'ro');
    expect(screen.getByText(/Citește gratuit/)).toBeInTheDocument();
    expect(screen.queryByText(/romance/i)).not.toBeInTheDocument();
  });
});

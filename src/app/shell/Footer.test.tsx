/**
 * Tests for the footer's line about AI (S1-E11-127; Robert, 31 Dec 2026): it stands on every page,
 * whatever words the page brings for the footer, and above the social links.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { Footer } from './Footer';

const aiPromise =
  "There's no AI here that writes for you, and we never use your stories to train one.";

describe('Footer', () => {
  it('says what the site does with AI under its own short line', () => {
    renderWithProviders(
      <MemoryRouter>
        <Footer />
      </MemoryRouter>,
      'en',
    );
    expect(screen.getByText(aiPromise)).toBeInTheDocument();
  });

  it('keeps the line on a page that brings its own words, such as a landing page', () => {
    renderWithProviders(
      <MemoryRouter>
        <Footer about={<p>Words of this page</p>} />
      </MemoryRouter>,
      'en',
    );
    const ownWords = screen.getByText('Words of this page');
    const promise = screen.getByText(aiPromise);
    // The promise comes after the page's words in reading order.
    expect(
      ownWords.compareDocumentPosition(promise) & Node.DOCUMENT_POSITION_FOLLOWING,
    ).toBeTruthy();
  });
});

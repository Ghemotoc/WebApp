/**
 * Tests for the footer's page summary (FOOTER-SEO-1): the row for the page, in the interface
 * language, with the site's name and the page's own words in their places.
 */
import { screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { brand } from '@/config/brand';
import { renderWithProviders } from '@/test/renderWithProviders';

import FooterPageSummary from './FooterPageSummary';

describe('FooterPageSummary', () => {
  it("shows the page's row with the site's name", () => {
    renderWithProviders(
      <FooterPageSummary pathname="/forums" isSignedIn={false} pageValues={null} />,
      'en',
    );
    expect(screen.getByText(new RegExp(`${brand.productName}`))).toBeInTheDocument();
    expect(screen.queryByText(/{{/)).toBeNull();
  });

  it("puts the page's words in the row", () => {
    const pageValues = {
      values: { threadTitle: 'Openings that hook', forumName: 'Writing craft' },
    };
    renderWithProviders(
      <FooterPageSummary pathname="/forums/writing-craft/3" isSignedIn pageValues={pageValues} />,
      'en',
    );
    expect(screen.getByText(/Openings that hook/)).toHaveTextContent(/Writing craft/);
  });

  it('speaks Romanian on a Romanian page', () => {
    renderWithProviders(
      <FooterPageSummary pathname="/ro/forums" isSignedIn={false} pageValues={null} />,
      'ro',
    );
    expect(screen.getByText(/forum/i).textContent).toMatch(/[ăâîșț]/);
  });
});

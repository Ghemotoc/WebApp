/**
 * Test for the About us page's email button (ABOUT-5; Robert, 22 Dec 2026, 20:26 UTC: it showed
 * the brackets of a Markdown link).
 * Calls: withBrandWords, as the page's data does, then HelpBandBlock.
 */
import { screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { brand } from '@/config/brand';
import type { LandingBlock, LandingContent } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { withBrandWords } from '../../lib/brandWords';

import { HelpBandBlock } from './HelpBandBlock';

/** The band as staff store it, with the address as a token. */
const storedWords = {
  heading: 'Made by a small team',
  body: 'Every bit of help counts.',
  ways: 'pen | Write | Publish a chapter.',
  button_label: 'Write to us at {{contactEmail}}',
};
const storedBand = {
  id: 'about-help',
  kind: 'help_band',
  en: storedWords,
  ro: storedWords,
} as LandingBlock;

describe('the About us email button', () => {
  it('shows the address in plain words and writes to it', () => {
    const page = withBrandWords({ blocks: [storedBand] } as unknown as LandingContent);
    renderWithProviders(<HelpBandBlock block={page.blocks[0] ?? storedBand} language="en" />, 'en');
    const button = screen.getByRole('link', { name: `Write to us at ${brand.contactEmail}` });
    expect(button).toHaveAttribute('href', `mailto:${brand.contactEmail}`);
  });
});

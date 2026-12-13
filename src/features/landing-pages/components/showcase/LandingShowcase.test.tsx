/**
 * Tests for LandingShowcase (bundle LANDING-CTA, boards A10d to A10g): the product picture beside
 * a landing page's title is one picture for screen readers, named by the description staff wrote,
 * and draws the CMS words of the kind staff picked.
 * Calls: LandingShowcase through renderWithProviders.
 */
import { screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { brand } from '@/config/brand';
import type { LandingBlock, LandingShowcaseKind } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingShowcase } from './LandingShowcase';

/**
 * A hero with a picture of one kind and the same words in both languages.
 *
 * @param showcase - the picture's kind, or undefined for none
 * @returns the hero block
 */
function heroWith(showcase: LandingShowcaseKind | undefined): LandingBlock {
  const words = {
    title: 'Title',
    showcase_alt: 'A picture of the product',
    showcase_label: 'Together › Mystery',
    showcase_status: '38 replies',
    showcase_title: 'Who is the forty-first voice?',
    showcase_text: 'First paragraph.\n\n> The line a reader stopped on.',
    showcase_lines: 'bookfox: Who is it?\n> inkwolf · Writer: Friday.',
    showcase_meta: '62% · the place is kept',
  };
  return { id: 'hero', kind: 'hero', showcase, en: words, ro: words };
}

describe('LandingShowcase', () => {
  it('draws nothing when the hero has no picture', () => {
    const { container } = renderWithProviders(
      <LandingShowcase hero={heroWith(undefined)} language="en" />,
      'en',
    );
    expect(container).toBeEmptyDOMElement();
  });

  it('is one picture named by the description, with the site address in its bar', () => {
    renderWithProviders(<LandingShowcase hero={heroWith('editor')} language="en" />, 'en');
    const picture = screen.getByRole('img', { name: 'A picture of the product' });
    expect(picture).toHaveTextContent(`${brand.siteDomain}/write`);
    expect(picture).toHaveTextContent('Who is the forty-first voice?');
    expect(picture).toHaveTextContent('Publish');
  });

  it('draws the reader in the night look with its progress', () => {
    renderWithProviders(<LandingShowcase hero={heroWith('reader')} language="en" />, 'en');
    const picture = screen.getByRole('img', { name: 'A picture of the product' });
    expect(picture.querySelector('[data-theme="night"]')).not.toBeNull();
    expect(picture).toHaveTextContent('The line a reader stopped on.');
    expect(picture).toHaveTextContent('62% · the place is kept');
  });

  it('puts the writer’s reply in a forum thread on the right', () => {
    renderWithProviders(<LandingShowcase hero={heroWith('forum')} language="en" />, 'en');
    const reply = screen.getByText('Friday.', { exact: false });
    expect(reply.closest('p')).toHaveClass('self-end');
    expect(screen.getByText('Who is it?', { exact: false }).closest('p')).toHaveClass('self-start');
  });

  it('lists the hand-ins of a class space as name and state rows', () => {
    renderWithProviders(<LandingShowcase hero={heroWith('class_space')} language="ro" />, 'ro');
    const names = screen.getAllByRole('term').map((term) => term.textContent);
    expect(names).toEqual(['bookfox', 'inkwolf · Writer']);
  });
});

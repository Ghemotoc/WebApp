/**
 * Tests for CmsMarkdown's quoted passages (story S1-E11-66).
 * What they prove: a quoted scene is a real blockquote in the story font with the paragraph gap of
 * the text around it and no line or box; a poem keeps its lines and stanzas; bold words and lists
 * inside a quote stay what they are.
 */
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { CmsMarkdown } from './CmsMarkdown';

/** Draws the Markdown and returns its one blockquote. */
function drawQuote(markdown: string, isArticle = false): HTMLElement {
  render(<CmsMarkdown markdown={markdown} language="en" isArticle={isArticle} />);
  return screen.getByRole('blockquote');
}

describe('CmsMarkdown quoted passages', () => {
  it('a quoted scene in a guide is set in, in the story font, with 20 px between paragraphs', () => {
    const quote = drawQuote('Before.\n\n> "Is it far?"\n>\n> "No."\n\nAfter.', true);

    expect(quote).toHaveClass('ps-6', 'font-story', 'text-story-ink', 'gap-5');
    expect(quote.querySelectorAll('p')).toHaveLength(2);
    expect(quote).not.toHaveTextContent('Before.');
  });

  it('a quote on a Help page keeps the 12 px gap of Help', () => {
    expect(drawQuote('> One.\n>\n> Two.')).toHaveClass('gap-3');
  });

  it('a quote has no line, edge or box', () => {
    expect(drawQuote('> One.', true).className).not.toMatch(/border|bg-|shadow|rounded/);
  });

  it('a poem keeps its lines and its stanzas', () => {
    const quote = drawQuote('> First line  \n> second line\n>\n> New stanza', true);

    const stanzas = quote.querySelectorAll('p');
    expect(stanzas).toHaveLength(2);
    expect(stanzas[0]?.querySelectorAll('br')).toHaveLength(1);
  });

  it('bold words and a list inside a quote stay bold and a list', () => {
    const quote = drawQuote('> **Ines** waits.\n>\n> - a ticket\n> - a coat', true);

    expect(quote.querySelector('strong')).toHaveTextContent('Ines');
    expect(quote.querySelectorAll('li')).toHaveLength(2);
  });

  it.each([
    [
      '12 px apart when each item opens in bold',
      '- **Want.** A seat.\n- **Fear.** The sea.',
      'gap-3',
    ],
    ['8 px apart otherwise', '- **Want.** A seat.\n- The sea.', 'gap-2'],
  ])('a guide’s list items stand %s (S1-E11-123)', (_name, markdown, gapClass) => {
    render(<CmsMarkdown markdown={markdown} language="en" isArticle />);
    expect(screen.getByRole('list')).toHaveClass(gapClass);
  });
});

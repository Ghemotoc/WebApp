/**
 * Unit tests for the home page headline's two lines (bundle LOGO-2; raspberry since NEWLOOK-3b,
 * italic since S1-E20-29).
 * Who runs it: `npm test` (Vitest).
 */
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { sentencesOf } from '@/lib/sentences';

import { HeadlineLines } from './HeadlineLines';

describe('HeadlineLines', () => {
  it('draws the first line in the heading colour and the second in raspberry italics, with no underline', () => {
    const { container } = render(
      <h1>
        <HeadlineLines first="Write freely." second="Get read." />
      </h1>,
    );
    expect(screen.getByText('Write freely.')).toHaveClass('text-ink-heading');
    expect(screen.getByText('Get read.')).toHaveClass('headline-accent');
    // The gold underline was a decorative SVG; nothing draws one now.
    expect(container.querySelector('svg')).toBeNull();
    // The heading still reads as one sentence.
    expect(screen.getByRole('heading')).toHaveTextContent('Write freely. Get read.');
  });

  it('puts each sentence of the first line on its own line (canvas Version 57)', () => {
    render(
      <h1>
        <HeadlineLines first="Read more. Write more." second="Talk about it." />
      </h1>,
    );
    expect(screen.getByText('Read more.')).toHaveClass('block', 'text-ink-heading');
    expect(screen.getByText('Write more.')).toHaveClass('block', 'text-ink-heading');
    expect(screen.getByText('Talk about it.')).toHaveClass('headline-accent');
    expect(screen.getByRole('heading')).toHaveTextContent('Read more. Write more. Talk about it.');
  });

  it('keeps a first line of one sentence whole, with its comma', () => {
    const texts = (line: string) => sentencesOf(line).map((sentence) => sentence.text);
    expect(texts('Write here, chapter by chapter')).toEqual(['Write here, chapter by chapter']);
    expect(texts('Citește mai mult. Scrie mai mult.')).toEqual([
      'Citește mai mult.',
      'Scrie mai mult.',
    ]);
    expect(new Set(sentencesOf('More. More.').map((sentence) => sentence.key)).size).toBe(2);
  });
});

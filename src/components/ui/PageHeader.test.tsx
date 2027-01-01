/**
 * Tests for PageHeader: the one way a member page starts (S1-E20-01). One h1, no label above it,
 * and a main action that a keyboard meets right after the title and its line.
 */
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { PageHeader } from './PageHeader';

/** True when the first element stands before the second one on the page. */
function standsBefore(first: HTMLElement, second: HTMLElement): boolean {
  return (
    (first.compareDocumentPosition(second) & Node.DOCUMENT_POSITION_FOLLOWING) ===
    Node.DOCUMENT_POSITION_FOLLOWING
  );
}

describe('PageHeader', () => {
  it('puts the main action after the title and its line, and before the search', () => {
    render(
      <PageHeader
        title="Together"
        line="Writing forums."
        action={<button type="button">Start a thread</button>}
      >
        <input aria-label="Search" />
      </PageHeader>,
    );
    const title = screen.getByRole('heading', { level: 1, name: 'Together' });
    const action = screen.getByRole('button', { name: 'Start a thread' });
    expect(standsBefore(title, screen.getByText('Writing forums.'))).toBe(true);
    expect(standsBefore(screen.getByText('Writing forums.'), action)).toBe(true);
    expect(standsBefore(action, screen.getByLabelText('Search'))).toBe(true);
  });

  it('a band holds the same single title and its card', () => {
    render(<PageHeader kind="band" title="Classics" line="Free." card={<p>A passage</p>} />);
    expect(screen.getAllByRole('heading')).toHaveLength(1);
    expect(standsBefore(screen.getByRole('heading'), screen.getByText('A passage'))).toBe(true);
  });

  it('leaves out the line and the facts when a page has none', () => {
    const { container } = render(<PageHeader title="Guides" />);
    expect(container.querySelectorAll('p')).toHaveLength(0);
  });

  it('can hold the focus when a page moves it to the title', () => {
    render(<PageHeader title="Results" titleRef={(title) => title?.focus()} />);
    expect(screen.getByRole('heading')).toHaveFocus();
  });
});

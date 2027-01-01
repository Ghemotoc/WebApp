/**
 * Tests for the three states of a card (S1-E20-08a): a screen reader hears that a card is loading
 * or didn't load, an empty place leads on, and a second press on Try again can't ask twice.
 */
import { act, fireEvent, render, screen, type RenderResult } from '@testing-library/react';
import type { ReactElement } from 'react';
import { I18nextProvider } from 'react-i18next';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';
import { PLACEHOLDER_DELAY_MS } from '@/lib/loading/useShowAfter';

import { CardEmpty } from './CardEmpty';
import { CardFailed } from './CardFailed';
import { CardLoading } from './CardLoading';

/** Draws a card with the English texts. */
function renderInEnglish(card: ReactElement): RenderResult {
  return render(<I18nextProvider i18n={createI18n('en')}>{card}</I18nextProvider>);
}

describe('CardLoading', () => {
  beforeEach(() => {
    vi.useFakeTimers();
  });
  afterEach(() => {
    vi.useRealTimers();
  });

  it('keeps its place silently at first, then shows the bars and says that it loads', () => {
    const { container } = renderInEnglish(<CardLoading />);
    // The status line is there from the start, so the words that arrive in it are read out.
    expect(screen.getByRole('status')).toBeEmptyDOMElement();
    expect(container.querySelector('.invisible')).not.toBeNull();
    act(() => {
      vi.advanceTimersByTime(PLACEHOLDER_DELAY_MS);
    });
    expect(screen.getByRole('status')).toHaveTextContent('Loading…');
    expect(container.querySelector('.invisible')).toBeNull();
  });

  it('draws as many rows as the list will have, hidden from a screen reader', () => {
    const { container } = renderInEnglish(<CardLoading kind="rows" rowCount={5} />);
    expect(container.querySelectorAll('li')).toHaveLength(5);
    expect(screen.queryByRole('listitem')).toBeNull();
  });

  it('draws a Tint’s place without an edge, like the Tint itself', () => {
    const { container } = renderInEnglish(<CardLoading kind="tint" />);
    expect(container.querySelector('.border-transparent')).not.toBeNull();
  });
});

describe('CardEmpty', () => {
  it('holds one sentence and one thing to do', () => {
    render(
      <CardEmpty
        title="Bookshelves"
        sentence="A bookshelf keeps stories together."
        action={<button type="button">Make a bookshelf</button>}
      />,
    );
    expect(screen.getByRole('heading', { level: 2, name: 'Bookshelves' })).toBeVisible();
    expect(screen.getByText('A bookshelf keeps stories together.')).toBeVisible();
    expect(screen.getAllByRole('button')).toHaveLength(1);
  });
});

describe('CardFailed', () => {
  it('is read out, says what to do and reads again when its button is pressed', () => {
    const readAgain = vi.fn();
    renderInEnglish(<CardFailed onTryAgain={readAgain} />);
    const message = screen.getByRole('alert');
    expect(message).toHaveTextContent('This part didn’t load');
    expect(message).toHaveTextContent('Check the connection and try again.');
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(readAgain).toHaveBeenCalledOnce();
  });

  it('can’t be pressed a second time while it reads again', () => {
    renderInEnglish(<CardFailed onTryAgain={vi.fn()} isTryingAgain />);
    expect(screen.getByRole('button', { name: 'Try again' })).toBeDisabled();
  });

  it('takes the page’s own words', () => {
    renderInEnglish(
      <CardFailed onTryAgain={vi.fn()} title="The list didn’t load" headingLevel={3} />,
    );
    expect(screen.getByRole('heading', { level: 3, name: 'The list didn’t load' })).toBeVisible();
  });
});

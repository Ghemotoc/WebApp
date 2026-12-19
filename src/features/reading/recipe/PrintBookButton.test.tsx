/**
 * Tests for printing a whole cookbook (COOK-4d, boards K05 and K07b): the Print the book button
 * says how many pages it prepares, then prints a title page, the contents with page numbers and
 * one page a recipe or how-to; the book leaves the page when printing ends, and a book that can't
 * be read says so.
 */
import { act, fireEvent, render, screen, waitFor } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { AppProviders } from '@/app/AppProviders';
import { createI18n } from '@/lib/i18n';

import PrintBookButton from './PrintBookButton';

const rpc = vi.fn();
vi.mock('@/lib/supabase', () => ({ getSupabaseClient: async () => ({ rpc }) }));

/** The Sunday Kitchen as cookbook_print() sends it: two recipes and a how-to. */
const sundayKitchenPrint = {
  title: 'The Sunday Kitchen',
  writer_handle: 'lia.writes',
  chapters: [
    {
      code: 'c2',
      number: 2,
      title: 'Sour cherry jam',
      layout: 'recipe',
      fields: {
        serves: { amount: 4 },
        prep_minutes: 20,
        cook_minutes: 60,
        ingredients: [{ item: 'sour cherries', quantity: 1, unit: 'kg' }],
        steps: [{ text: 'Stone the cherries.' }],
      },
    },
    {
      code: 'c3',
      number: 3,
      title: 'Polenta with cheese',
      layout: 'recipe',
      fields: { cook_minutes: 25, steps: [{ text: 'Stir.' }] },
    },
    {
      code: 'c4',
      number: 4,
      title: 'A kitchen stool',
      layout: 'how_to',
      fields: {
        total_minutes: 240,
        safety_notes: 'Wear goggles.',
        materials: [{ item: 'pine battens' }],
        steps: [{ text: 'Saw the legs.', check: 'all four the same length' }],
      },
    },
  ],
};

/** Draws the button in English for a book whose page lists three recipes and guides. */
function renderButton() {
  render(
    <AppProviders i18n={createI18n('en')}>
      <PrintBookButton storySlug="the-sunday-kitchen" chapterCount={3} />
    </AppProviders>,
  );
}

/** The print-only book in <body>, or null. */
function printedBook(): HTMLElement | null {
  return document.body.querySelector('.recipe-print-book');
}

describe('PrintBookButton', () => {
  beforeEach(() => {
    window.print = vi.fn();
  });
  afterEach(() => {
    rpc.mockReset();
  });

  it('prepares the pages, then prints the title page, the contents and one page a chapter', async () => {
    let answer: (value: unknown) => void = () => undefined;
    rpc.mockReturnValue(new Promise((resolve) => (answer = resolve)));
    renderButton();
    fireEvent.click(await screen.findByRole('button', { name: 'Print the book' }));
    expect(await screen.findByRole('button', { name: 'Preparing 5 pages' })).toBeDisabled();

    await act(async () => answer({ data: sundayKitchenPrint, error: null }));
    await waitFor(() => expect(window.print).toHaveBeenCalledTimes(1));
    expect(rpc).toHaveBeenCalledWith('cookbook_print', { story_slug: 'the-sunday-kitchen' });
    const book = printedBook();
    expect(book).toHaveTextContent('The Sunday Kitchen');
    expect(book).toHaveTextContent('3 recipes · 5 pages');
    // Contents: each title with its total time and the page it starts on (3, 4, 5).
    const rows = Array.from(book?.querySelectorAll('.recipe-print-contents tr') ?? []);
    expect(rows.map((row) => row.textContent)).toEqual([
      'Sour cherry jam1 h 20 min3',
      'Polenta with cheese25 min4',
      'A kitchen stool4 h5',
    ]);
    expect(book?.querySelectorAll('.recipe-print-page')).toHaveLength(5);
    expect(book).toHaveTextContent('The Sunday Kitchen · Recipe 2');
    expect(book).toHaveTextContent('The Sunday Kitchen · Guide 4');
    expect(book).toHaveTextContent('Safety notes: Wear goggles.');
    expect(book).toHaveTextContent('Check: all four the same length');
    expect(book).toHaveTextContent('/s/the-sunday-kitchen/c4');
  });

  it('takes the book out of the page when printing ends', async () => {
    rpc.mockResolvedValue({ data: sundayKitchenPrint, error: null });
    renderButton();
    fireEvent.click(await screen.findByRole('button', { name: 'Print the book' }));
    await waitFor(() => expect(printedBook()).not.toBeNull());
    // A browser fires afterprint only after print(), and the effect that calls print() adds the
    // listener first; waiting for print() keeps a slow runner from firing it before the listener.
    await waitFor(() => expect(window.print).toHaveBeenCalledTimes(1));
    act(() => {
      window.dispatchEvent(new Event('afterprint'));
    });
    expect(printedBook()).toBeNull();
    expect(screen.getByRole('button', { name: 'Print the book' })).toBeEnabled();
  });

  it('says so when the book can’t be read', async () => {
    rpc.mockResolvedValue({ data: null, error: null });
    renderButton();
    fireEvent.click(await screen.findByRole('button', { name: 'Print the book' }));
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'The book couldn’t be prepared for printing. Try again.',
    );
    expect(window.print).not.toHaveBeenCalled();
    expect(printedBook()).toBeNull();
  });
});

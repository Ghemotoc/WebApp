/**
 * Unit tests for AdultQuestionNotice (story S1-E10-15; Robert, 22 Dec 2026, 23:46 UTC): the clear
 * yes and no before a classic, and the ways to log in before a member's Adult work.
 */
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { fireEvent, render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { I18nextProvider } from 'react-i18next';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';
import { hasVisitorSaidAdult, resetVisitorAdultForTests } from '@/lib/visitorAdult';

import type { AdultGateAsk, ReaderChapter } from '../api/chapter';
import { AdultQuestionNotice } from './AdultQuestionNotice';

/** The parts of a chapter the notice reads. */
const chapter = {
  story: {
    slug: 'justine',
    title: 'Justine',
    languageCode: 'fr',
    writer: { handle: 'classics', displayName: 'Maria Test' },
  },
} as unknown as ReaderChapter;

/** Where the reader stood when the notice showed. */
const chapterAddress = '/s/justine/abcdefgh';

/**
 * Draws the notice at the chapter's address.
 *
 * @param gate - what get_chapter() asked
 * @returns the query client's refetch, to see whether the reads were asked again
 */
function renderNotice(gate: AdultGateAsk) {
  const queryClient = new QueryClient();
  const refetch = vi.spyOn(queryClient, 'invalidateQueries');
  render(
    <I18nextProvider i18n={createI18n('en')}>
      <QueryClientProvider client={queryClient}>
        <MemoryRouter initialEntries={[chapterAddress]}>
          <AdultQuestionNotice chapter={chapter} gate={gate} />
        </MemoryRouter>
      </QueryClientProvider>
    </I18nextProvider>,
  );
  return refetch;
}

describe('AdultQuestionNotice', () => {
  afterEach(() => {
    localStorage.clear();
    resetVisitorAdultForTests();
  });

  it('keeps a yes in this browser and asks for the chapter again', () => {
    const refetch = renderNotice('answer');

    fireEvent.click(screen.getByRole('button', { name: 'I’m 18 or over, show it' }));

    expect(hasVisitorSaidAdult()).toBe(true);
    expect(refetch).toHaveBeenCalled();
  });

  it('keeps the text closed after a no, saves nothing and leads back to the story', () => {
    const refetch = renderNotice('answer');

    fireEvent.click(screen.getByRole('button', { name: 'I’m under 18' }));

    expect(screen.getByRole('status')).toHaveTextContent(
      'This text is for older readers, so it stays closed.',
    );
    expect(screen.queryByRole('button', { name: 'I’m 18 or over, show it' })).toBeNull();
    expect(screen.getByRole('link', { name: 'Back to the story' })).toHaveAttribute(
      'href',
      '/s/justine',
    );
    expect(hasVisitorSaidAdult()).toBe(false);
    expect(refetch).not.toHaveBeenCalled();
  });

  it('offers a visitor on a member’s Adult work only to log in or join, and comes back here', () => {
    renderNotice('log_in');

    expect(
      screen.getByText('This story is for members of 18 and over. Log in or join free to read it.'),
    ).toBeVisible();
    const next = `?next=${encodeURIComponent(chapterAddress)}`;
    expect(screen.getByRole('link', { name: 'Log in' })).toHaveAttribute('href', `/sign-in${next}`);
    expect(screen.getByRole('link', { name: 'Join free' })).toHaveAttribute(
      'href',
      `/sign-up${next}`,
    );
    expect(screen.queryByRole('button')).toBeNull();
  });

  it('says that the law asks for an age check where it does', () => {
    renderNotice('check_log_in');

    expect(screen.getByText(/the law asks us to check your age/)).toBeVisible();
    expect(screen.getByRole('link', { name: 'Log in' })).toBeVisible();
    expect(screen.queryByRole('button')).toBeNull();
  });
});

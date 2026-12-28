/**
 * The reader's side of first readers (story S1-E3-24, boards D21c to D21e): the request, the
 * chapter with its three questions, a closed chapter, and the answers in the writer's Inbox. What
 * may be opened is decided in the database and tested in supabase/tests/database/715 and 716.
 */
import { fireEvent, screen, waitFor } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import {
  answersReceivedFrom,
  firstReadingFrom,
  SendingError,
  type FirstReading,
} from '../api/firstReading';
import type { useAnswersReceived } from '../hooks/useAnswersReceived';
import { leaveIfReported, type FirstReadingState } from '../hooks/useFirstReading';

import { AnswersFromReader } from './AnswersFromReader';
import { FirstReadingPage } from './FirstReadingPage';

const run = vi.fn<FirstReadingState['run']>();
let item: FirstReading | null = null;

const refresh = vi.fn<FirstReadingState['refresh']>();

vi.mock('../hooks/useFirstReading', async (original) => ({
  ...(await original<object>()),
  useFirstReading: () => ({
    item,
    isSignedIn: true,
    isKnown: true,
    loadFailed: false,
    run,
    refresh,
    isBusy: false,
  }),
}));

/** The copy of chapter 3, with a web address typed as plain words. */
const copyRow = {
  id: 'copy-1',
  title: 'The oranges',
  chapter: { position: 3 },
  language_code: 'en',
  body: 'The lift stopped. See https://example.com/lift for more.',
  word_count: 400,
  pictures_left_out: true,
  layout: 'prose',
  poem_alignment: null,
  show_line_numbers: false,
  questions: ['What stayed?', 'What was missing at www.example.com?', 'Which line?'],
};

/** An open item as the database answers it, with what a test changes. */
function itemWith(changes: Record<string, unknown> = {}): FirstReading | null {
  return firstReadingFrom({
    id: 'item-1',
    state: 'open',
    writer: { handle: 'teo_ink', display_name: 'Teo Ink' },
    story_title: 'Under the Lift',
    rating: 'all_ages',
    copy: copyRow,
    has_answered: false,
    answers: [],
    published: null,
    report_copy_id: 'copy-1',
    ...changes,
  });
}

/** Opens the page at the item's address. */
function openPage() {
  const router = createMemoryRouter(
    [
      { path: '/inbox/first-readers/:itemId', Component: FirstReadingPage },
      { path: '*', Component: () => null },
    ],
    { initialEntries: ['/inbox/first-readers/item-1'] },
  );
  renderWithProviders(<RouterProvider router={router} />, 'en');
  return router;
}

/** Every link on the page that leaves the site. */
function linksOut() {
  return screen
    .queryAllByRole('link')
    .filter((link) => /^https?:/.test(link.getAttribute('href') ?? ''));
}

beforeEach(() => {
  run.mockReset().mockResolvedValue(null);
  refresh.mockReset().mockResolvedValue(null);
});

describe('a chapter shared before it is published', () => {
  it('the request shows only the writer, the story and the rating before Read', async () => {
    item = itemWith({ state: 'asked', copy: null, report_copy_id: null });
    openPage();
    expect(
      screen.getByRole('heading', { level: 1, name: 'Read a chapter before it is published?' }),
    ).toBeInTheDocument();
    expect(screen.getByText('@teo_ink')).toBeInTheDocument();
    expect(screen.getByText('Under the Lift')).toBeInTheDocument();
    expect(screen.queryByText(/The lift stopped/)).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Read' }));
    await waitFor(() => expect(run).toHaveBeenCalledWith({ kind: 'read' }));
  });

  it('No thanks is saved, then the Inbox opens', async () => {
    item = itemWith({ state: 'asked', copy: null });
    const router = openPage();
    fireEvent.click(screen.getByRole('button', { name: 'No thanks' }));
    await waitFor(() => expect(router.state.location.pathname).toBe('/inbox'));
    expect(run).toHaveBeenCalledWith({ kind: 'decline' });
  });

  it('a request can be reported or its writer blocked before Read', () => {
    item = itemWith({ state: 'asked', copy: null, report_copy_id: 'copy-1' });
    openPage();
    expect(
      screen.getByRole('button', { name: 'Report the chapter from Teo Ink' }),
    ).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /^Block/ })).toBeInTheDocument();
  });

  it('a request is left once a report closed it, and stays when the dialog was only closed', async () => {
    const leave = vi.fn();
    refresh.mockResolvedValue(itemWith({ state: 'asked', copy: null }));
    await leaveIfReported({ refresh }, leave);
    expect(leave).not.toHaveBeenCalled();
    refresh.mockResolvedValue(itemWith({ state: 'closed', copy: null }));
    await leaveIfReported({ refresh }, leave);
    expect(leave).toHaveBeenCalledOnce();
  });

  it('the open chapter asks not to copy it, and one press stops the reading', () => {
    item = itemWith();
    openPage();
    expect(screen.getByRole('heading', { level: 1, name: 'The oranges' })).toBeInTheDocument();
    expect(
      screen.getByText(/This chapter isn’t published yet\. Don’t copy or share it\./),
    ).toBeInTheDocument();
    expect(screen.getAllByRole('button', { name: /^Report/ })).toHaveLength(2);
    expect(screen.getByRole('button', { name: /^Block/ })).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Stop reading' }));
    expect(run).toHaveBeenCalledWith({ kind: 'stop' });
  });

  it('a web address in the chapter, a question or an answer is never a link', () => {
    item = itemWith({
      has_answered: true,
      answers: [
        {
          id: 'answer-1',
          question_number: 1,
          question: 'What stayed at www.example.com?',
          body: 'See https://example.com/me',
        },
      ],
    });
    openPage();
    expect(screen.getByText(/https:\/\/example\.com\/lift/)).toBeInTheDocument();
    expect(screen.getByText('See https://example.com/me')).toBeInTheDocument();
    expect(linksOut()).toHaveLength(0);
  });

  it('three empty answers are refused beside the first box, one answer is enough', async () => {
    item = itemWith();
    openPage();
    const first = screen.getByRole('textbox', { name: 'What stayed?' });
    fireEvent.click(screen.getByRole('button', { name: 'Send answers' }));
    expect(first).toHaveAccessibleDescription('Write at least one answer.');
    expect(first).toHaveFocus();
    expect(run).not.toHaveBeenCalled();
    fireEvent.change(first, { target: { value: 'The oranges.' } });
    fireEvent.click(screen.getByRole('button', { name: 'Send answers' }));
    await waitFor(() =>
      expect(run).toHaveBeenCalledWith({
        kind: 'send',
        copyId: 'copy-1',
        answers: ['The oranges.', '', ''],
      }),
    );
  });

  it('answers that come too late say that the chapter is closed and keep the words', async () => {
    item = itemWith();
    run.mockResolvedValue(new SendingError('closed'));
    openPage();
    const first = screen.getByRole('textbox', { name: 'What stayed?' });
    fireEvent.change(first, { target: { value: 'The oranges.' } });
    fireEvent.click(screen.getByRole('button', { name: 'Send answers' }));
    expect(await screen.findByRole('alert')).toHaveTextContent(/This chapter is closed now/);
    expect(first).toHaveValue('The oranges.');
  });

  it('a closed chapter never says why, and can still be reported', () => {
    item = itemWith({ state: 'closed', copy: null, rating: null });
    openPage();
    expect(
      screen.getByRole('heading', { level: 1, name: 'This chapter is closed' }),
    ).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /^Report/ })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: /^Block/ })).toBeInTheDocument();
    expect(screen.queryByRole('link', { name: 'Read the published version' })).toBeNull();
  });

  it('a chapter that is published now leads to its page', () => {
    item = itemWith({
      state: 'closed',
      copy: null,
      published: { story_slug: 'under-the-lift', chapter_code: 'abcd1234' },
    });
    openPage();
    expect(screen.getByRole('link', { name: 'Read the published version' })).toHaveAttribute(
      'href',
      '/s/under-the-lift/abcd1234',
    );
  });

  it("someone else's item reads like one that is gone", () => {
    item = null;
    openPage();
    expect(screen.getByText('This request is closed.')).toBeInTheDocument();
  });
});

describe('the answers in the writer’s Inbox', () => {
  const received = answersReceivedFrom({
    reader: { handle: 'bookfox', display_name: 'Book Fox' },
    story_title: 'Under the Lift',
    chapter: { position: 4 },
    chapter_code: 'abcd1234',
    story_slug: 'under-the-lift',
    sent_at: '2026-12-11T10:00:00Z',
    answers: [
      {
        id: 'answer-1',
        question_number: 1,
        question: 'What stayed?',
        state: 'shown',
        body: 'The oranges.',
        reportable_until: null,
      },
      {
        id: 'answer-2',
        question_number: 2,
        question: 'What was missing?',
        state: 'deleted',
        body: null,
        reportable_until: '2026-12-25T10:00:00Z',
      },
    ],
  });

  it('each answer can be reported and deleted, a deleted one only reported', async () => {
    const remove = vi.fn(() => Promise.resolve(true));
    const answers = { remove, isRemoving: false } as unknown as ReturnType<
      typeof useAnswersReceived
    >;
    if (received === null) throw new Error('The test answers are empty.');
    const router = createMemoryRouter([
      { path: '*', Component: () => <AnswersFromReader received={received} answers={answers} /> },
    ]);
    renderWithProviders(<RouterProvider router={router} />, 'en');
    expect(screen.getByRole('link', { name: 'Open chapter 4' })).toHaveAttribute(
      'href',
      '/write/s/under-the-lift/c/abcd1234',
    );
    expect(screen.getByRole('button', { name: 'Report answer 1' })).toBeInTheDocument();
    expect(screen.getByRole('button', { name: 'Report answer 2' })).toBeInTheDocument();
    expect(screen.getByText(/It can be reported until .*25/)).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Delete answer 2' })).toBeNull();

    // Delete asks once more, because a deleted answer can't come back.
    fireEvent.click(screen.getByRole('button', { name: 'Delete answer 1' }));
    expect(remove).not.toHaveBeenCalled();
    fireEvent.click(screen.getByRole('button', { name: 'Delete answer' }));
    await waitFor(() => expect(remove).toHaveBeenCalledWith('answer-1'));
  });
});

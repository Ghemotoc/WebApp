/**
 * The writer's First readers page before and after sharing (story S1-E3-24, boards D21 and D21b):
 * what has to be there before anything is sent, and what the shared page offers. Who may be added
 * is decided in the database and tested in supabase/tests/database/715 and 716.
 */
import { fireEvent, screen, waitFor } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import {
  firstReadersPageFrom,
  FirstReadersError,
  type FirstReadersPageData,
} from '../api/firstReaders';
import type { FirstReadersState } from '../hooks/useFirstReaders';

import { SharedChapter } from './SharedChapter';
import { StartSharing } from './StartSharing';

const run = vi.fn<FirstReadersState['run']>();
const findPerson = vi.fn<FirstReadersState['findPerson']>();
const onDone = vi.fn();

/** Chapter 4 with two people who may be added, as the database answers it. */
function pageWith(changes: Record<string, unknown> = {}): FirstReadersPageData {
  const page = firstReadersPageFrom({
    problem: null,
    limit: 5,
    rating: 'all_ages',
    chapter: { code: 'abcd1234', position: 4 },
    story: { slug: 'under-the-lift', title: 'Under the Lift' },
    shared_at: null,
    has_changed: false,
    questions: null,
    people: [],
    suggestions: [{ handle: 'bookfox', display_name: 'Book Fox', follows: true }],
    ...changes,
  });
  if (page === null) throw new Error('The test page is empty.');
  return page;
}

/** A shared chapter with one reader who has answered. */
const sharedRow = {
  shared_at: '2026-12-11T10:00:00Z',
  questions: ['What stayed?', 'What was missing?', 'Which line?'],
  people: [
    {
      handle: 'bookfox',
      display_name: 'Book Fox',
      follows: true,
      id: 'row-1',
      is_reading: true,
      shared_at: '2026-12-11T10:00:00Z',
      answered_at: '2026-12-12T10:00:00Z',
      answers_id: 'answers-1',
    },
  ],
};

/** Shows one of the page's two states. */
function show(page: FirstReadersPageData) {
  const state = {
    page,
    isSignedIn: true,
    isKnown: true,
    loadFailed: false,
    run,
    findPerson,
    isBusy: false,
  } satisfies FirstReadersState;
  const shared = { page, state, unit: 'chapter', onDone } as const;
  renderWithProviders(
    <MemoryRouter>
      {page.sharedAt === null ? (
        <StartSharing {...shared} writerHandle="lia.writes" />
      ) : (
        <SharedChapter {...shared} />
      )}
    </MemoryRouter>,
    'en',
  );
}

/** Types a username and presses Add. */
function addPerson(handle: string) {
  fireEvent.change(screen.getByLabelText('Add by username'), { target: { value: handle } });
  fireEvent.click(screen.getByRole('button', { name: 'Add' }));
}

beforeEach(() => {
  vi.clearAllMocks();
  run.mockResolvedValue(null);
  findPerson.mockResolvedValue({ handle: 'bookfox', displayName: 'Book Fox', follows: true });
});

describe('before the chapter is shared', () => {
  it('asks for a person first and sends nothing', () => {
    show(pageWith());
    fireEvent.click(screen.getByRole('button', { name: 'Share chapter 4' }));
    expect(screen.getByText('Add at least one person.')).toBeVisible();
    expect(screen.getByLabelText('Add by username')).toHaveFocus();
    expect(run).not.toHaveBeenCalled();
  });

  it('asks for the rating to be confirmed, then shares with the people and the questions', async () => {
    show(pageWith());
    addPerson('@bookfox');
    fireEvent.click(await screen.findByRole('button', { name: 'Share chapter 4 with 1 person' }));
    const tick = screen.getByRole('checkbox', {
      name: '“Everyone” is the right rating for this chapter',
    });
    expect(tick).toHaveFocus();
    expect(tick).toHaveAccessibleDescription('Check the rating and select the box.');
    expect(run).not.toHaveBeenCalled();

    fireEvent.click(tick);
    fireEvent.click(screen.getByRole('button', { name: 'Share chapter 4 with 1 person' }));
    await waitFor(() => expect(onDone).toHaveBeenCalled());
    expect(run).toHaveBeenCalledWith({
      kind: 'share',
      handles: ['bookfox'],
      questions: [
        'What stayed with you?',
        'Where did you want more?',
        'Which line would you keep?',
      ],
    });
  });

  it('says the same about a username that can’t be added, whatever the reason', async () => {
    findPerson.mockResolvedValue(null);
    show(pageWith());
    addPerson('nobody_here');
    expect(await screen.findByText('@nobody_here can’t be added.')).toBeVisible();
  });

  it('needs words in each question', async () => {
    show(pageWith());
    addPerson('bookfox');
    await screen.findByRole('button', { name: 'Remove Book Fox' });
    fireEvent.change(screen.getByLabelText('Question 2'), { target: { value: ' ' } });
    fireEvent.click(screen.getByRole('button', { name: 'Share chapter 4 with 1 person' }));
    expect(screen.getByText('Write a question here.')).toBeVisible();
    expect(screen.getByLabelText('Question 2')).toHaveFocus();
    expect(run).not.toHaveBeenCalled();
  });

  it('shows why the database refused, and stays on the page', async () => {
    run.mockResolvedValue(new FirstReadersError('daily'));
    show(pageWith());
    addPerson('bookfox');
    fireEvent.click(await screen.findByRole('checkbox'));
    fireEvent.click(await screen.findByRole('button', { name: 'Share chapter 4 with 1 person' }));
    expect(
      await screen.findByText('This account has added 20 people today. Try again tomorrow.'),
    ).toBeVisible();
    expect(onDone).not.toHaveBeenCalled();
  });
});

describe('once the chapter is shared', () => {
  it('shows who answered and offers to stop', async () => {
    show(pageWith(sharedRow));
    expect(screen.getByRole('link', { name: 'Open answers from Book Fox' })).toHaveAttribute(
      'href',
      '/inbox?answers=answers-1',
    );
    expect(screen.queryByRole('button', { name: 'Share the new version' })).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Stop sharing' }));
    await waitFor(() => expect(run).toHaveBeenCalledWith({ kind: 'stop' }));
  });

  it('offers a new version once the draft has changed, with the rating to confirm again', async () => {
    show(pageWith({ ...sharedRow, has_changed: true }));
    fireEvent.click(screen.getByRole('button', { name: 'Share the new version' }));
    expect(run).not.toHaveBeenCalled();
    fireEvent.click(screen.getByRole('checkbox'));
    fireEvent.click(screen.getByRole('button', { name: 'Share the new version' }));
    await waitFor(() =>
      expect(run).toHaveBeenCalledWith({
        kind: 'share',
        handles: [],
        questions: sharedRow.questions,
      }),
    );
  });

  it('adds one more person at once', async () => {
    show(pageWith(sharedRow));
    fireEvent.click(screen.getByRole('button', { name: 'Add a person' }));
    addPerson('teo_ink');
    await waitFor(() => expect(run).toHaveBeenCalledWith({ kind: 'add', handle: 'teo_ink' }));
  });
});

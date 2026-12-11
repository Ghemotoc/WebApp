/**
 * Tests for the Finish account card (DOB-1b, board H17): the heading follows what is owed, a
 * missing part is said beside the date, a good date is saved as YYYY-MM-DD, and Keep reading
 * goes where the member was heading.
 */
import { fireEvent, screen, waitFor } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { FinishAccount } from '../api/finishAccount';

import { FinishAccountCard } from './FinishAccountCard';

/** What a member who joined with a year and confirmed the email owes. */
const dateOnly: FinishAccount = {
  needsBirthDate: true,
  needsEmail: false,
  email: 'lia@example.com',
  emailSentAt: null,
};

/** Opens the card at /finish-account, with a page to go on to. */
function openCard(finish: FinishAccount, saveDate = vi.fn(async () => 'active')) {
  const router = createMemoryRouter(
    [
      {
        path: '/finish-account',
        element: (
          <FinishAccountCard
            finish={finish}
            nextPath="/library"
            saveDate={saveDate}
            resend={vi.fn()}
          />
        ),
      },
      { path: '/library', element: <p>Library page</p> },
    ],
    { initialEntries: ['/finish-account'] },
  );
  renderWithProviders(<RouterProvider router={router} />, 'en');
  return saveDate;
}

describe('FinishAccountCard', () => {
  it('says two things while both are owed, one thing once a part is done', () => {
    openCard({ ...dateOnly, needsEmail: true, emailSentAt: new Date().toISOString() });
    expect(
      screen.getByRole('heading', { level: 2, name: 'Two things before posting' }),
    ).toBeInTheDocument();
    expect(screen.getByText(/Link sent to lia@example.com/)).toBeInTheDocument();
  });

  it('shows the email part as done, and asks only for the date', () => {
    openCard(dateOnly);
    expect(
      screen.getByRole('heading', { level: 2, name: 'One thing before posting' }),
    ).toBeInTheDocument();
    expect(screen.getByText('Email confirmed')).toBeInTheDocument();
    expect(screen.getByRole('group', { name: /Date of birth/ })).toBeInTheDocument();
  });

  it('says beside the date when a part is missing, and saves nothing', async () => {
    const saveDate = openCard(dateOnly);
    fireEvent.change(screen.getByLabelText('Day'), { target: { value: '14' } });
    fireEvent.click(screen.getByRole('button', { name: 'Save' }));
    expect(
      await screen.findByText('Fill in the day, the month and the year of birth.'),
    ).toBeInTheDocument();
    expect(saveDate).not.toHaveBeenCalled();
  });

  it('saves a good date as YYYY-MM-DD, then goes where the member was heading', async () => {
    const saveDate = openCard(dateOnly);
    fireEvent.change(screen.getByLabelText('Day'), { target: { value: '4' } });
    fireEvent.change(screen.getByLabelText('Month'), { target: { value: '3' } });
    fireEvent.change(screen.getByLabelText('Year'), { target: { value: '1990' } });
    fireEvent.click(screen.getByRole('button', { name: 'Save' }));
    await waitFor(() => expect(saveDate).toHaveBeenCalledWith('1990-03-04'));
    expect(await screen.findByText('Library page')).toBeInTheDocument();
  });

  it('Keep reading goes on without saving', async () => {
    const saveDate = openCard(dateOnly);
    fireEvent.click(screen.getByRole('button', { name: 'Keep reading' }));
    expect(await screen.findByText('Library page')).toBeInTheDocument();
    expect(saveDate).not.toHaveBeenCalled();
  });
});

/**
 * Tests for the "Report a bug" row on Contact us (bundle ABOUT-2, board J10).
 * Proves: a signed-in member sees the row while the trial_feedback flag is on, and pressing it
 * opens the same bug panel as the tab; the row is gone with the flag off or for a visitor.
 */
import { fireEvent, screen } from '@testing-library/react';
import type { ReactNode } from 'react';
import { useTranslation } from 'react-i18next';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { useSession } from '@/features/auth/hooks/useSession';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';
import { renderWithProviders } from '@/test/renderWithProviders';

import { registerContactTranslations } from '../registerContactTranslations';

import { ContactBugRow } from './ContactBugRow';

vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: vi.fn() }));
vi.mock('@/features/flags/hooks/useFeatureFlags', () => ({ useFeatureFlags: vi.fn() }));
// The panel itself is tested in BugReportPanel.test.tsx; here it only says it is open.
vi.mock('@/features/trial/components/BugReportPanel', () => ({
  BugReportPanel: ({ isOpen }: { isOpen: boolean }) =>
    isOpen ? <div role="dialog" aria-label="Report a bug panel" /> : null,
}));

/**
 * Sets who is signed in and whether the trial's feedback flag is on.
 *
 * @param visitor - a signed-in member or a signed-out visitor
 * @param flag - the trial_feedback flag
 */
function setUp(visitor: 'member' | 'signed out', flag: 'on' | 'off') {
  vi.mocked(useSession).mockReturnValue({
    userId: visitor === 'member' ? 'member-id' : null,
    isKnown: true,
  });
  vi.mocked(useFeatureFlags).mockReturnValue({
    isOn: (key: string, safeDefault: boolean) =>
      key === 'trial_feedback' ? flag === 'on' : safeDefault,
    isLoaded: true,
    hasFailed: false,
  });
}

/** The list around the row; it loads the contact words, as ContactPage does. */
function RowInList({ children }: { children: ReactNode }) {
  const { i18n } = useTranslation();
  registerContactTranslations(i18n);
  return <ul>{children}</ul>;
}

/** Draws the row inside a list, as ContactOtherWays does. */
function renderRow() {
  return renderWithProviders(
    <RowInList>
      <ContactBugRow
        rowClassName="row"
        renderWords={(title, line) => (
          <>
            <span>{title}</span>
            <span>{line}</span>
          </>
        )}
      />
    </RowInList>,
    'en',
  );
}

beforeEach(() => {
  vi.mocked(useSession).mockReset();
  vi.mocked(useFeatureFlags).mockReset();
});

describe('ContactBugRow', () => {
  it('shows a signed-in member the Report a bug row while the trial feedback is on, and opens the bug panel', async () => {
    setUp('member', 'on');
    renderRow();

    const row = screen.getByRole('button', { name: /Report a bug/ });
    expect(screen.getByText('Something not working? Tell us in a minute')).toBeInTheDocument();
    fireEvent.click(row);

    expect(await screen.findByRole('dialog', { name: 'Report a bug panel' })).toBeInTheDocument();
  });

  it('is gone once the trial feedback flag is off', () => {
    setUp('member', 'off');
    renderRow();

    expect(screen.queryByRole('button', { name: /Report a bug/ })).not.toBeInTheDocument();
  });

  it("isn't shown to a signed-out visitor, who has no account to answer", () => {
    setUp('signed out', 'on');
    renderRow();

    expect(screen.queryByRole('button', { name: /Report a bug/ })).not.toBeInTheDocument();
  });
});

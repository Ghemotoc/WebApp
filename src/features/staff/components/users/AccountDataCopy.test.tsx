/**
 * Unit tests for a banned person's data copy on the account page: every warning shows (S1-E13-10;
 * Vera, PRIVACY, 23 Dec 2026). The database decides which ones apply (pgTAP test 623).
 */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it } from 'vitest';

import type { StaffCopyCheck } from '@/features/account-copy/api/staffAccountCopy';
import { createI18n } from '@/lib/i18n';

import { registerStaffTranslations } from '../../registerStaffTranslations';

import { AccountDataCopy } from './AccountDataCopy';

/** Renders the section in English for an account with these reasons to check. */
function showCopy(checks: StaffCopyCheck[]) {
  const i18n = createI18n('en');
  registerStaffTranslations(i18n);
  render(
    <I18nextProvider i18n={i18n}>
      <AccountDataCopy
        state={{
          copy: {
            checks,
            maySend: true,
            isQueued: false,
            sentAt: null,
            expiresAt: null,
            openedAt: null,
            leftOut: [],
          },
          loadFailed: false,
          send: () => Promise.resolve(),
          isSending: false,
          hasSent: false,
          sendFailure: null,
        }}
      />
    </I18nextProvider>,
  );
}

describe('AccountDataCopy', () => {
  it('a case about a child does not hide that the address was never confirmed', () => {
    showCopy(['child_image', 'email_not_confirmed']);
    expect(screen.getByText(/case about a sexual image of a child/)).toBeInTheDocument();
    expect(screen.getByText(/email address was never confirmed/)).toBeInTheDocument();
  });

  it('shows no warning when the link leaves by itself', () => {
    showCopy([]);
    expect(screen.queryByText(/never confirmed|sexual image/)).not.toBeInTheDocument();
  });
});

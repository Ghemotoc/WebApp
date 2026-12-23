/**
 * Test for the row of other ways to log in: its name says which buttons are really shown
 * (stories S1-E2-09 and S1-E18-19). Who runs it: `npm test` (Vitest).
 */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { describe, expect, it, vi } from 'vitest';

import { registerAuthTranslations } from '@/features/auth/registerAuthTranslations';
import { createI18n } from '@/lib/i18n';

import { OtherWaysToLogIn } from './OtherWaysToLogIn';

/** The switches as they are on the live site: Apple is off. */
const flagsOn = [
  'social_login',
  'social_login_google',
  'social_login_microsoft',
  'social_login_discord',
];
vi.mock('@/features/flags/hooks/useFeatureFlags', () => ({
  useFeatureFlags: () => ({ isOn: (flagKey: string) => flagsOn.includes(flagKey) }),
}));

describe('the other ways to log in', () => {
  it('names the row after the buttons it shows, Discord included and Apple left out', () => {
    const i18n = createI18n('en');
    registerAuthTranslations(i18n);
    render(
      <I18nextProvider i18n={i18n}>
        <OtherWaysToLogIn onSignedIn={vi.fn()} />
      </I18nextProvider>,
    );
    const row = screen.getByRole('group', { name: /^Google, Microsoft,? or Discord$/ });
    expect(row).toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Continue with Apple' })).not.toBeInTheDocument();
  });
});

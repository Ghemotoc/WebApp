/**
 * Tests for ReservedNamesSection (story S1-E18-62): staff see which members' names hold a staff title,
 * with a link to the account.
 */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { MemoryRouter } from 'react-router';
import { expect, test } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { NameRulesState } from '../hooks/useNameRules';
import { registerSettingsTranslations } from '../registerSettingsTranslations';

import { ReservedNamesSection } from './ReservedNamesSection';

/** Draws the section in English with these members' names. */
function renderSection(namesLikeStaff: NameRulesState['namesLikeStaff']) {
  const i18n = createI18n('en');
  registerSettingsTranslations(i18n);
  const state = { names: [], namesLikeStaff, isChanging: false } as unknown as NameRulesState;
  render(
    <I18nextProvider i18n={i18n}>
      <MemoryRouter>
        <ReservedNamesSection state={state} />
      </MemoryRouter>
    </I18nextProvider>,
  );
}

test('staff open the account of a member whose name holds a staff title', async () => {
  renderSection([{ userId: 'member-1', kind: 'pen_name', name: '官方 小王' }]);
  expect(await screen.findByRole('link', { name: '官方 小王' })).toHaveAttribute(
    'href',
    '/staff/users/member-1',
  );
  expect(screen.getByText('· Pen name')).toBeInTheDocument();
});

test('the section says so when no member has such a name', async () => {
  renderSection([]);
  expect(await screen.findByText('No member’s name holds a staff title.')).toBeInTheDocument();
});

test('nothing is said about members while the names are read', async () => {
  renderSection(undefined);
  await screen.findByRole('list', { name: 'Reserved names' });
  expect(screen.queryByText('Members with a staff title')).toBeNull();
});

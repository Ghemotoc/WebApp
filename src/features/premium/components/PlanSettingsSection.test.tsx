/**
 * Tests for the plan's own line in Settings › Plan (story S1-E2-33; Robert, 28 Dec 2026: free Pro
 * starts "From the day plans open."). my_premium() is answered by a mocked hook.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { Premium } from '../api/premium';
import { useMyPremium } from '../hooks/usePremium';

import { PlanSettingsSection } from './PlanSettingsSection';

vi.mock('../hooks/usePremium', () => ({ useMyPremium: vi.fn() }));

/** Shows the Plan box to a member with this free Pro. */
function renderWith(freePro: Pick<Premium, 'proReason' | 'proUntil'>) {
  const premium = { openToAll: true, features: {}, freeLimits: {}, ...freePro } as Premium;
  vi.mocked(useMyPremium).mockReturnValue({ premium, loadFailed: false });
  renderWithProviders(
    <MemoryRouter>
      <PlanSettingsSection />
    </MemoryRouter>,
    'en',
  );
}

describe('PlanSettingsSection', () => {
  it('says that an early member’s free Pro starts when plans open, with no end date', () => {
    renderWith({ proReason: 'early_member', proUntil: null });
    expect(screen.getByText('Pro, free for 12 months')).toBeInTheDocument();
    expect(
      screen.getByText('Joined by 31 January 2027 · starts when plans open'),
    ).toBeInTheDocument();
  });

  it('says the same to a member who joined through an invitation', () => {
    renderWith({ proReason: 'invite_link', proUntil: null });
    expect(
      screen.getByText('Joined through an invitation · starts when plans open'),
    ).toBeInTheDocument();
  });

  it('shows the end date once plans are open', () => {
    renderWith({ proReason: 'invite_link', proUntil: '2029-06-01T10:00:00Z' });
    expect(screen.getByText(/^Joined through an invitation · until .*2029$/)).toBeInTheDocument();
  });

  it('names the Free plan for a member without free Pro', () => {
    renderWith({ proReason: null, proUntil: null });
    expect(screen.getByText('Free', { selector: 'p' })).toBeInTheDocument();
    expect(screen.queryByText(/starts when plans open/)).not.toBeInTheDocument();
  });

  it('sends the member to the Plans page to compare the plans', () => {
    renderWith({ proReason: null, proUntil: null });
    expect(screen.getByRole('link', { name: 'Compare plans' })).toHaveAttribute('href', '/c/plans');
    expect(screen.queryByRole('table')).not.toBeInTheDocument();
  });
});

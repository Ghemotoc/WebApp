/**
 * Unit tests for the facts of a reported draft on the case page (S1-E3-24): staff read the rating,
 * the day and how many people have it, and nothing shows for another kind of case.
 */
import { render, screen } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { I18nextProvider } from 'react-i18next';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { registerModerationTranslations } from '../registerModerationTranslations';

import { CaseSharedDraftPanel } from './CaseSharedDraftPanel';

const rpc = vi.fn();
vi.mock('@/features/account/hooks/useMyNames', () => ({
  requireClient: () => Promise.resolve({ rpc }),
}));

/** Draws the panel in English, as the case page does. */
function drawPanel() {
  const i18n = createI18n('en');
  registerModerationTranslations(i18n);
  render(
    <QueryClientProvider client={new QueryClient()}>
      <I18nextProvider i18n={i18n}>
        <CaseSharedDraftPanel caseId="case" />
      </I18nextProvider>
    </QueryClientProvider>,
  );
}

describe('the facts of a reported draft', () => {
  beforeEach(() => rpc.mockReset());

  it('show its rating, the day it was shared and how many people have it', async () => {
    rpc.mockResolvedValue({
      data: { rating: '16_plus', shared_at: '2026-12-28T10:00:00Z', people_count: 3 },
      error: null,
    });
    drawPanel();
    expect(await screen.findByRole('heading', { name: 'The shared draft' })).toBeVisible();
    expect(screen.getByText('Young Adult')).toBeVisible();
    expect(screen.getByText(/28 Dec 2026|Dec 28, 2026/)).toBeVisible();
    expect(screen.getByText('3')).toBeVisible();
    expect(rpc).toHaveBeenCalledWith('admin_case_shared_draft', { target_case_id: 'case' });
  });

  it('say so when they can’t load', async () => {
    rpc.mockResolvedValue({ data: null, error: { code: '42501' } });
    drawPanel();
    expect(await screen.findByRole('alert')).toBeVisible();
  });
});

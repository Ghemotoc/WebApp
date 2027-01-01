/**
 * The hub's tools (S1-E21-02): "Cover in Canva" shows only while the canva_covers switch is on.
 * Who runs it: npm test. What is faked: the feature switches.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { HubTools } from './HubTools';

const switches = vi.hoisted(() => ({ isCanvaOn: false }));
vi.mock('@/features/flags/hooks/useFeatureFlags', () => ({
  useFeatureFlags: () => ({ isOn: () => switches.isCanvaOn }),
}));

/** Draws the tools and returns where each link goes. */
function toolAddresses(): (string | null)[] {
  renderWithProviders(
    <MemoryRouter>
      <HubTools />
    </MemoryRouter>,
    'en',
  );
  return screen.getAllByRole('link').map((link) => link.getAttribute('href'));
}

describe('the tools on the hub', () => {
  it('leaves out the Canva cover while its switch is off', () => {
    switches.isCanvaOn = false;
    expect(toolAddresses()).not.toContain('/write');
  });

  it('shows the Canva cover once its switch is on', () => {
    switches.isCanvaOn = true;
    expect(toolAddresses()).toContain('/write');
  });
});

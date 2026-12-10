/**
 * Unit tests for the ad pause in a page's ad slot (ADS-PAUSE; Robert, 9 Dec 2026: no ads until
 * about 1,000 members post regularly, and the ad placeholders come off the website).
 *
 * What it proves: while ads are paused, a slot draws nothing, holds no empty space and never asks
 * for ads; once the pause is off, the same slot draws its ad again.
 * Mocks: useAdsPaused (the flag) and usePageAds (the server's answer), so no database is needed.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import type { PageAdSlot as PageAdSlotData } from '@/schemas/ads';
import { renderWithProviders } from '@/test/renderWithProviders';

import { PageAdSlot } from './PageAdSlot';

/** Whether the flag says ads are paused, per test. */
let areAdsPaused = true;
/** How many times the slot asked the server for ads. */
const askedForAds = vi.fn();

/** One wide slot filled with our own "Start writing" ad, as page_ads() answers it. */
const filledSlot: PageAdSlotData = {
  slot_key: 'discover_1',
  position: 1,
  format: 'wide',
  matched: {},
  ad: {
    key: 'write',
    label: 'house',
    kind: 'write',
    page_slug: null,
    title_ro: null,
    title_en: null,
  },
};

vi.mock('../hooks/useAdsPaused', () => ({ useAdsPaused: () => areAdsPaused }));
vi.mock('../hooks/usePageAds', () => ({
  usePageAds: () => {
    askedForAds();
    return { isPending: false, data: [filledSlot] };
  },
}));

/** Draws one slot of Read, as Discover places it. */
function renderSlot() {
  return renderWithProviders(
    <MemoryRouter>
      <PageAdSlot pageKey="discover" position={1} className="ad-slot-under-test" />
    </MemoryRouter>,
    'en',
  );
}

describe('PageAdSlot while ads are paused', () => {
  beforeEach(() => {
    askedForAds.mockClear();
  });

  it('draws nothing and never asks for ads while ads are paused', () => {
    areAdsPaused = true;
    const { container } = renderSlot();
    expect(container.querySelector('.ad-slot-under-test')).toBeNull();
    expect(screen.queryByRole('complementary')).toBeNull();
    expect(askedForAds).not.toHaveBeenCalled();
  });

  it('draws its ad again once the pause is switched off', () => {
    areAdsPaused = false;
    renderSlot();
    expect(screen.getByRole('complementary')).toBeInTheDocument();
    expect(askedForAds).toHaveBeenCalled();
  });
});

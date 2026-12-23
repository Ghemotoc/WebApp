/**
 * Tests for sending the device's time zone (S1-E7-04). What the database accepts is pgTAP 630.
 */
import { renderHook, waitFor } from '@testing-library/react';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { saveMyTimeZone } from '../api/timeZone';
import { useSaveTimeZone } from './useSaveTimeZone';

vi.mock('@/features/flags/hooks/useFeatureFlags', () => ({ useFeatureFlags: vi.fn() }));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: vi.fn(async () => ({})) }));
vi.mock('@/lib/local-time', () => ({ deviceTimeZone: () => 'Europe/Stockholm' }));
vi.mock('../api/timeZone', () => ({ saveMyTimeZone: vi.fn(async () => undefined) }));

/** Turns the switch on or off for the next render. */
function setSwitch(isOn: boolean) {
  vi.mocked(useFeatureFlags).mockReturnValue({
    isOn: () => isOn,
  } as unknown as ReturnType<typeof useFeatureFlags>);
}

describe('useSaveTimeZone', () => {
  beforeEach(() => vi.mocked(saveMyTimeZone).mockClear());

  it('sends the zone once for a signed-in member', async () => {
    setSwitch(true);
    const { rerender } = renderHook(() => useSaveTimeZone('member-1'));
    rerender();
    await waitFor(() => expect(saveMyTimeZone).toHaveBeenCalledTimes(1));
    expect(saveMyTimeZone).toHaveBeenCalledWith({}, 'Europe/Stockholm');
  });

  it('sends nothing for a visitor, or while the switch is off', async () => {
    setSwitch(true);
    renderHook(() => useSaveTimeZone(null));
    setSwitch(false);
    renderHook(() => useSaveTimeZone('member-1'));
    await Promise.resolve();
    expect(saveMyTimeZone).not.toHaveBeenCalled();
  });
});

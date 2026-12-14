/**
 * Unit tests for Settings › Appearance (bundle G2 THEMES). Who runs it: `npm test` (Vitest). There
 * is no database here, so a change is kept on this device, as for someone signed out.
 */
import { fireEvent, screen } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { readHighContrastChoice } from '@/lib/highContrast';
import { isLookPickerOn, type YearRoundLook } from '@/lib/looks';
import { readLessMotionChoice } from '@/lib/motion';
import { renderWithProviders } from '@/test/renderWithProviders';

import { getAppearance, replaceAppearance } from '../lib/appearanceStore';

import { AppearanceSettingsSection } from './AppearanceSettingsSection';
import { LookTiles } from './LookTiles';

afterEach(() => {
  replaceAppearance({
    mode: 'device',
    look: 'lilac',
    isLessMotionOn: false,
    isHighContrastOn: false,
  });
  window.localStorage.clear();
  vi.unstubAllGlobals();
});

describe('AppearanceSettingsSection', () => {
  it('offers no theme tiles while the new themes are on their way: main look and Night only', () => {
    // NEWLOOK-1a (Robert, 4 Dec 2026, 21:18 UTC): the picker is the main look plus Night.
    expect(isLookPickerOn).toBe(false);
    renderWithProviders(<AppearanceSettingsSection />, 'en');
    expect(screen.queryByRole('group', { name: 'Theme' })).not.toBeInTheDocument();
    expect(screen.getByRole('radio', { name: 'Night' })).toBeInTheDocument();
  });

  it('keeps the six theme tiles working for when they come back', () => {
    // The tiles stay in the code (LookTiles) so turning isLookPickerOn back on brings them back.
    let picked: YearRoundLook = 'lilac';
    renderWithProviders(<LookTiles picked={picked} onPick={(look) => (picked = look)} />, 'en');
    expect(
      screen.getAllByRole('radio', { name: /mist|sorbet|glass|butter|floss|cream/i }),
    ).toHaveLength(6);
    expect(screen.getByRole('radio', { name: 'Lilac mist' })).toBeChecked();
    fireEvent.click(screen.getByRole('radio', { name: 'Peach sorbet' }));
    expect(picked).toBe('sorbet');
  });

  it('changes the mode from the Mode group', () => {
    renderWithProviders(<AppearanceSettingsSection />, 'en');
    fireEvent.click(screen.getByRole('radio', { name: 'Night' }));
    expect(getAppearance().mode).toBe('night');
  });

  it('has no seasonal themes switch any more', () => {
    renderWithProviders(<AppearanceSettingsSection />, 'en');
    expect(screen.queryByRole('switch', { name: /seasonal/i })).not.toBeInTheDocument();
  });

  it('keeps Less motion off until the member turns it on, then remembers it', () => {
    renderWithProviders(<AppearanceSettingsSection />, 'en');
    const lessMotion = screen.getByRole('switch', { name: 'Less motion' });
    expect(lessMotion).toHaveAttribute('aria-checked', 'false');
    fireEvent.click(lessMotion);
    expect(lessMotion).toHaveAttribute('aria-checked', 'true');
    expect(getAppearance().isLessMotionOn).toBe(true);
    expect(readLessMotionChoice()).toBe(true);
    fireEvent.click(lessMotion);
    expect(lessMotion).toHaveAttribute('aria-checked', 'false');
    expect(readLessMotionChoice()).toBe(false);
  });

  it('shows Less motion as on, and says why, on a device that already asks for it', () => {
    vi.stubGlobal(
      'matchMedia',
      vi.fn().mockReturnValue({
        matches: true,
        addEventListener: vi.fn(),
        removeEventListener: vi.fn(),
      }),
    );
    renderWithProviders(<AppearanceSettingsSection />, 'en');
    const lessMotion = screen.getByRole('switch', { name: 'Less motion' });
    expect(lessMotion).toHaveAttribute('aria-checked', 'true');
    expect(lessMotion).toBeDisabled();
    expect(screen.getByText(/This device already asks for less motion/)).toBeInTheDocument();
    // The member's own choice is untouched: it is the device that asks.
    expect(getAppearance().isLessMotionOn).toBe(false);
  });

  it('keeps High contrast off until the member turns it on, then remembers it', () => {
    renderWithProviders(<AppearanceSettingsSection />, 'en');
    const highContrast = screen.getByRole('switch', { name: 'High contrast' });
    expect(highContrast).toHaveAttribute('aria-checked', 'false');
    expect(highContrast).toHaveAccessibleDescription(/Plain white pages \(black at night\)/);
    fireEvent.click(highContrast);
    expect(highContrast).toHaveAttribute('aria-checked', 'true');
    expect(getAppearance().isHighContrastOn).toBe(true);
    expect(readHighContrastChoice()).toBe(true);
    fireEvent.click(highContrast);
    expect(highContrast).toHaveAttribute('aria-checked', 'false');
    expect(readHighContrastChoice()).toBe(false);
  });

  it('leaves the picked theme alone when High contrast goes on', () => {
    // A theme picked before the picker was hidden (NEWLOOK-1a) stays on the account.
    replaceAppearance({
      mode: 'device',
      look: 'seaglass',
      isLessMotionOn: false,
      isHighContrastOn: false,
    });
    renderWithProviders(<AppearanceSettingsSection />, 'en');
    fireEvent.click(screen.getByRole('switch', { name: 'High contrast' }));
    expect(getAppearance().look).toBe('seaglass');
  });

  it('shows High contrast as on, and says why, on a device that already asks for it', () => {
    vi.stubGlobal(
      'matchMedia',
      vi.fn().mockReturnValue({
        matches: true,
        addEventListener: vi.fn(),
        removeEventListener: vi.fn(),
      }),
    );
    renderWithProviders(<AppearanceSettingsSection />, 'en');
    const highContrast = screen.getByRole('switch', { name: 'High contrast' });
    expect(highContrast).toHaveAttribute('aria-checked', 'true');
    expect(highContrast).toBeDisabled();
    expect(screen.getByText(/This device already asks for more contrast/)).toBeInTheDocument();
    // The member's own choice is untouched: it is the device that asks.
    expect(getAppearance().isHighContrastOn).toBe(false);
  });

  it('is in Romanian with ș and ț', () => {
    expect.hasAssertions();
    renderWithProviders(<AppearanceSettingsSection />, 'ro');
    expect(screen.getByRole('switch', { name: 'Mai puțină mișcare' })).toBeInTheDocument();
    expect(screen.getByRole('switch', { name: 'Contrast ridicat' })).toBeInTheDocument();
    expect(screen.getByText(/Modul de noapte păstrează culoarea temei/)).toBeInTheDocument();
  });
});

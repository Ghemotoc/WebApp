/**
 * Tests for the footer's social row (SOCIAL-FOOT-1, board J36): the four networks in Robert's
 * order, read from the brand list, each a plain link to a new tab with a spoken name.
 */
import { screen, within } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { brand } from '@/config/brand';
import { footerSocialProfiles } from '@/config/footerSocialProfiles';
import { brandSocialProfiles } from '@/config/socialProfiles';
import { renderWithProviders } from '@/test/renderWithProviders';

import FooterSocialLinks from './FooterSocialLinks';

describe('FooterSocialLinks', () => {
  it('shows TikTok, Instagram, YouTube and X in that order and nothing else', () => {
    expect(footerSocialProfiles.map((link) => link.network)).toEqual([
      'tiktok',
      'instagram',
      'youtube',
      'x',
    ]);
  });

  it('takes every address from the brand list, never from the component', () => {
    for (const link of footerSocialProfiles) {
      const profile = brandSocialProfiles.find((entry) => entry.network === link.network);
      expect(link.url).toBe(profile?.url);
    }
  });

  it('draws each one as a plain link to a new tab, named for the network', () => {
    renderWithProviders(<FooterSocialLinks footerRef={{ current: null }} />, 'en');
    const list = screen.getByRole('list');
    const links = within(list).getAllByRole('link');
    expect(links).toHaveLength(4);
    const instagram = screen.getByRole('link', {
      name: `${brand.productName} on Instagram (opens in a new tab)`,
    });
    expect(instagram).toHaveAttribute('target', '_blank');
    expect(instagram).toHaveAttribute('rel', 'me noopener');
  });

  it('names the links in Romanian too', () => {
    renderWithProviders(<FooterSocialLinks footerRef={{ current: null }} />, 'ro');
    expect(
      screen.getByRole('link', {
        name: `${brand.productName} pe TikTok (se deschide într-o filă nouă)`,
      }),
    ).toBeInTheDocument();
  });
});

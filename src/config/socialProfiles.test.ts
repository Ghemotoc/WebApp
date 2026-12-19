/**
 * Tests for the official social profiles list (SEO-SAMEAS-1, BRAND-HANDLE-1).
 */
import { describe, expect, it } from 'vitest';

import { brandDefaults } from './brand';
import { brandSocialProfiles } from './socialProfiles';

describe('brandSocialProfiles', () => {
  it('lists each social network once, every profile on an https address', () => {
    const networks = brandSocialProfiles.map((profile) => profile.network);
    expect(new Set(networks).size).toBe(networks.length);
    for (const profile of brandSocialProfiles) {
      expect(new URL(profile.url).protocol).toBe('https:');
    }
  });

  it('points the renamed profiles at the social handle', () => {
    const handle = brandDefaults.socialHandle.replace('@', '');
    for (const network of ['tiktok', 'instagram', 'youtube', 'x', 'threads', 'facebook']) {
      const profile = brandSocialProfiles.find((entry) => entry.network === network);
      expect(profile?.url).toContain(handle);
    }
  });

  it('keeps the addresses of the networks that do not allow a rename', () => {
    const linkedin = brandSocialProfiles.find((entry) => entry.network === 'linkedin');
    expect(linkedin?.url).not.toContain('writeon');
  });
});

/**
 * footerSocialList: which social profiles the footer shows, and in what order (SOCIAL-FOOT-1,
 * board J36). The addresses come from the one list in src/config/socialProfiles.ts (brandSocialProfiles),
 * never typed here. Who uses it: FooterSocialLinks. What it calls: the brand list.
 */
import type { SocialGlyphNetwork } from '@/components/icons/SocialGlyph';
import { brandSocialProfiles } from '@/config/socialProfiles';

/** The networks the footer shows, in the footer's order (board J36; GROWTH, 19 Dec 2026). */
const footerNetworks: readonly SocialGlyphNetwork[] = ['tiktok', 'instagram', 'youtube', 'x'];

/** One link to show: its network, the network's name and the address. */
export interface FooterSocialLink {
  network: SocialGlyphNetwork;
  name: string;
  url: string;
}

/**
 * The footer's links, in the footer's order, each only when the brand list has its address.
 *
 * @returns the links to show
 */
export function footerSocialLinks(): FooterSocialLink[] {
  const links: FooterSocialLink[] = [];
  for (const network of footerNetworks) {
    const profile = brandSocialProfiles.find((entry) => entry.network === network);
    if (profile !== undefined) links.push({ network, name: profile.name, url: profile.url });
  }
  return links;
}

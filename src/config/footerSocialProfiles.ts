/**
 * The four official social profiles the footer shows, in the footer's order (SOCIAL-FOOT-1, board
 * J36; order left to the GROWTH thread by Robert, 19 Dec 2026, 12:06 UTC: TikTok, Instagram,
 * YouTube, X). Part of the brand config: names and domains are settings, not code (CLAUDE.md).
 *
 * Why a file of its own: the footer's social row loads on every page, the reader included, so it
 * should download only the four profiles it draws and not the whole list (the reader's script
 * budget, e2e/reader-performance.spec.ts). The full list in src/config/socialProfiles.ts starts
 * with these four, so every address is still typed in one place only.
 * Who uses it: src/config/socialProfiles.ts (the full list) and FooterSocialLinks (the row).
 * What it calls: nothing.
 */

/** A network the footer shows, as a stable key its glyph file is named after (public/social/). */
export type FooterSocialNetwork = 'tiktok' | 'instagram' | 'youtube' | 'x';

/** One profile the footer shows. */
export interface FooterSocialProfile {
  /** The network, which also names its glyph file. */
  network: FooterSocialNetwork;
  /** The network's own name, the same in every language (a brand name, like the product's). */
  name: string;
  /** The profile's full public address. */
  url: string;
}

/** The footer's profiles, in the footer's order. */
export const footerSocialProfiles: readonly FooterSocialProfile[] = [
  { network: 'tiktok', name: 'TikTok', url: 'https://www.tiktok.com/@writeonghemotoc' },
  { network: 'instagram', name: 'Instagram', url: 'https://www.instagram.com/writeonghemotoc/' },
  { network: 'youtube', name: 'YouTube', url: 'https://www.youtube.com/@writeonghemotoc' },
  { network: 'x', name: 'X', url: 'https://x.com/writeonghemotoc' },
];

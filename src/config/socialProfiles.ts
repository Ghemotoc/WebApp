/**
 * The product's official social profiles, in one list (SEO-SAMEAS-1; BRAND-HANDLE-1; Robert,
 * 19 Dec 2026). Part of the brand config: names and domains are settings, not code (CLAUDE.md),
 * kept beside src/config/brand.ts in a file of its own so the first page load never downloads it.
 *
 * Where things go: the home page's Organization data names every profile as `sameAs`, so search
 * engines and AI search tie the profiles to the site (server/website-head.ts, SEO-SAMEAS-1); the
 * footer's social row shows the first four, which live in src/config/footerSocialProfiles.ts so the
 * footer downloads only those (SOCIAL-FOOT-1).
 * Nine profiles use the handle @writeonghemotoc; LinkedIn and eYou keep their older addresses,
 * because those networks don't allow the rename (Robert, 19 Dec 2026, GROWTH thread).
 * Not a VITE_ variable: a list doesn't fit one, and it changes only with the accounts themselves.
 */
import { footerSocialProfiles } from './footerSocialProfiles';

/** One official profile of the product on a social network. */
export interface SocialProfile {
  /** The network, as a stable key. */
  network:
    | 'tiktok'
    | 'instagram'
    | 'youtube'
    | 'x'
    | 'threads'
    | 'bluesky'
    | 'tumblr'
    | 'pinterest'
    | 'linkedin'
    | 'facebook'
    | 'eyou';
  /** The network's own name, the same in every language (a brand name, like the product's). */
  name: string;
  /** The profile's full public address. */
  url: string;
}

/** Every official profile: the footer's four first, then the rest. */
export const brandSocialProfiles: readonly SocialProfile[] = [
  ...footerSocialProfiles,
  { network: 'threads', name: 'Threads', url: 'https://www.threads.com/@writeonghemotoc' },
  {
    network: 'bluesky',
    name: 'Bluesky',
    url: 'https://bsky.app/profile/writeonghemotoc.bsky.social',
  },
  { network: 'tumblr', name: 'Tumblr', url: 'https://www.tumblr.com/writeonghemotoc' },
  { network: 'pinterest', name: 'Pinterest', url: 'https://www.pinterest.com/writeonghemotoc/' },
  { network: 'facebook', name: 'Facebook', url: 'https://www.facebook.com/writeonghemotoc/' },
  { network: 'linkedin', name: 'LinkedIn', url: 'https://www.linkedin.com/company/ghemotoc/' },
  { network: 'eyou', name: 'eYou', url: 'https://eyou.social/u/ghemotoc' },
];

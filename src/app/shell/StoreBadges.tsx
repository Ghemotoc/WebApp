/**
 * StoreBadges: the App Store and Google Play badges beside the name in the footer (bundle
 * NEWLOOK-2; Robert, 4 Dec 2026, 19:39 UTC; every board's footer).
 *
 * Rules:
 * - each badge shows only once its store link is set in the brand settings (VITE_BRAND_APP_STORE_URL,
 *   VITE_BRAND_GOOGLE_PLAY_URL), so nothing points to a store page before the apps are live;
 * - the art is Apple's and Google's own badge, unchanged, in the page's language (Apple's and
 *   Google's badge rules; DoD: third-party logos are never redrawn). The files live in
 *   public/store-badges/<language>/ and are added, with Robert's go, before a link is set;
 * - 40 px tall, App Store first, 12 px apart (Apple asks for clear space of a quarter of the
 *   badge's height).
 * Who uses it: Footer. What it calls: the brand settings and i18next for the language.
 */
import { useTranslation } from 'react-i18next';

import { brand } from '@/config/brand';

/** One badge: its store link, the file name of its art and the words its picture shows. */
interface StoreBadge {
  key: 'appStore' | 'googlePlay';
  url: string;
  fileName: string;
}

/**
 * The badges whose store link is set, App Store first.
 *
 * @returns the badges to show; none before the apps are in the stores
 */
function shownStoreBadges(): StoreBadge[] {
  const badges: StoreBadge[] = [
    { key: 'appStore', url: brand.appStoreUrl, fileName: 'app-store.svg' },
    { key: 'googlePlay', url: brand.googlePlayUrl, fileName: 'google-play.svg' },
  ];
  return badges.filter((badge) => badge.url !== '');
}

/**
 * Renders the badges that have a link, or nothing.
 *
 * @returns the row of badges, or null
 */
export function StoreBadges() {
  const { t, i18n } = useTranslation();
  const badges = shownStoreBadges();
  if (badges.length === 0) return null;
  return (
    <ul className="m-0 flex list-none items-center gap-3 p-0">
      {badges.map((badge) => (
        <li key={badge.key}>
          {/* The picture's words are the link's name: "Download on the App Store". */}
          <a href={badge.url} className="block leading-none">
            <img
              src={`/store-badges/${i18n.language}/${badge.fileName}`}
              alt={t(`shell.footer.storeBadge.${badge.key}`)}
              height={40}
              className="block h-10 w-auto"
            />
          </a>
        </li>
      ))}
    </ul>
  );
}

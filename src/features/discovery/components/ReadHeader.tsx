/**
 * ReadHeader: the top of the Read page (stories S1-E5-01 and S1-E5-12; redrawn in NEWLOOK-4 to
 * board A04 of the website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; kit `.hm-h`).
 *
 * What it shows: the eyebrow "Read · Friday 20 November" (the page's name and today's date), the
 * heading "Stories, poems, plays and essays." in the 48 px display style (34 px under 390 px, S1-E18-38), then the lead line:
 * new chapters from writers here and how many classics there are, with "How ranking works" (the
 * terms' ranking section, DSA art. 27; S1-E5-03). The classics count is the classics list's own
 * total, so it stays true as staff load more; while it loads, or when there are none, the line
 * leaves the classics out.
 * Who shows it: DiscoverPage. What it calls: useStoryShelf (the classics list, the same cached
 * read the Classics row uses) and brand (the product name).
 */
import { Link } from 'react-router';

import { brand } from '@/config/brand';
import { dateLocaleFor } from '@/lib/romania-time';

import { useStoryShelf } from '../hooks/useStoryShelf';
import { plainList } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/**
 * Today's date written the reader's way ("Friday 20 November", "vineri, 20 noiembrie").
 *
 * @param language - the interface language
 * @returns the date words
 */
function todayWords(language: string): string {
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
  }).format(new Date());
}

/**
 * The lead line's first sentence, with the classics count when there are classics.
 *
 * @returns the sentence
 */
function useIntroSentence(): string {
  const { t, i18n } = useDiscoveryTranslation();
  const { shelf } = useStoryShelf(plainList('classics'));
  const classicsTotal = shelf?.total ?? 0;
  // Step 1: no classics yet (or still loading): the sentence without them.
  if (classicsTotal === 0) {
    return t('discover.introNoClassics', { productName: brand.productName });
  }
  // Step 2: the count written the reader's way ("1,084", "1.084").
  const formatted = new Intl.NumberFormat(i18n.language).format(classicsTotal);
  return t('discover.introClassics', {
    productName: brand.productName,
    count: classicsTotal,
    formatted,
  });
}

/**
 * Renders the header.
 *
 * @returns the header
 */
export function ReadHeader() {
  const { t, i18n } = useDiscoveryTranslation();
  const intro = useIntroSentence();
  return (
    <header className="flex flex-col">
      <p className="m-0 eyebrow">{t('discover.eyebrow', { date: todayWords(i18n.language) })}</p>
      {/* Under 390 px the smaller title size: "Theaterstücke" in German is wider than such a phone
          at the bigger one (S1-E18-38). */}
      <h1 className="mt-2 mb-0 type-title min-[390px]:type-display">{t('discover.heading')}</h1>
      <p className="mt-3 mb-0 type-lead">
        {intro}{' '}
        <Link
          to="/legal/terms#section-10"
          className="font-semibold text-link underline underline-offset-[3px]"
        >
          {t('discover.howRanking')}
        </Link>
      </p>
    </header>
  );
}

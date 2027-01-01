/**
 * ReadHeader: the top of the Read page (stories S1-E5-01 and S1-E5-12; board A04, NEWLOOK-4; the
 * shared page header since S1-E20-01, board R1-PageHeaders, approved by Robert, 31 Dec 2026).
 *
 * What it shows: the title "Stories, poems, plays and essays", the line that says what is free to
 * read here, with how many classics there are, and "How ranking works" on a line of its own (the
 * terms' ranking section, DSA art. 27; S1-E5-03). The small label with the day's date above the
 * title is gone: no page carries a small label above its title. The classics count is the classics
 * list's own total, so it stays true as staff load more; while it loads, or when there are none,
 * the line leaves the classics out.
 * Who shows it: DiscoverPage. What it calls: PageHeader, useStoryShelf (the classics list, the
 * same cached read the Classics row uses) and brand (the product name).
 */
import { Link } from 'react-router';

import { PageHeader } from '@/components/ui/PageHeader';
import { headerLinkClassName } from '@/components/ui/pageHeaderStyles';
import { brand } from '@/config/brand';

import { useRowSizeOnRead } from '../hooks/useRowSizeOnRead';
import { useStoryShelf } from '../hooks/useStoryShelf';
import { plainList } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/**
 * The line under the title, with the classics count when there are classics.
 *
 * @returns the line
 */
function useIntroLine(): string {
  const { t, i18n } = useDiscoveryTranslation();
  const { shelf } = useStoryShelf(plainList('classics'), useRowSizeOnRead('classics'));
  const classicsTotal = shelf?.total ?? 0;
  // Step 1: no classics yet (or still loading): the line without them.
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
  const { t } = useDiscoveryTranslation();
  return (
    <PageHeader title={t('discover.heading')} line={useIntroLine()}>
      <Link to="/legal/terms#section-10" className={headerLinkClassName}>
        {t('discover.howRanking')}
      </Link>
    </PageHeader>
  );
}

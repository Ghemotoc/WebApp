/**
 * ClassicsEndMark: the end of the Classics page's shelves (NEWLOOK-4e; board A18 `.endmark`): a
 * tick, "That's every shelf" and "More in Search and on each genre page.", centred under a line.
 * Who shows it: ClassicsPage. What it calls: nothing outside this file.
 */
import { Link } from 'react-router';

import { CheckIcon } from '@/components/icons/CheckIcon';

import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/**
 * Renders the mark.
 *
 * @returns the mark
 */
export function ClassicsEndMark() {
  const { t } = useDiscoveryTranslation();
  return (
    <div className="flex flex-col items-center gap-2 border-t border-border pt-6 pb-2 text-center text-ink-heading">
      <CheckIcon size={24} aria-hidden="true" />
      <p className="m-0 type-label font-semibold text-ink-heading">{t('classicsPage.endTitle')}</p>
      <p className="m-0 type-meta text-ink-muted">
        {t('classicsPage.endMore')}{' '}
        <Link to="/search" className="font-semibold text-link underline underline-offset-[3px]">
          {t('classicsPage.endSearch')}
        </Link>{' '}
        {t('classicsPage.endRest')}
      </p>
    </div>
  );
}

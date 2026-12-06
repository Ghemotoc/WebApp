/**
 * LibraryTabs: Shelves, Reading lists, Following and History beside the Library's title (board
 * C01, kit `.tabs`; NEWLOOK-6).
 *
 * Each tab is a link (the tab lives in the address, lib/libraryTabs.ts), 40 px tall with the
 * control edge; the one open is the selected fill with aria-current="page", so it isn't marked by
 * colour alone.
 * Who uses it: LibraryPage. What it calls: libraryTabAddress for each link.
 */
import { Link } from 'react-router';

import { cn } from '@/lib/utils';

import { libraryTabAddress, libraryTabs, type LibraryTab } from '../lib/libraryTabs';
import { useLibraryTranslation } from '../registerLibraryTranslations';

/**
 * Renders the tabs.
 *
 * @param props.current - the tab open now
 * @returns the navigation
 */
export function LibraryTabs({ current }: { current: LibraryTab }) {
  const { t } = useLibraryTranslation();
  return (
    <nav aria-label={t('tabs.label')} className="flex flex-wrap gap-2">
      {libraryTabs.map((tab) => {
        const isCurrent = tab === current;
        return (
          <Link
            key={tab}
            to={libraryTabAddress(tab)}
            aria-current={isCurrent ? 'page' : undefined}
            className={cn(
              'inline-flex h-10 items-center rounded-field border px-4 type-body no-underline',
              isCurrent
                ? 'border-chip-on bg-chip-on font-semibold text-chip-on-text'
                : 'button-glass',
            )}
          >
            {t(`tabs.${tab}`)}
          </Link>
        );
      })}
    </nav>
  );
}

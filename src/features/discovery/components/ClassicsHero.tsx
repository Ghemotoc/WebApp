/**
 * ClassicsHero: the lilac band at the top of the Classics page (S1-E20-01, board R11-Classics;
 * approved by Robert, 31 Dec 2026; it replaces the dark band of NEWLOOK-4e).
 *
 * On the left: the title, which says in plain words what is here, one line with how many classics
 * this reader can open and what each book names, and the link down to "How a classic gets here".
 * On the right, from 1200 px, the passage card; under that width the card follows the words.
 * The small "Classics" label and the number inside the title are gone.
 * Who shows it: ClassicsPage. What it calls: PageHeader (its band), useStoryShelf (the classics
 * list in every language, for its total) and ClassicsPassageCard.
 */
import { PageHeader } from '@/components/ui/PageHeader';
import { headerLinkClassName } from '@/components/ui/pageHeaderStyles';
import { everyLanguage } from '@/lib/storyListQuestion';

import { useStoryShelf } from '../hooks/useStoryShelf';
import { plainList } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { ClassicsPassageCard } from './ClassicsPassageCard';

/** The id of the steps band the hero's link jumps to. */
export const classicsStepsAnchor = 'classics-steps';

/**
 * The line under the title: "1,084 classics. Each book names where it came from and its license."
 *
 * @returns the line, without the number while it loads or when there are no classics
 */
function useClassicsLine(): string {
  const { t, i18n } = useDiscoveryTranslation();
  // Every language, so the count is the whole collection, not one chip's share of it.
  const { shelf } = useStoryShelf({ ...plainList('classics'), languageCode: everyLanguage });
  if (shelf === null || shelf.total === 0) return t('classicsPage.leadNoCount');
  return t('classicsPage.lead', {
    count: shelf.total,
    formatted: new Intl.NumberFormat(i18n.language).format(shelf.total),
  });
}

/**
 * Renders the band.
 *
 * @param props.passageLanguage - the language the chips picked, for the passage
 * @returns the band
 */
export function ClassicsHero({ passageLanguage }: { passageLanguage: string }) {
  const { t } = useDiscoveryTranslation();
  return (
    <PageHeader
      kind="band"
      title={t('classicsPage.title')}
      line={useClassicsLine()}
      card={<ClassicsPassageCard language={passageLanguage} />}
    >
      <p className="m-0">
        <a href={`#${classicsStepsAnchor}`} className={headerLinkClassName}>
          {t('classicsPage.howLink')}
        </a>
      </p>
    </PageHeader>
  );
}

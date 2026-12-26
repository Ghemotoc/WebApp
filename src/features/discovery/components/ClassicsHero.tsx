/**
 * ClassicsHero: the dark band at the top of the Classics page (NEWLOOK-4e; board A18 `.clhero`).
 *
 * On the left, white on Revolver (the night band after dark): the "Classics" kicker, the title
 * with how many classics this reader can open ("1,084 books, free and complete"), the lead line
 * and a link down to "How a classic gets here". On the right, from 1200 px, the passage card;
 * under that width the card follows the words.
 * Who shows it: ClassicsPage. What it calls: useStoryShelf (the classics list in every language,
 * for its total) and ClassicsPassageCard.
 */
import { PageContainer } from '@/components/ui/PageContainer';
import { everyLanguage } from '@/lib/storyListQuestion';

import { useStoryShelf } from '../hooks/useStoryShelf';
import { plainList } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { ClassicsPassageCard } from './ClassicsPassageCard';

/** The id of the steps band the hero's link jumps to. */
export const classicsStepsAnchor = 'classics-steps';

/**
 * The title: the number of classics this reader can open, or plain words while it loads.
 *
 * @returns the h1
 */
function ClassicsTitle() {
  const { t, i18n } = useDiscoveryTranslation();
  // Every language, so the count is the whole collection, not one chip's share of it.
  const { shelf } = useStoryShelf({ ...plainList('classics'), languageCode: everyLanguage });
  const title =
    shelf === null || shelf.total === 0
      ? t('classicsPage.titleNoCount')
      : t('classicsPage.title', {
          count: shelf.total,
          formatted: new Intl.NumberFormat(i18n.language).format(shelf.total),
        });
  return (
    <h1 className="m-0 mt-3 mb-4 type-title min-[600px]:type-display min-[1200px]:type-display-2">
      {title}
    </h1>
  );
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
    <section aria-labelledby="classics-kicker" className="bg-hero-deep">
      <PageContainer className="grid grid-cols-1 items-center gap-10 py-10 min-[1200px]:grid-cols-[minmax(0,1fr)_520px] min-[1200px]:gap-14 min-[1200px]:py-12">
        {/* genre-band turns every word and link in this column white (index.css). */}
        <div className="genre-band min-w-0">
          <p id="classics-kicker" className="eyebrow m-0">
            {t('classicsPage.kicker')}
          </p>
          <ClassicsTitle />
          <p className="m-0 max-w-[52ch] type-lead">{t('classicsPage.lead')}</p>
          <p className="m-0 mt-5">
            <a
              href={`#${classicsStepsAnchor}`}
              className="font-semibold text-link underline underline-offset-[3px]"
            >
              {t('classicsPage.howLink')}
            </a>
          </p>
        </div>
        <ClassicsPassageCard language={passageLanguage} />
      </PageContainer>
    </section>
  );
}

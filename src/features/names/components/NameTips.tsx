/**
 * NameTips: "How to name a character": three short tips, then the way to Story Atlas, where a
 * found name can be kept (S1-E3-28).
 *
 * On a phone each tip is a row that opens, the first one open.
 * Who shows it: NamesPage. What it calls: PhoneFold, and PhosphorIcon for the
 * small picture above each tip.
 */
import { Link } from 'react-router';

import { PhosphorIcon } from '@/components/icons/PhosphorIcon';
import { namesDrawings } from '@/components/icons/phosphor/namesDrawings';

import { useNamesTranslation } from '../registerNamesTranslations';

import { PhoneFold } from './PhoneFold';

/**
 * The tips in the page's order.
 *
 * @param hasMeanings - whether any name on the page has a meaning to look at
 * @returns three tips; without meanings the last one is about nicknames (Arthur, 1 Jan 2027)
 */
function tipsFor(hasMeanings: boolean) {
  return ['loud', 'year', hasMeanings ? 'meaning' : 'nickname'] as const;
}

/**
 * Renders the tips and the way to Story Atlas.
 *
 * @param props.hasMeanings - whether any name on the page has a meaning
 * @returns the two sections
 */
export function NameTips({ hasMeanings }: { hasMeanings: boolean }) {
  const { t } = useNamesTranslation();
  return (
    <>
      <section aria-labelledby="names-tips">
        <h2
          id="names-tips"
          className="m-0 mb-4 type-h2 text-balance text-ink-heading sm:type-title sm:mb-6"
        >
          {t('tips.title')}
        </h2>
        <div className="grid grid-cols-[minmax(0,1fr)] gap-2 sm:gap-4 lg:grid-cols-3">
          {tipsFor(hasMeanings).map((tip, position) => (
            <PhoneFold
              key={tip}
              heading={t(`tips.${tip}.title`)}
              picture={<PhosphorIcon drawing={namesDrawings[tip]} size={24} />}
              startsOpen={position === 0}
              className="rounded-card bg-surface px-4 sm:p-6"
            >
              <p className="m-0 pb-4 type-body text-ink sm:mt-3 sm:pb-0">{t(`tips.${tip}.body`)}</p>
            </PhoneFold>
          ))}
        </div>
      </section>
      <section
        aria-labelledby="names-atlas"
        className="grid grid-cols-[minmax(0,1fr)] items-center gap-3 rounded-card bg-surface px-4 py-5 sm:p-10 lg:grid-cols-2 lg:gap-16 lg:px-16"
      >
        <h2 id="names-atlas" className="m-0 type-h2 text-balance text-ink-heading sm:type-title">
          {t('tips.atlas.title')}
        </h2>
        <div className="flex flex-col items-start gap-3">
          <p className="m-0 type-long text-ink">{t('tips.atlas.body')}</p>
          <Link
            to="/c/story-atlas"
            className="inline-flex min-h-11 items-center font-semibold text-link"
          >
            {t('tips.atlas.link')}
          </Link>
        </div>
      </section>
    </>
  );
}

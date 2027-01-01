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
import { cn } from '@/lib/utils';

import { useNamesKind } from '../hooks/useNamesKind';
import { useNamesTranslation } from '../registerNamesTranslations';

import { PhoneFold } from '@/components/ui/PhoneFold';

/** One tip: its picture and its words. */
interface Tip {
  picture: keyof typeof namesDrawings;
  title: string;
  body: string;
}

/**
 * The tips in the page's order, with their heading.
 *
 * @param hasMeanings - whether any name on the page has a meaning to look at
 * @returns for first names three tips, and without meanings the last one is about nicknames (Arthur,
 *   1 Jan 2027); for last names two tips, and a third one once names have meanings (S1-E3-34)
 */
function useTips(hasMeanings: boolean): { heading: string; tips: Tip[] } {
  const { t } = useNamesTranslation();
  const kind = useNamesKind();
  if (kind === 'last') {
    const say = {
      picture: 'loud' as const,
      title: t('lastTips.say.title'),
      body: t('lastTips.say.body'),
    };
    const place = {
      picture: 'place' as const,
      title: t('lastTips.place.title'),
      body: t('lastTips.place.body'),
    };
    const meaning = {
      picture: 'meaning' as const,
      title: t('lastTips.meaning.title'),
      body: t('lastTips.meaning.body'),
    };
    return {
      heading: t('lastTips.title'),
      tips: hasMeanings ? [say, place, meaning] : [say, place],
    };
  }
  const lastTip = hasMeanings ? 'meaning' : 'nickname';
  return {
    heading: t('tips.title'),
    tips: (['loud', 'year', lastTip] as const).map((tip) => ({
      picture: tip,
      title: t(`tips.${tip}.title`),
      body: t(`tips.${tip}.body`),
    })),
  };
}

/**
 * Renders the tips and the way to Story Atlas.
 *
 * @param props.hasMeanings - whether any name on the page has a meaning
 * @returns the two sections
 */
export function NameTips({ hasMeanings }: { hasMeanings: boolean }) {
  const { t } = useNamesTranslation();
  const { heading, tips } = useTips(hasMeanings);
  return (
    <>
      <section aria-labelledby="names-tips">
        <h2 id="names-tips" className="m-0 mb-4 type-h2 text-ink-heading sm:type-title sm:mb-6">
          {heading}
        </h2>
        <div
          className={cn(
            'grid grid-cols-[minmax(0,1fr)] gap-2 sm:gap-4',
            tips.length === 2 ? 'lg:grid-cols-2' : 'lg:grid-cols-3',
          )}
        >
          {tips.map((tip, position) => (
            <PhoneFold
              key={tip.picture}
              heading={tip.title}
              picture={<PhosphorIcon drawing={namesDrawings[tip.picture]} size={24} />}
              startsOpen={position === 0}
              className="rounded-card bg-surface px-4 min-[600px]:p-6"
            >
              <p className="m-0 pb-4 type-body text-ink sm:mt-3 sm:pb-0">{tip.body}</p>
            </PhoneFold>
          ))}
        </div>
      </section>
      <section
        aria-labelledby="names-atlas"
        className="grid grid-cols-[minmax(0,1fr)] items-center gap-3 rounded-card bg-surface px-4 py-5 sm:p-10 lg:grid-cols-2 lg:gap-16 lg:px-16"
      >
        <h2 id="names-atlas" className="m-0 type-h2 text-ink-heading sm:type-title">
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

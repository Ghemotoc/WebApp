/**
 * SeriesInEveryBook: "In every book" on the reader's series page (story PREMIUM-2d): the series
 * characters every book on the page uses, as one line of names, and "See the cast and places",
 * which opens the reader's Atlas of the first book that shares its characters. Only characters
 * the reader may already see are listed (public_series() leaves out private ones, hidden ones and
 * any waiting for a chapter the reader hasn't reached), so it gives nothing away.
 * Who uses it: PublicSeriesPage. What it calls: MetaLine; the Atlas address from
 * lib/publicPlanAreas.ts.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';

import type { PublicSeries } from '../api/series';
import { areaPaths, readerPlanBase } from '../lib/publicPlanAreas';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the section.
 *
 * @param props.inEveryBook - the shared characters and the Atlas to open, or null
 * @returns the section, or nothing when no character is in every book
 */
export function SeriesInEveryBook({ inEveryBook }: { inEveryBook: PublicSeries['inEveryBook'] }) {
  const { t } = useAtlasTranslation();
  if (inEveryBook === null || inEveryBook.characters.length === 0) return null;
  const atlasAddress = `${readerPlanBase(inEveryBook.atlasStorySlug)}/${areaPaths.characters}`;
  return (
    <section aria-labelledby="public-series-every-book" className="flex max-w-3xl flex-col gap-3">
      <h2 id="public-series-every-book" className="m-0 type-heading text-ink-heading">
        {t('series.reader.inEveryBook.heading')}
      </h2>
      <MetaLine facts={inEveryBook.characters.map((character) => ({ text: character.name }))} />
      <Link to={atlasAddress} className={buttonClassName({ variant: 'text' }, 'self-start')}>
        {t('series.reader.inEveryBook.seeAtlas')}
      </Link>
    </section>
  );
}

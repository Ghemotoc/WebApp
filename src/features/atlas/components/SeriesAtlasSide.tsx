/**
 * SeriesAtlasSide: the right-hand column of a series' Atlas home (board E40, NEWLOOK-8b).
 *
 * A white box "On the series page" saying what readers see there, with a link to it, then the sky
 * "How it works" card: a character written once stays the same in every book.
 * Who uses it: SeriesAtlasPage. What it calls: nothing; the words are in the atlas locale files.
 */
import { Link } from 'react-router';

import type { SeriesAtlas } from '../api/series';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the column.
 *
 * @returns the two boxes
 */
export function SeriesAtlasSide({ atlas }: { atlas: SeriesAtlas }) {
  const { t } = useAtlasTranslation();
  return (
    <>
      <section
        aria-labelledby="series-side-page"
        className="flex flex-col gap-2 rounded-card border border-border bg-editor-paper p-6"
      >
        <h2
          id="series-side-page"
          className="m-0 font-heading type-subheading font-semibold text-ink-heading"
        >
          {t('series.atlas.side.pageHeading')}
        </h2>
        <p className="m-0 type-body text-ink">{t('series.atlas.side.pageText')}</p>
        <Link
          to={`/series/${atlas.series.slug}`}
          className="self-start type-label font-semibold text-link underline underline-offset-2"
        >
          {t('series.atlas.side.pageLink')}
        </Link>
      </section>
      <section
        aria-labelledby="series-side-how"
        className="flex flex-col gap-3 rounded-card bg-card-sky p-6 text-on-card"
      >
        <h2 id="series-side-how" className="m-0 eyebrow-type text-on-card">
          {t('series.atlas.side.howHeading')}
        </h2>
        <p className="m-0 type-body">{t('series.atlas.side.howText')}</p>
      </section>
    </>
  );
}

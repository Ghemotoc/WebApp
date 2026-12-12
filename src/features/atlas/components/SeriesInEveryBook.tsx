/**
 * SeriesInEveryBook: "In every book" on the reader's series page (story PREMIUM-2d; redrawn to
 * board B20 `.wbox` in NEWLOOK-5b): an Isabelline box in the right-hand column with "Shared by
 * the writer from the series Atlas.", each series character every book on the page uses (the
 * initials circle and the name) and a small quiet "See the cast and places", which opens the
 * reader's Atlas of the first book that shares its characters. Only characters the reader may
 * already see are listed (public_series() leaves out private ones, hidden ones and any waiting for
 * a chapter the reader hasn't reached), so it gives nothing away.
 *
 * The board's role line under each name ("her brother") waits for the 5b database part, which
 * adds it to public_series() (docs/board-fixes.md, "B20 role lines").
 * Who uses it: PublicSeriesPage. What it calls: CharacterFace; the Atlas address from
 * lib/publicPlanAreas.ts.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';

import type { PublicSeries } from '../api/series';
import { areaPaths, readerPlanBase } from '../lib/publicPlanAreas';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';

/**
 * Renders the box.
 *
 * @param props.inEveryBook - the shared characters and the Atlas to open, or null
 * @returns the box, or nothing when no character is in every book
 */
export function SeriesInEveryBook({ inEveryBook }: { inEveryBook: PublicSeries['inEveryBook'] }) {
  const { t } = useAtlasTranslation();
  if (inEveryBook === null || inEveryBook.characters.length === 0) return null;
  const atlasAddress = `${readerPlanBase(inEveryBook.atlasStorySlug)}/${areaPaths.characters}`;
  return (
    <section
      aria-labelledby="public-series-every-book"
      className="grid content-start justify-items-start gap-3 box-surface rounded-card p-6 text-ink"
    >
      <h2 id="public-series-every-book" className="m-0 type-subheading text-ink-heading">
        {t('series.reader.inEveryBook.heading')}
      </h2>
      <p className="m-0 type-meta text-ink-muted">{t('series.reader.inEveryBook.lead')}</p>
      <ul className="m-0 grid list-none gap-3 p-0">
        {inEveryBook.characters.map((character) => (
          <li key={character.id} className="flex items-center gap-3">
            <CharacterFace id={character.id} name={character.name} character={null} />
            <span className="font-semibold text-ink">{character.name}</span>
          </li>
        ))}
      </ul>
      <Link to={atlasAddress} className={buttonClassName({ variant: 'secondary', size: 'small' })}>
        {t('series.reader.inEveryBook.seeAtlas')}
      </Link>
    </section>
  );
}

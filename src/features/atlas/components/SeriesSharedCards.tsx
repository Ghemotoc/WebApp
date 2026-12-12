/**
 * SeriesSharedCards: "Shared by the series" on a series' Atlas home (board E40, NEWLOOK-8b).
 *
 * Four cards two across, one for each area the books share (Characters, Relationships and family
 * tree, Story world, Ideas): the area's name, then its count in bold and its first names
 * ("8 · Mara Rus, Teo Stan, Mrs Dobre and 5 more"). Each card opens the area in Book 1, where the
 * series' items show marked "From the series". A note under them says what stays with each book.
 * series_atlas() counts what the series shares since the 8b database part (series_shared_json()).
 * Who uses it: SeriesAtlasPage. What it calls: nothing beyond the atlas locale files.
 */
import { Link } from 'react-router';

import type { SeriesAtlas, SeriesSharedArea } from '../api/series';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** The areas in the board's order, with the Atlas section each opens. */
const sharedAreas = [
  { key: 'characters', path: 'characters' },
  { key: 'relationships', path: 'connections' },
  { key: 'world', path: 'world' },
  { key: 'ideas', path: 'ideas' },
] as const;

/** "Mara Rus, Teo Stan, Mrs Dobre and 5 more", or the area's own line when it lists no names. */
function useAreaLine(key: (typeof sharedAreas)[number]['key'], area: SeriesSharedArea): string {
  const { t } = useAtlasTranslation();
  if (area.names.length === 0) return t(`series.atlas.sharedCards.${key}Line`);
  const more = area.count - area.names.length;
  const names = area.names.join(', ');
  return more > 0 ? t('series.atlas.sharedCards.namesAndMore', { names, count: more }) : names;
}

/** One area's card. */
function SharedCard({
  areaKey,
  area,
  address,
}: {
  areaKey: (typeof sharedAreas)[number]['key'];
  area: SeriesSharedArea;
  address: string;
}) {
  const { t } = useAtlasTranslation();
  const line = useAreaLine(areaKey, area);
  return (
    <li className="min-w-0">
      <Link
        to={address}
        className="flex h-full min-w-0 flex-col gap-1 rounded-field border border-border px-4 py-3 text-ink no-underline hover:bg-tint"
      >
        <span className="type-label font-semibold text-ink-heading">
          {t(`series.atlas.shared.${areaKey}Long`)}
        </span>
        <span className="type-meta text-ink-muted">
          <b className="font-semibold text-ink-heading">{area.count}</b> · {line}
        </span>
      </Link>
    </li>
  );
}

/**
 * Renders the section.
 *
 * @returns the heading, the four cards and the note, or nothing before the counts exist
 */
export function SeriesSharedCards({ atlas }: { atlas: SeriesAtlas }) {
  const { t } = useAtlasTranslation();
  const [firstBook] = atlas.books;
  const { shared } = atlas;
  if (shared === undefined || firstBook === undefined) return null;
  return (
    <section aria-labelledby="series-shared-heading" className="flex min-w-0 flex-col gap-3">
      <h2
        id="series-shared-heading"
        className="m-0 font-heading type-heading font-semibold text-ink-heading"
      >
        {t('series.atlas.sharedTitle')}
      </h2>
      <ul className="m-0 grid list-none grid-cols-1 gap-2 p-0 min-[640px]:grid-cols-2">
        {sharedAreas.map((area) => (
          <SharedCard
            key={area.key}
            areaKey={area.key}
            area={shared[area.key]}
            address={`/plan/s/${firstBook.slug}/${area.path}`}
          />
        ))}
      </ul>
      <p className="m-0 type-meta text-ink-muted">{t('series.atlas.sharedNote')}</p>
    </section>
  );
}

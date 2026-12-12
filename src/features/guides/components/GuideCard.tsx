/**
 * GuideCard and GuideCardGrid: a guide as a card, and a grid of them (story GUIDES-2; redrawn in
 * NEWLOOK-4d to boards A13 "Next" and A15 .gcard of the website new look).
 *
 * A card is one link on the box surface (16 px corners, 20 px inside, no edge and no shadow): the
 * folded-page icon, the guide's title (type-card-title, the kit's .gcard .h-4 at 18/24) and a meta
 * line with the area's name and the reading time ("Characters · 5 min"). The board's cards carry
 * no summary line, so neither do these.
 * Who shows it: GuidePage ("Next", two a row), GuideAuthorPage (four a row) and the empty Write
 * page's FirstStoryGuides (three a row, board D04). What it calls: WebsiteLink, GuideAreaIcon and
 * the guide addresses.
 */
import { GuideAreaIcon } from '@/components/icons/GuideAreaIcon';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { guidePath } from '../lib/guideAddresses';
import type { GuideEntry } from '../lib/arrangeGuides';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** What a card needs. */
interface GuideCardProps {
  guide: GuideEntry;
  /** The area's name, shown first in the meta line. */
  areaTitle: string | undefined;
}

/**
 * One guide as a card.
 *
 * @param props.guide - the live guide
 * @param props.areaTitle - its area's name (left out of the line when the area is gone)
 * @returns the list item
 */
export function GuideCard({ guide, areaTitle }: GuideCardProps) {
  const { t } = useGuidesTranslation();
  // Step 1: the meta line, "Area · 5 min", leaving out an area that is no longer live.
  const minutes = t('guides.minutesShort', { count: guide.content.minutes });
  const area = areaTitle === undefined || areaTitle === '' ? '' : withBrand(areaTitle);
  const meta = area === '' ? minutes : `${area} · ${minutes}`;
  return (
    <li {...languageAttributes(guide.languageCode)} className="flex min-w-0">
      <WebsiteLink
        to={guidePath(guide.content.area, guide.entryKey)}
        className="flex w-full flex-col gap-2 rounded-card bg-surface p-5 text-ink-heading no-underline hover:underline"
      >
        <GuideAreaIcon name="page" />
        <span className="type-card-title text-ink-heading">{withBrand(guide.content.title)}</span>
        <span className="type-meta text-ink-muted">{meta}</span>
      </WebsiteLink>
    </li>
  );
}

/** What a grid needs. */
interface GuideCardGridProps {
  guides: readonly GuideEntry[];
  /** How many cards share a row on a desktop: 2 (board A13 .g2c), 3 (board D04 .g3) or 4 (A15 .g4). */
  columns: 2 | 3 | 4;
  /** The area names by area address, for each card's meta line. */
  areaTitles: ReadonlyMap<string, string>;
}

/** The grid classes for each column count: one card a row on phones, two on tablets. */
const gridColumns = {
  2: 'gap-5 sm:grid-cols-2',
  3: 'gap-4 sm:grid-cols-3',
  4: 'gap-4 sm:grid-cols-2 lg:grid-cols-4',
} as const;

/**
 * A grid of guide cards.
 *
 * @param props.guides - the guides, in order
 * @param props.columns - the desktop column count
 * @param props.areaTitles - the area names by area address
 * @returns the list
 */
export function GuideCardGrid({ guides, columns, areaTitles }: GuideCardGridProps) {
  return (
    <ul className={`m-0 grid list-none p-0 ${gridColumns[columns]}`}>
      {guides.map((guide) => (
        <GuideCard
          key={guide.entryKey}
          guide={guide}
          areaTitle={areaTitles.get(guide.content.area)}
        />
      ))}
    </ul>
  );
}

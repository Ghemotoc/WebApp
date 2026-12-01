/**
 * GuideCard and GuideCardGrid: a guide as a card, and a grid of them (story GUIDES-2; boards A11,
 * A13 "Next" and A15).
 *
 * A card is the box surface with the guide's title as its one link, its card line, and a quiet
 * meta line: the area's name (where the card sits outside its area) and the reading time. The
 * board's word "Guide" in that line is left out: every card on these pages is a guide (COPY-1,
 * interface copy says things once).
 * Who shows it: GuidesHomePage, GuidePage ("Next") and GuideAuthorPage. What it calls:
 * WebsiteLink, MetaLine and the guide addresses.
 */
import { MetaLine } from '@/components/ui/MetaLine';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { guidePath } from '../lib/guideAddresses';
import type { GuideEntry } from '../lib/arrangeGuides';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** What a card needs. */
interface GuideCardProps {
  guide: GuideEntry;
  /** The area's name, shown first in the meta line; left out on the area's own lists. */
  areaTitle?: string;
}

/**
 * One guide as a card.
 *
 * @param props.guide - the live guide
 * @param props.areaTitle - its area's name, when the card sits among other areas' guides
 * @returns the list item
 */
export function GuideCard({ guide, areaTitle }: GuideCardProps) {
  const { t } = useGuidesTranslation();
  const facts = [
    { text: areaTitle === undefined ? '' : withBrand(areaTitle) },
    { text: t('guides.minutes', { count: guide.content.minutes }) },
  ];
  return (
    <li
      {...languageAttributes(guide.languageCode)}
      className="flex min-w-0 flex-col gap-2 rounded-card border border-border bg-surface p-4 shadow-card"
    >
      <WebsiteLink
        to={guidePath(guide.content.area, guide.entryKey)}
        className="font-heading type-subheading font-bold text-ink-heading underline-offset-3 hover:underline"
      >
        {withBrand(guide.content.title)}
      </WebsiteLink>
      <p className="m-0 type-body text-ink-muted">{withBrand(guide.content.summary)}</p>
      <MetaLine facts={facts} className="mt-auto" label={t('guides.cardFacts')} />
    </li>
  );
}

/** What a grid needs. */
interface GuideCardGridProps {
  guides: readonly GuideEntry[];
  /** How many cards share a row on a desktop: 2, 3 or 4 (boards A11, A13, A15). */
  columns: 2 | 3 | 4;
  /** The area names by area address, to show each card's area; left out on an area's own list. */
  areaTitles?: ReadonlyMap<string, string>;
}

/** The grid classes for each column count: one card a row on phones, two on tablets. */
const gridColumns = {
  2: 'sm:grid-cols-2',
  3: 'sm:grid-cols-2 lg:grid-cols-3',
  4: 'sm:grid-cols-2 lg:grid-cols-4',
} as const;

/**
 * A grid of guide cards.
 *
 * @param props.guides - the guides, in order
 * @param props.columns - the desktop column count
 * @param props.areaTitles - the area names, when the cards come from several areas
 * @returns the list
 */
export function GuideCardGrid({ guides, columns, areaTitles }: GuideCardGridProps) {
  return (
    <ul className={`m-0 grid list-none gap-4 p-0 ${gridColumns[columns]}`}>
      {guides.map((guide) => (
        <GuideCard
          key={guide.entryKey}
          guide={guide}
          areaTitle={areaTitles?.get(guide.content.area)}
        />
      ))}
    </ul>
  );
}

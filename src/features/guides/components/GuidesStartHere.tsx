/**
 * GuidesStartHere: "Start here" on the Guides home (story GUIDES-2; since NEWLOOK-4d as board A11
 * of the website new look draws it): two big coloured cards side by side, sky then yellow, each
 * one link with a small capital kicker ("Start · 5 min"), the guide's title in the heading type,
 * its card line and "Read the guide" at the foot.
 *
 * The guides are the ones staff picked for the Guides home (Staff › Guides, "Also show on").
 * Who shows it: GuidesHomePage. What it calls: GuideLink, so each card opens at the visitor's
 * country and language.
 */
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';
import { cn } from '@/lib/utils';

import type { GuideCardEntry } from '../lib/arrangeGuides';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideLink } from './GuideLink';

/** The cards' colours in turn, as board A11 draws them (kit .cc-sky, .cc-yellow). */
const cardColours = ['bg-card-sky', 'bg-card-yellow'] as const;

/**
 * One big card.
 *
 * @param props.guide - the guide
 * @param props.areaTitle - its area's name, for the kicker
 * @param props.colourClass - the card's fill
 * @returns the link
 */
function StartCard({
  guide,
  areaTitle,
  colourClass,
}: {
  guide: GuideCardEntry;
  areaTitle: string;
  colourClass: string;
}) {
  const { t } = useGuidesTranslation();
  return (
    <li className="flex">
      <GuideLink
        guide={guide}
        {...languageAttributes(guide.languageCode)}
        className={cn(
          'flex min-h-56 w-full flex-col gap-3 rounded-card p-6 text-on-card no-underline sm:p-8',
          colourClass,
        )}
      >
        {/* Step 1: the title and the card line. */}
        <span className="type-h2 text-on-card">{withBrand(guide.content.title)}</span>
        <span className="type-body text-on-card">{withBrand(guide.content.summary)}</span>
        {/* Step 2: the facts, "Start · 5 min": the area and the reading time. */}
        <span className="type-meta text-on-card">
          {withBrand(areaTitle)} · {t('guides.minutesShort', { count: guide.content.minutes })}
        </span>
        {/* Step 3: the words that say where the card goes, pushed to the foot by an empty
            spacer (an automatic margin would break the look check's spacing steps). */}
        <span aria-hidden="true" className="grow" />
        <span className="font-semibold text-on-card underline underline-offset-3">
          {t('guides.readGuide')}
        </span>
      </GuideLink>
    </li>
  );
}

/**
 * Renders the section, or nothing when staff picked no guide for the page.
 *
 * @param props.guides - the picked guides, two at most
 * @param props.areaTitles - each area's name by its address
 * @returns the section, or null
 */
export function GuidesStartHere({
  guides,
  areaTitles,
}: {
  guides: GuideCardEntry[];
  areaTitles: Map<string, string>;
}) {
  const { t } = useGuidesTranslation();
  if (guides.length === 0) return null;
  return (
    <section aria-labelledby="guides-start-here" className="flex flex-col gap-4">
      <h2 id="guides-start-here" className="m-0 type-h2 text-ink-heading">
        {t('guides.startHere')}
      </h2>
      <ul className="m-0 grid list-none grid-cols-1 gap-5 p-0 md:grid-cols-2">
        {guides.map((guide, index) => (
          <StartCard
            key={guide.entryKey}
            guide={guide}
            areaTitle={areaTitles.get(guide.content.area) ?? ''}
            colourClass={cardColours[index % cardColours.length] ?? 'bg-card-sky'}
          />
        ))}
      </ul>
    </section>
  );
}

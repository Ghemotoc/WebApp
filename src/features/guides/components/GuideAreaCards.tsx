/**
 * GuideAreaCards: "Areas" on the Guides home (NEWLOOK-4d, board A11 of the website new look): the
 * heading with the number of live guides beside it, then one box per area, three to a line from
 * 1024 px, each one link with the area's line icon, its name, its line and "4 guides" in bold.
 *
 * An area with no live guide is left out, never shown empty (GUIDES-2).
 * Who shows it: GuidesHomePage. What it calls: GuideAreaIcon, areaIconOf and WebsiteLink.
 */
import { GuideAreaIcon } from '@/components/icons/GuideAreaIcon';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import type { GuideAreaEntry, GuideEntry } from '../lib/arrangeGuides';
import { guideAreaPath } from '../lib/guideAddresses';
import { areaIconOf } from '../lib/guidesHome';
import { useGuidesTranslation } from '../registerGuidesTranslations';

/** One area with how many live guides it holds. */
interface CountedArea {
  area: GuideAreaEntry;
  count: number;
}

/**
 * One area's box.
 *
 * @param props.area - the area
 * @param props.count - how many live guides it holds
 * @returns the list item
 */
function AreaCard({ area, count }: CountedArea) {
  const { t } = useGuidesTranslation();
  const title = withBrand(area.content.title);
  return (
    <li className="flex">
      <WebsiteLink
        to={guideAreaPath(area.entryKey)}
        {...languageAttributes(area.languageCode)}
        aria-label={t('guides.areaLink', { area: title, count })}
        className="flex w-full flex-col gap-2 rounded-card bg-surface p-5 text-ink no-underline hover:underline"
      >
        <GuideAreaIcon name={areaIconOf(area)} className="text-ink-heading" />
        <span className="type-subheading text-ink-heading">{title}</span>
        <span className="type-body">{withBrand(area.content.summary)}</span>
        <span className="type-meta font-semibold text-ink-heading">
          {t('guides.guideCount', { count })}
        </span>
      </WebsiteLink>
    </li>
  );
}

/**
 * Renders the section, or nothing when no area has a live guide.
 *
 * @param props.areas - the live areas, in staff's order
 * @param props.guides - the live guides
 * @returns the section, or null
 */
export function GuideAreaCards({
  areas,
  guides,
}: {
  areas: GuideAreaEntry[];
  guides: GuideEntry[];
}) {
  const { t } = useGuidesTranslation();
  // Step 1: each area with its count, leaving out an area with no live guide.
  const counted: CountedArea[] = areas
    .map((area) => ({
      area,
      count: guides.filter((guide) => guide.content.area === area.entryKey).length,
    }))
    .filter((entry) => entry.count > 0);
  if (counted.length === 0) return null;
  return (
    <section aria-labelledby="guides-areas" className="flex flex-col gap-4">
      {/* Step 2: "Areas" with every live guide counted beside it, quietly. */}
      <h2 id="guides-areas" className="m-0 type-h2 text-ink-heading">
        {t('guides.areas')}
        <span className="ml-3 font-body type-meta font-normal text-ink-muted">
          {t('guides.guideCount', { count: guides.length })}
        </span>
      </h2>
      <ul className="m-0 grid list-none grid-cols-1 gap-4 p-0 sm:grid-cols-2 lg:grid-cols-3">
        {counted.map((entry) => (
          <AreaCard key={entry.area.entryKey} area={entry.area} count={entry.count} />
        ))}
      </ul>
    </section>
  );
}

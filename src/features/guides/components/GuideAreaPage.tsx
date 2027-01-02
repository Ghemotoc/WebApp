/**
 * GuideAreaPage: /<country>/<language>/guides/<area>, every guide in one area (story GUIDES-2;
 * since NEWLOOK-4d as board A12 of the website new look draws it).
 *
 * Two columns from 1200 px, a 400 px side column at the right. The main column: the trail
 * "Writers' hub > Guides > Area", the area's name in the display type and its line with how many
 * guides it holds, then its guides as numbered boxes in staff's order (a dark round number, the
 * title, the card line, "First steps · 5 min" and a chevron), each box one link. The side column:
 * "Other areas" as a list in words with each one's guide count. An area with no live guide, or an
 * address that isn't an area, shows GuideMissing; the short address of a guide ("/guides/<guide>")
 * opens the guide at its full address.
 * Who shows it: GuidesRoutes (the router's "guides/*"). What it calls: useGuides, GuideLink,
 * GuidesBreadcrumb.
 */
import { Navigate } from 'react-router';

import { SearchTitle } from '@/components/ui/SearchTitle';
import { ChevronRightIcon } from '@/components/icons/ChevronRightIcon';
import { PageContainer } from '@/components/ui/PageContainer';
import { WebsiteLink } from '@/features/website/components/WebsiteLink';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import { withBrand } from '@/features/website/lib/brandText';
import { languageAttributes } from '@/lib/text-direction';

import { useGuides } from '../hooks/useGuides';
import type { GuideAreaEntry, GuideCardEntry } from '../lib/arrangeGuides';
import { guideAreaPath, guidePath } from '../lib/guideAddresses';
import { useGuidesTranslation } from '../registerGuidesTranslations';
import { GuideLink } from './GuideLink';
import { GuideMissing } from './GuideMissing';
import { GuidesBreadcrumb } from './GuidesBreadcrumb';

/**
 * One guide as a numbered box (board A12, kit .path): the number in a dark circle, the title, the
 * card line, the level and reading time, and a chevron, all one link.
 *
 * @param props.guide - the live guide
 * @param props.number - its place in the area, from 1
 * @returns the list item
 */
function GuideRow({ guide, number }: { guide: GuideCardEntry; number: number }) {
  const { t } = useGuidesTranslation();
  const facts = `${t(`guides.levels.${guide.content.level}`)} · ${t('guides.minutesShort', { count: guide.content.minutes })}`;
  return (
    <li {...languageAttributes(guide.languageCode)}>
      <GuideLink
        guide={guide}
        className="flex items-center gap-5 rounded-card bg-surface px-6 py-5 text-ink no-underline hover:underline"
      >
        {/* Step 1: the number, for the eye; the list itself is numbered for screen readers. */}
        <span
          aria-hidden="true"
          className="inline-flex size-12 flex-none items-center justify-center rounded-full bg-chip-on font-heading type-heading text-chip-on-text"
        >
          {number}
        </span>
        {/* Step 2: the title, the card line and "First steps · 5 min". */}
        <span className="flex min-w-0 max-w-[62ch] flex-col gap-1">
          <span className="type-subheading text-ink-heading">{withBrand(guide.content.title)}</span>
          <span className="type-body">{withBrand(guide.content.summary)}</span>
          <span className="type-meta text-ink-muted">{facts}</span>
        </span>
        <ChevronRightIcon size={18} className="ml-auto flex-none text-ink-muted" />
      </GuideLink>
    </li>
  );
}

/** One other area with how many live guides it holds. */
interface OtherArea {
  area: GuideAreaEntry;
  count: number;
}

/**
 * "Other areas" in the side column, as a list in words (board A12): each area's name in bold with
 * its guide count under it, a line under each and a chevron at the end.
 *
 * @param props.areas - the other live areas that hold guides, with their counts
 * @returns the box, or nothing when there is no other area
 */
function OtherAreas({ areas }: { areas: OtherArea[] }) {
  const { t } = useGuidesTranslation();
  if (areas.length === 0) return null;
  return (
    <section
      aria-labelledby="guides-other-areas"
      className="flex flex-col gap-3 rounded-card border border-border bg-paper p-6"
    >
      <h2 id="guides-other-areas" className="m-0 type-subheading text-ink-heading">
        {t('guides.otherAreas')}
      </h2>
      <ul className="m-0 flex list-none flex-col border-t border-border p-0">
        {areas.map(({ area, count }) => (
          <li
            key={area.entryKey}
            {...languageAttributes(area.languageCode)}
            className="border-b border-border"
          >
            <WebsiteLink
              to={guideAreaPath(area.entryKey)}
              className="flex min-h-14 items-center gap-3 px-1 py-3 text-ink no-underline hover:underline"
            >
              <span className="flex min-w-0 flex-1 flex-col">
                <span className="type-label font-semibold text-ink-heading">
                  {withBrand(area.content.title)}
                </span>
                <span className="type-meta text-ink-muted">
                  {t('guides.guideCount', { count })}
                </span>
              </span>
              <ChevronRightIcon size={18} />
            </WebsiteLink>
          </li>
        ))}
      </ul>
    </section>
  );
}

/**
 * The area's own page once it is known.
 *
 * @param props.area - the live area
 * @param props.guides - its guides, in order
 * @param props.otherAreas - the other areas that hold guides, with their counts
 * @returns the page's content
 */
function AreaContent(props: {
  area: GuideAreaEntry;
  guides: GuideCardEntry[];
  otherAreas: OtherArea[];
}) {
  const { t } = useGuidesTranslation();
  const { area, guides } = props;
  const title = withBrand(area.content.title);
  return (
    <>
      {/* SEO-FIX-4: the search title with "Writing guides" and the site's name where they fit. */}
      <SearchTitle
        title={area.content.search?.title.trim() || title}
        kind="guide_area"
        language={area.languageCode}
      />
      <div className="flex min-w-0 flex-col gap-10">
        <header {...languageAttributes(area.languageCode)} className="flex flex-col gap-3">
          <GuidesBreadcrumb steps={[{ label: title }]} isFromHub />
          {/* Smaller on phones: "Schreibratgeber" at 48 px is wider than the screen (S1-E18-08). */}
          <h1 className="m-0 type-title text-ink-heading min-[600px]:type-display">{title}</h1>
          {/* The area's line, then how many guides and in which order (board A12's lead). */}
          <p className="m-0 type-lead text-ink">
            {withBrand(area.content.summary)} {t('guides.orderLine', { count: guides.length })}
          </p>
        </header>
        <ol className="m-0 flex max-w-[880px] list-none flex-col gap-3 p-0">
          {guides.map((guide, index) => (
            <GuideRow key={guide.entryKey} guide={guide} number={index + 1} />
          ))}
        </ol>
      </div>
      <aside aria-label={t('guides.otherAreas')} className="flex min-w-0 flex-col gap-5">
        <OtherAreas areas={props.otherAreas} />
      </aside>
    </>
  );
}

/**
 * Renders the page.
 *
 * @param props.areaKey - the area's address, from GuidesRoutes
 * @returns the area page, GuideMissing, or nothing while it loads
 */
export function GuideAreaPage({ areaKey }: { areaKey: string }) {
  const { areas, guides, isLoaded, readFailed } = useGuides();
  // Step 1: the area and its guides; an area holding none counts as missing.
  const area = areas.find((candidate) => candidate.entryKey === areaKey);
  const areaGuides = guides.filter((guide) => guide.content.area === areaKey);
  // Step 2: the other areas that hold guides, with their counts, for the side column.
  const otherAreas = areas
    .filter((candidate) => candidate.entryKey !== areaKey)
    .map((candidate) => ({
      area: candidate,
      count: guides.filter((guide) => guide.content.area === candidate.entryKey).length,
    }))
    .filter((entry) => entry.count > 0);
  const isShown = area !== undefined && areaGuides.length > 0;
  // Step 3: "/guides/<guide>", the short address the spec lists as older, opens the guide at
  // its full address instead of saying it is missing.
  const guideHere = guides.find((guide) => guide.entryKey === areaKey);
  const linkTo = useWebsiteLink();
  if (!isShown && guideHere !== undefined) {
    return <Navigate replace to={linkTo(guidePath(guideHere.content.area, guideHere.entryKey))} />;
  }
  return (
    // Board A12: the main column and a 400 px side column from 1200 px (kit .hm). At least as tall
    // as the window, so the footer doesn't show first and jump (S1-E5-46).
    <PageContainer className="grid min-h-dvh grid-cols-1 content-start gap-12 pt-10 pb-16 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      {isShown && <AreaContent area={area} guides={areaGuides} otherAreas={otherAreas} />}
      {!isShown && (readFailed || isLoaded) && <GuideMissing readFailed={readFailed} />}
    </PageContainer>
  );
}

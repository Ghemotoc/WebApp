/**
 * AtlasSectionNav: the Story Atlas sections (stories S1-E17-06 and S1-E17-08, S1-E17-15,
 * S1-E17-17, S1-E17-22, S1-E17-27, S1-E17-29 and S1-E17-32): At a glance, Characters,
 * Relationships, Story world, Storyline, Ideas, Marketing and Readers (what readers can see).
 *
 * Redrawn in NEWLOOK-8a as boards E21 to E34 draw it (the kit's .atnav): the kicker "The plan",
 * then one 44 px row a section in plain words, with how many things it holds at the right
 * ("Characters 10", "Readers 3 on"; atlas_section_counts()). The open one is filled in Revolver
 * with white words in bold (violet at night, the selected-control colour), so it shows by fill
 * and weight, not colour alone (WCAG 1.4.1). The icons of CALM-9a are gone (board-fixes).
 * Two layouts, one list: on a desktop (from 1024 px) AtlasFrame shows it as a column, one
 * section a line; on tablets and phones it is one line that scrolls sideways by swipe, trackpad
 * and keyboard, with no scrollbar showing (Robert, 23 Nov 2026: no scrollbars in any widget).
 * Real links with aria-current on the one open now, so a screen reader says where the writer is.
 * A book in a series shows the series first in a lilac box, linking to the series Atlas
 * (PREMIUM-2b, board E42; the kit's .atser).
 * Since NEWLOOK-8a-2 (board E38) the menu shows only the areas the plan shows (a book of poems:
 * Notes and Order of poems, named for its category), Readers says "off" while readers see
 * nothing, and "+ Add Characters and Relationships" under the list adds the missing areas.
 * Who uses it: AtlasFrame. What it calls: useBookSeries, useAtlasSectionCounts, useSectionName and
 * AddPlanAreasLink.
 */
import { useLayoutEffect, useRef } from 'react';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { cn } from '@/lib/utils';

import type { AtlasSectionCounts } from '../api/sectionCounts';
import { useAtlasSectionCounts } from '../hooks/useAtlasSectionCounts';
import { useSectionName } from '../hooks/useSectionName';
import { useBookSeries } from '../hooks/useSeriesItems';
import { atlasSectionPaths, type AtlasSection } from '../lib/atlasSections';
import { isSectionShown } from '../lib/planAreas';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AddPlanAreasLink } from './AddPlanAreasLink';

export type { AtlasSection } from '../lib/atlasSections';

/** The sections in menu order. */
const sections: AtlasSection[] = [
  'glance',
  'characters',
  'connections',
  'bible',
  'storyline',
  'ideas',
  'marketing',
  'readers',
];

/** Which count stands beside each section; At a glance and Marketing have none (boards E21 to E34). */
/** The count fields only: the counts also carry the category and the areas shown. */
type CountField = 'characters' | 'relationships' | 'world' | 'storyline' | 'ideas' | 'readers';

const sectionCountKeys: Partial<Record<AtlasSection, CountField>> = {
  characters: 'characters',
  connections: 'relationships',
  bible: 'world',
  storyline: 'storyline',
  ideas: 'ideas',
  readers: 'readers',
};

/** How the list is laid out: a side menu (desktop) or a sideways line (tablet and phone). */
export type AtlasNavLayout = 'side' | 'line';

/**
 * The words beside one section: its count, "3 on" or "off" for Readers (board E38), or nothing
 * (no count for the section, or the counts still loading).
 *
 * @param section - the section
 * @param counts - the story's counts, or undefined while they load
 * @param readersWords - turns a count of areas into "3 on", or 0 into "off"
 * @returns the text, or null
 */
function countText(
  section: AtlasSection,
  counts: AtlasSectionCounts | undefined,
  readersWords: (count: number) => string,
): string | null {
  const key = sectionCountKeys[section];
  if (key === undefined || counts === undefined) return null;
  const count = counts[key];
  if (section !== 'readers') return String(count);
  return readersWords(count);
}

/**
 * Renders the sections.
 *
 * @param props.slug - the story open now
 * @param props.current - the section open now, or null when none is (the search page)
 * @param props.layout - "side" for the desktop column, "line" for the scrolling line
 * @returns the navigation
 */
export function AtlasSectionNav({
  slug,
  current,
  layout,
}: {
  slug: string;
  current: AtlasSection | null;
  layout: AtlasNavLayout;
}) {
  const { t } = useAtlasTranslation();
  const counts = useAtlasSectionCounts(slug);
  const sectionName = useSectionName(slug);
  /** "3 on", or "off" while readers see nothing (board E38). */
  const readersWords = (count: number) =>
    count > 0 ? t('nav.readersOn', { count }) : t('nav.readersOff');
  // The side column stacks the links; the line keeps them on one row that scrolls.
  const listLayout =
    layout === 'side' ? 'flex-col gap-1' : 'flex-nowrap gap-1 overflow-x-auto pb-1';
  const listRef = useCurrentInView(current, counts !== undefined);
  return (
    <nav aria-label={t('nav.label')} className="flex min-w-0 flex-col gap-2">
      {layout === 'side' && <SeriesHeading slug={slug} />}
      {layout === 'side' && <h2 className="m-0 eyebrow px-3">{t('nav.label')}</h2>}
      <ul ref={listRef} className={cn('m-0 flex list-none p-0', listLayout)}>
        {layout === 'line' && <SeriesLineItem slug={slug} />}
        {sections
          .filter((section) => isSectionShown(section, counts?.areas))
          .map((section) => (
            <li key={section} className="shrink-0">
              <SectionLink
                address={`/plan/s/${slug}${atlasSectionPaths[section]}`}
                isCurrent={section === current}
                label={sectionName(section)}
                count={countText(section, counts, readersWords)}
              />
            </li>
          ))}
      </ul>
      {layout === 'side' && <AddPlanAreasLink slug={slug} areas={counts?.areas} />}
    </nav>
  );
}

/**
 * Scrolls the sideways line so the section open now stands in it: on a phone Marketing and Readers
 * are past the edge, and the line said nothing about where the writer was (S1-E17-36). Only the
 * line moves, never the page.
 *
 * @param current - the section open now
 * @param areCountsLoaded - true once the counts widened the links, so the place is final
 * @returns the ref for the list
 */
function useCurrentInView(current: AtlasSection | null, areCountsLoaded: boolean) {
  const listRef = useRef<HTMLUListElement>(null);
  useLayoutEffect(() => {
    const list = listRef.current;
    const link = list?.querySelector<HTMLElement>('[aria-current="page"]');
    if (!list || !link) return;
    // The link's middle over the line's middle; the browser stops at either end by itself.
    const listBox = list.getBoundingClientRect();
    const linkBox = link.getBoundingClientRect();
    list.scrollLeft += linkBox.left + linkBox.width / 2 - (listBox.left + listBox.width / 2);
  }, [current, areCountsLoaded]);
  return listRef;
}

/** The series' Atlas address and name for a book in a series, or null. */
function useSeriesLink(slug: string) {
  const series = useBookSeries(slug);
  if (series === undefined || series === null) return null;
  return { address: `/plan/series/${series.slug}`, name: series.name };
}

/**
 * Desktop: the series in a lilac box above the sections, "Series" over its name (PREMIUM-2b,
 * boards E41 and E42, with their folder icon; the kit's .atser). The box opens the series Atlas.
 * Nothing for a book in no series.
 */
function SeriesHeading({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const link = useSeriesLink(slug);
  if (link === null) return null;
  return (
    <Link
      to={link.address}
      className="mb-2 flex items-center gap-3 rounded-field border border-hero-line bg-hero p-3 type-label font-semibold text-ink-heading no-underline"
    >
      <ActionIcon name="folder" />
      <span className="flex min-w-0 flex-col">
        <span className="type-meta font-normal">{t('series.atlas.eyebrow')}</span>
        <span className="wrap-anywhere">{link.name}</span>
      </span>
    </Link>
  );
}

/** Tablet and phone: the series' name first in the sideways line, with the folder icon. */
function SeriesLineItem({ slug }: { slug: string }) {
  const { t } = useAtlasTranslation();
  const link = useSeriesLink(slug);
  if (link === null) return null;
  return (
    <li className="shrink-0">
      <Link
        to={link.address}
        className="flex min-h-11 items-center gap-3 rounded-field px-3 type-body font-semibold whitespace-nowrap text-ink-heading no-underline hover:bg-tint"
      >
        <ActionIcon name="folder" />
        <span className="sr-only">{t('series.atlas.eyebrow')}: </span>
        {link.name}
      </Link>
    </li>
  );
}

/** One section's link: its name and count; the open one is filled, with white words in bold. */
function SectionLink({
  address,
  isCurrent,
  label,
  count,
}: {
  address: string;
  isCurrent: boolean;
  label: string;
  count: string | null;
}) {
  return (
    <Link
      to={address}
      aria-current={isCurrent ? 'page' : undefined}
      className={cn(
        'flex min-h-11 items-center gap-3 rounded-field px-3 type-label whitespace-nowrap no-underline',
        isCurrent
          ? 'bg-chip-on font-semibold text-chip-on-text'
          : 'font-normal text-ink hover:bg-tint',
      )}
    >
      {label}
      {count !== null && (
        <span
          className={cn(
            'ml-auto type-meta font-normal',
            isCurrent ? 'text-chip-on-text' : 'text-ink-muted',
          )}
        >
          {count}
        </span>
      )}
    </Link>
  );
}

/**
 * The links of the writing guides' pages in their first HTML (S1-E5-35, part 2).
 *
 * Why: a crawler that runs no JavaScript found no guide from /guides. These are the links the
 * screens show: the Guides home its picks, its areas and this month's guides (GuidesHomePage), an
 * area page every guide of the area and the other areas (GuideAreaPage). So every guide is two
 * links away from /guides, and no list is made for crawlers only.
 * Language: guide_cards() and website_content() answer in the page's language, and every link keeps it.
 * Who calls it: server/page-links.ts. What it calls: the guides' own order
 * (src/lib/guideOrder.ts), so the server and the screen never pick different guides.
 */
import { guideAreaPath, guidePath } from '../src/features/guides/lib/guideAddresses.ts';
import {
  areasInOrder,
  guidesInOrder,
  guidesPickedFor,
  newThisMonth,
  startHereMost,
} from '../src/lib/guideOrder.ts';

import { localPath, type PageAnswers, type PageLink } from './link-parts.ts';

/** One row of guide_cards() or website_content(); only the parts a link needs. */
interface LiveRow {
  entry_key: string;
  show_from: string;
  content: Record<string, unknown>;
}

/**
 * The rows of one read among a page's answers (link-reads.ts makes both).
 *
 * @param answers - the page's answers, by request
 * @param functionName - "guide_cards", or "website_content" for the areas
 * @returns the rows; none while the read is missing
 */
function liveRows(
  answers: PageAnswers,
  functionName: 'guide_cards' | 'website_content',
): LiveRow[] {
  const isWanted = (key: string) =>
    key.startsWith(`rpc/${functionName} `) &&
    (functionName === 'guide_cards' || key.includes('"wanted_kind":"guide_area"'));
  const rows = Object.entries(answers).find(([key]) => isWanted(key))?.[1];
  return Array.isArray(rows) ? (rows as LiveRow[]) : [];
}

/** A guide or an area with the parts its order and its link need. */
interface LinkedEntry {
  entryKey: string;
  showFrom: string;
  content: { title: string; area: string; order: number; picks: string[] };
}

/**
 * One row in the shape the guides' own rules read. Only the parts those rules and a link use are
 * filled in.
 *
 * @param row - the live row
 * @returns its address, its day and the few fields of its content
 */
function entryOf(row: LiveRow): LinkedEntry {
  const { title, area, order, picks } = row.content;
  return {
    entryKey: row.entry_key,
    showFrom: row.show_from,
    content: {
      title: typeof title === 'string' ? title : '',
      area: typeof area === 'string' ? area : '',
      order: typeof order === 'number' ? order : 0,
      picks: Array.isArray(picks) ? picks.map(String) : [],
    },
  };
}

/** A guide's link. */
function guideLink(guide: LinkedEntry, language: string): PageLink {
  const { area, title } = guide.content;
  return { href: localPath(language, guidePath(area, guide.entryKey)), text: title };
}

/**
 * The own links of the Guides home or of an area.
 *
 * @param path - the path without its language ("/guides", "/guides/characters")
 * @param language - the page's language
 * @param answers - the page's answers
 * @param today - today's date, for "New this month"; tests can fix it
 * @returns the links; none for a guide, an author and an address that is no area
 */
export function guideLinks(
  path: string,
  language: string,
  answers: PageAnswers,
  today: Date = new Date(),
): PageLink[] {
  // Step 1: the live guides and areas, in the pages' own order; an area without a guide isn't shown.
  const areas = areasInOrder(liveRows(answers, 'website_content').map(entryOf));
  const guides = guidesInOrder(liveRows(answers, 'guide_cards').map(entryOf), areas);
  const areaLinks = areas
    .filter((area) => guides.some((guide) => guide.content.area === area.entryKey))
    .map((area) => ({
      href: localPath(language, guideAreaPath(area.entryKey)),
      text: area.content.title,
    }));
  // Step 2: the Guides home: "Start here", the areas and "New this month".
  if (path === '/guides') {
    const picks = guidesPickedFor(guides, 'guides_home', startHereMost);
    return [
      ...picks.map((guide) => guideLink(guide, language)),
      ...areaLinks,
      ...newThisMonth(guides, today).map((guide) => guideLink(guide, language)),
    ];
  }
  // Step 3: an area: its guides, then the other areas, as the screen shows them.
  const [, areaKey] = /^\/guides\/([^/]+)$/.exec(path) ?? [];
  const inArea = guides.filter((guide) => guide.content.area === areaKey);
  if (inArea.length === 0) return [];
  const ownAddress = localPath(language, path);
  const otherAreas = areaLinks.filter((link) => link.href !== ownAddress);
  return [...inArea.map((guide) => guideLink(guide, language)), ...otherAreas];
}

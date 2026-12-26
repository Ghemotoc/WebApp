/**
 * Puts the live guides, areas and authors in the order the pages show them (story GUIDES-2).
 *
 * Who calls it: useGuides. Pure functions, so the order rules are tested on their own
 * (arrangeGuides.test.ts).
 * The rules themselves are in src/lib/guideOrder.ts, which the page server reads too.
 */
import type { ParsedEntry } from '@/features/website/hooks/useWebsiteContent';
import { areasInOrder, guidesHomeAreaKey, guidesInOrder, guidesPickedFor } from '@/lib/guideOrder';
import type {
  GuideAreaContent,
  GuideAuthorContent,
  GuideContent,
  GuidePickPlace,
} from '@/schemas/guides';

/** One live guide, area or author, as useWebsiteContent gives it. */
export type GuideEntry = ParsedEntry<GuideContent>;
export type GuideAreaEntry = ParsedEntry<GuideAreaContent>;
export type GuideAuthorEntry = ParsedEntry<GuideAuthorContent>;

/** Everything the Guides pages need, in order. */
export interface ArrangedGuides {
  /** The live areas, in staff's order, the home entry left out. */
  areas: GuideAreaEntry[];
  /** The Guides home page's own title and line, when staff wrote them. */
  home: GuideAreaEntry | undefined;
  /** The live guides whose area is live, area by area. */
  guides: GuideEntry[];
  authors: GuideAuthorEntry[];
}

/**
 * Arranges the three lists.
 *
 * @param lists - the live guides, areas and authors as read
 * @returns the areas, the home entry, the guides and the authors, in the pages' order
 */
export function arrangeGuides(lists: {
  guides: GuideEntry[];
  areas: GuideAreaEntry[];
  authors: GuideAuthorEntry[];
}): ArrangedGuides {
  const areas = areasInOrder(lists.areas);
  const home = lists.areas.find((area) => area.entryKey === guidesHomeAreaKey);
  const guides = guidesInOrder(lists.guides, areas);
  return { areas, home, guides, authors: lists.authors };
}

/**
 * The guides to show under "Next" (board A13): the guide's own related guides when staff picked
 * them, else the guides after it in its area, then before it, two at most.
 *
 * @param guide - the guide being read
 * @param guides - every live guide, arranged
 * @returns up to two other guides
 */
export function nextGuidesFor(guide: GuideEntry, guides: GuideEntry[]): GuideEntry[] {
  const others = guides.filter((candidate) => candidate.entryKey !== guide.entryKey);
  // Step 1: staff's picks, in their order, when they are live.
  const picked = guide.content.related
    .map((key) => others.find((candidate) => candidate.entryKey === key))
    .filter((candidate): candidate is GuideEntry => candidate !== undefined);
  if (picked.length > 0) return picked.slice(0, 2);
  // Step 2: otherwise the area's next guides, wrapping round to its first ones.
  const sameArea = guides.filter((candidate) => candidate.content.area === guide.content.area);
  const place = sameArea.findIndex((candidate) => candidate.entryKey === guide.entryKey);
  const wrapped = [...sameArea.slice(place + 1), ...sameArea.slice(0, Math.max(place, 0))];
  return wrapped.slice(0, 2);
}

/**
 * The guides staff picked for one place in the app (GUIDES-5), in the Guides pages' order.
 *
 * @param guides - the arranged live guides (arrangeGuides().guides)
 * @param place - "home" (Home's "Tools for the next chapter"), "hub" (the Writers' hub),
 *   "guides_home" (the Guides home's "Start here") or "write" (the empty Write page, GUIDES-6)
 * @param count - how many at most
 * @returns the picked guides, at most `count`
 */
export function pickedGuides(
  guides: GuideEntry[],
  place: GuidePickPlace,
  count: number,
): GuideEntry[] {
  return guidesPickedFor(guides, place, count);
}

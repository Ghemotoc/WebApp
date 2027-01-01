/**
 * Sorts the guide versions into the lists of Staff › Guides (story GUIDES-4; staff board S10:
 * Drafts, Waiting for review, Published and Due for review, plus Areas and Authors).
 *
 * Who calls it: GuidesStaffPage, with what hooks/useGuideEditor.ts read.
 * What it calls: sortEntryVersions() from the website editors, so live, scheduled and earlier
 * versions follow the same rule as the database's cms_live_versions().
 */
import { guideContentSchema, type GuideContentKind } from '@/schemas/guides';

import { sortEntryVersions, type EntryVersions } from '@/features/website/lib/versionState';

import type { GuideReview, GuideVersion } from '../api/staff/guideEditor';

/** The editor's tabs, in the order they show. */
export const guideEditorTabs = [
  'drafts',
  'waiting',
  'published',
  'due',
  'areas',
  'authors',
] as const;
export type GuideEditorTab = (typeof guideEditorTabs)[number];

/** One guide, area or author in the picked language, with its versions sorted. */
export interface GuideEditorEntry {
  kind: GuideContentKind;
  entryKey: string;
  versions: EntryVersions;
  /** The draft's review, or null when it has none (or there is no draft). */
  review: GuideReview | null;
  /** Who last saved the draft; never shown, only compared with the signed-in person. */
  draftSavedBy: string | null;
}

/**
 * Groups the versions by kind and address.
 *
 * @param versions - every guide version in one language
 * @param reviews - the reviews of its drafts
 * @param today - today in Romania ("2026-12-01")
 * @returns one entry per guide, area and author, in address order
 */
export function guideEditorEntries(
  versions: GuideVersion[],
  reviews: GuideReview[],
  today: string,
): GuideEditorEntry[] {
  // Step 1: the versions of each entry together.
  const groups = new Map<string, GuideVersion[]>();
  for (const version of versions) {
    const key = `${version.kind}|${version.entryKey}`;
    groups.set(key, [...(groups.get(key) ?? []), version]);
  }
  // Step 2: each entry's versions sorted, with its draft's review and author.
  const entries = [...groups.values()].map((group) => {
    const sorted = sortEntryVersions(group, today);
    const draft = group.find((version) => version.id === sorted.draft?.id) ?? null;
    return {
      kind: group[0]?.kind as GuideContentKind,
      entryKey: group[0]?.entryKey ?? '',
      versions: sorted,
      review: reviews.find((review) => review.versionId === draft?.id) ?? null,
      draftSavedBy: draft?.savedBy ?? null,
    };
  });
  return entries.sort((first, second) => first.entryKey.localeCompare(second.entryKey));
}

/**
 * The day a live guide is due to be checked again, or null.
 *
 * @param entry - a guide
 * @returns its review date ("2027-05-28")
 */
export function reviewDayOf(entry: GuideEditorEntry): string | null {
  // Only the one field is read, so a live guide saved before a field was added still counts.
  const parsed = guideContentSchema
    .pick({ reviewBy: true })
    .safeParse(entry.versions.live?.content);
  return parsed.success ? (parsed.data.reviewBy ?? null) : null;
}

/**
 * Whether a guide is due to be checked again: live, and its review day has come (GUIDES-4
 * criterion 3).
 *
 * @param entry - a guide
 * @param today - today in Romania
 * @returns true when it is due
 */
function isDue(entry: GuideEditorEntry, today: string): boolean {
  const reviewDay = reviewDayOf(entry);
  return entry.versions.live !== null && reviewDay !== null && reviewDay <= today;
}

/** Which guides each guide tab lists. */
const guideTabRules: Record<
  Exclude<GuideEditorTab, 'areas' | 'authors'>,
  (entry: GuideEditorEntry, today: string) => boolean
> = {
  drafts: (entry) => entry.versions.draft !== null && entry.review?.state !== 'waiting',
  waiting: (entry) => entry.versions.draft !== null && entry.review?.state === 'waiting',
  published: (entry) => entry.versions.live !== null,
  due: isDue,
};

/**
 * Whether an entry belongs in a tab.
 *
 * @param entry - the entry
 * @param tab - the tab
 * @param today - today in Romania
 * @returns true when the tab lists it
 */
function isInTab(entry: GuideEditorEntry, tab: GuideEditorTab, today: string): boolean {
  if (tab === 'areas') return entry.kind === 'guide_area';
  if (tab === 'authors') return entry.kind === 'guide_author';
  return entry.kind === 'guide' && guideTabRules[tab](entry, today);
}

/**
 * The entries one tab lists.
 *
 * @param entries - every entry (guideEditorEntries)
 * @param tab - the tab
 * @param today - today in Romania
 * @returns the tab's entries, in address order
 */
export function entriesOfTab(
  entries: GuideEditorEntry[],
  tab: GuideEditorTab,
  today: string,
): GuideEditorEntry[] {
  return entries.filter((entry) => isInTab(entry, tab, today));
}

/**
 * The newest content of an entry: its draft, then the scheduled version, then the live one,
 * then the latest earlier one.
 *
 * @param entry - the entry
 * @returns the content, or undefined for a new entry
 */
export function newestContentOf(entry: GuideEditorEntry | null): unknown {
  if (entry === null) return undefined;
  const { draft, scheduled, live, earlier } = entry.versions;
  return (draft ?? scheduled ?? live ?? earlier[0] ?? null)?.content;
}

/**
 * A few words saying what a version holds: a guide's or area's title, or an author's name.
 *
 * @param content - the version's content
 * @returns the title or name, or empty text
 */
export function titleOfContent(content: unknown): string {
  if (typeof content !== 'object' || content === null) return '';
  const { title, name } = content as { title?: unknown; name?: unknown };
  return [title, name].find((value): value is string => typeof value === 'string') ?? '';
}

/**
 * The English guide a translation goes live beside: the one waiting for its day, or the live one.
 *
 * @param englishVersions - every guide version in English
 * @param entryKey - the guide's address, or null while it has none
 * @param today - today in Romania
 * @returns its content, or undefined when no English guide is published
 */
export function englishContentOf(
  englishVersions: GuideVersion[],
  entryKey: string | null,
  today: string,
): unknown {
  const own = englishVersions.filter(
    (version) => version.kind === 'guide' && version.entryKey === entryKey,
  );
  const { scheduled, live } = sortEntryVersions(own, today);
  return (scheduled ?? live)?.content;
}

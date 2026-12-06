/**
 * versionDescription: what a chapter's version is, as History's box says it under its moment
 * (NEWLOOK-7b, board D20): "Published · what readers saw until today" for a published text a
 * later publish replaced, "Published · what readers see now" for the text readers have now, and
 * "Autosave · the draft as it stood then" for a draft kept while writing.
 *
 * Who calls it: ChapterHistoryBox. What it calls: versionDay; the words come from the editor's
 * locale files (history.describe).
 * Tests: versionDescription.test.ts.
 */
import type { TFunction } from 'i18next';

import type { ChapterVersionSummary } from '../api/chapterHistory';

import { versionDay } from './versionMoment';

/** A version readers saw: a publish or an update of the published text. */
function isReadersText(version: ChapterVersionSummary): boolean {
  return version.reason === 'published' || version.reason === 'edited';
}

/**
 * The next text readers got after this one: the nearest newer published or updated version.
 *
 * @param versions - every version, newest first
 * @returns the newer version, or null when this one is the newest readers got
 */
function replacedBy(
  version: ChapterVersionSummary,
  versions: ChapterVersionSummary[],
): ChapterVersionSummary | null {
  const index = versions.findIndex((candidate) => candidate.id === version.id);
  for (let newer = index - 1; newer >= 0; newer -= 1) {
    const candidate = versions[newer];
    if (candidate !== undefined && isReadersText(candidate)) return candidate;
  }
  return null;
}

/** The version to describe, with the list it sits in. */
export interface DescribedVersion {
  /** The version shown in the box. */
  version: ChapterVersionSummary;
  /** Every listed version, newest first. */
  versions: ChapterVersionSummary[];
  /** True while the chapter is published. */
  isPublished: boolean;
}

/**
 * Says what a version is.
 *
 * @param t - the editor's translations
 * @param language - the interface language, for the day's words
 * @param described - the version, the list and whether the chapter is published
 * @returns the line under the box's eyebrow
 */
export function versionDescription(
  t: TFunction,
  language: string,
  { version, versions, isPublished }: DescribedVersion,
): string {
  if (!isReadersText(version)) return t(`history.describe.${version.reason}`);
  const reason = version.reason;
  const newer = replacedBy(version, versions);
  if (newer !== null) {
    return t(`history.describe.${reason}Until`, { day: versionDay(newer.createdAt, language) });
  }
  return t(isPublished ? `history.describe.${reason}Now` : `history.describe.${reason}Last`);
}

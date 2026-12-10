/**
 * planRowFacts: works out the facts under each plan's title on /plan (board E20; user stories
 * bundle 6, story 6.1; redrawn as plan cards in NEWLOOK-8a).
 *
 * Under the title a card has the writing status and genre, then a meter of the words against the
 * target, then a line such as "9,400 of 30,000 words · 6 chapters out · edited Monday". The board
 * draws that line six ways and doesn't say when each part shows, so this file holds the builder's
 * reading (noted in docs/board-fixes.md):
 * - the words: "X of Y words" while the story has a target and isn't finished, otherwise "X words"
 *   alone (The Map in the Attic), and the meter only beside "X of Y";
 * - the published parts ("6 chapters out", "3 essays out", "7 poems out", or "not published"),
 *   left out only for a plan in progress worked on in the last day, where the edit says more
 *   (The Salt Mine Choir: "edited 10 min ago");
 * - "edited …" on plans in progress only: a finished or paused plan isn't being worked on.
 * Who calls it: components/PlanCard.tsx. What it calls: lib/planGroups.ts (which shelf a status
 * is on). Plain logic, unit-tested in planRowFacts.test.ts.
 */
import type { StoryPlanSummary } from '../api/storyPlanList';

import type { TargetUnit } from './planAreas';
import { planGroupOf } from './planGroups';
import { writtenInUnit } from './planProgress';

/** How long an edit counts as recent enough to stand in for the published parts: one day. */
const recentEditMilliseconds = 24 * 60 * 60 * 1000;

/**
 * The words fact: "X of Y words", or "X words" alone; for a target in poems or lines the unit
 * says which ("8 of 30 poems", NEWLOOK-8a-2, board E38).
 */
export type PlanWordsFact =
  | { kind: 'ofTarget'; written: number; target: number; unit: TargetUnit }
  | { kind: 'wordsOnly'; written: number; unit: TargetUnit };

/** The published parts, before they are put into words. */
export type PlanPublishedFact =
  { kind: 'chaptersOut' | 'poemsOut' | 'essaysOut'; count: number } | { kind: 'notPublished' };

/** Everything a plan card says under its title, before it is put into words. */
export interface PlanCardFacts {
  words: PlanWordsFact;
  /** How far the words are towards the target, 0 to 100, for the meter; null draws no meter. */
  percent: number | null;
  /** The published parts, or null when the card leaves them out. */
  published: PlanPublishedFact | null;
  /** When the plan was last edited, or null when the card doesn't say. */
  editedAt: string | null;
}

/**
 * Picks the words fact for a plan.
 *
 * @param plan - the plan's summary from my_story_plans()
 * @returns "of target" while the story has a target and isn't finished, otherwise the words alone
 */
export function planWordsFact(plan: StoryPlanSummary): PlanWordsFact {
  // Step 1: count in the target's own unit (words, poems or lines; board E38).
  const unit = plan.targetUnit;
  const written = writtenInUnit(unit, {
    words: plan.wordsWritten,
    lines: plan.linesWritten,
    poems: plan.chapterCount,
  });
  // Step 2: a finished story has reached its end, so the target no longer says anything (E20).
  if (plan.writingStatus === 'finished' || plan.wordTarget <= 0) {
    return { kind: 'wordsOnly', written, unit };
  }
  return { kind: 'ofTarget', written, target: plan.wordTarget, unit };
}

/**
 * Names the published parts the way the story's category counts them.
 *
 * @param categorySlug - the story's category (fiction, poetry, nonfiction_essays)
 * @returns the kind of "out" fact: poems for poetry, essays for essays, chapters otherwise
 */
function publishedKind(categorySlug: string): 'chaptersOut' | 'poemsOut' | 'essaysOut' {
  if (categorySlug === 'poetry') return 'poemsOut';
  if (categorySlug === 'nonfiction_essays') return 'essaysOut';
  return 'chaptersOut';
}

/**
 * Counts the published parts, or says there are none.
 *
 * @param plan - the plan's summary
 * @param categorySlug - the story's category, which names its parts
 * @returns the published fact
 */
export function planPublishedFact(plan: StoryPlanSummary, categorySlug: string): PlanPublishedFact {
  if (plan.publishedChapters > 0) {
    return { kind: publishedKind(categorySlug), count: plan.publishedChapters };
  }
  return { kind: 'notPublished' };
}

/**
 * Works out the meter's fill.
 *
 * @param words - the words fact
 * @returns the share of the target written, 0 to 100, or null when there is no target to measure
 */
function meterPercent(words: PlanWordsFact): number | null {
  if (words.kind !== 'ofTarget') return null;
  return Math.min(100, Math.round((words.written / words.target) * 100));
}

/**
 * Picks every fact a plan card shows under its title (the rules are in the header).
 *
 * @param plan - the plan's summary from my_story_plans()
 * @param categorySlug - the story's category, which names its parts
 * @param now - the time to measure "recent" from (a parameter so tests can fix it)
 * @returns the card's facts
 */
export function planCardFacts(
  plan: StoryPlanSummary,
  categorySlug: string,
  now: Date = new Date(),
): PlanCardFacts {
  const words = planWordsFact(plan);
  const isInProgress = planGroupOf(plan.writingStatus) === 'inProgress';
  // Step 1: a plan in progress says when it was last touched; a finished or paused one doesn't.
  const editedAt = isInProgress ? plan.editedAt : null;
  // Step 2: an edit in the last day stands in for the published parts on a plan in progress.
  const isRecentEdit = now.getTime() - new Date(plan.editedAt).getTime() < recentEditMilliseconds;
  const published = isInProgress && isRecentEdit ? null : planPublishedFact(plan, categorySlug);
  return { words, percent: meterPercent(words), published, editedAt };
}

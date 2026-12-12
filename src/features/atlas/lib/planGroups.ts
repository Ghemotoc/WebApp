/**
 * planGroups: sorts the writer's plans on /plan into the three coloured shelves of board E20
 * (NEWLOOK-8a).
 *
 * The board puts each plan on one shelf by the writer's own writing status (never what readers
 * see): lilac "In progress" for Planning, Drafting, Revising and Editing, yellow "Finished" and
 * sky "On hold". Inside a shelf the plans keep the server's order, the newest edit first
 * (my_story_plans() sorts them; story 6.1). A shelf with no plans isn't drawn.
 * Who calls it: components/AtlasHomePage.tsx. What it calls: nothing (plain logic, unit-tested in
 * planGroups.test.ts).
 */
import type { WritingStatus } from '../api/storyPlans';

/** The three shelves, in the order the board draws them. */
export const planGroupKinds = ['inProgress', 'finished', 'onHold'] as const;

/** One shelf's name. */
export type PlanGroupKind = (typeof planGroupKinds)[number];

/** One shelf and the plans on it. */
export interface PlanGroup<Item> {
  kind: PlanGroupKind;
  items: Item[];
}

/**
 * Names the shelf a writing status belongs on (board E20).
 *
 * @param status - the writer's own writing status
 * @returns finished and on hold have their own shelves; every other status is in progress
 */
export function planGroupOf(status: WritingStatus): PlanGroupKind {
  if (status === 'finished') return 'finished';
  if (status === 'on_hold') return 'onHold';
  return 'inProgress';
}

/**
 * Puts each plan on its shelf, keeping the order the plans came in.
 *
 * @param items - the plans, the newest edit first
 * @param statusOf - reads one plan's writing status
 * @returns the shelves that have plans, in the board's order
 */
export function groupPlans<Item>(
  items: Item[],
  statusOf: (item: Item) => WritingStatus,
): PlanGroup<Item>[] {
  // Step 1: one empty shelf per kind, so the board's order holds whatever comes first.
  const shelves = new Map<PlanGroupKind, Item[]>(planGroupKinds.map((kind) => [kind, []]));
  // Step 2: each plan onto its shelf, in the order it came.
  for (const item of items) shelves.get(planGroupOf(statusOf(item)))?.push(item);
  // Step 3: only the shelves with something on them are drawn.
  return planGroupKinds
    .map((kind) => ({ kind, items: shelves.get(kind) ?? [] }))
    .filter((group) => group.items.length > 0);
}

/**
 * planBlocks: reads the words of the two Plans page blocks, Plan cards and Plan table (bundle
 * PLANS-1, board A10b of the website new look, canvas V61, V64, V67 and V68).
 *
 * Why plain lines: staff edit these blocks in the landing page editor's ordinary text boxes, so
 * the counters, limits and side-by-side languages work as for every other block. The format is
 * the one landing_plan_problems() checks before publishing (…_plans_page_and_offer_banner.sql):
 *   Plan cards, "plans":   "## Name | State line | Opening line" starts a card (the opening line,
 *                          such as "Everything in Free, plus:", is optional); every other line is
 *                          one line of that card's list.
 *   Plan table, "columns": one line per plan, "Name | State line".
 *   Plan table, "rows":    "# Group" starts a group; every other line is one feature:
 *                          "Feature | Benefit line | one value per plan | optional tip".
 *                          ✓ (or yes, da) is a tick, ✗ (or no, nu) a grey cross, anything else
 *                          is words ("30 days").
 * The editor's preview draws a draft before Publish checks it, so a broken line is skipped here,
 * never drawn half-read.
 * Who calls it: components/PlanCardsBlock.tsx and PlanTableBlock.tsx. What it calls: nothing.
 */

/** One plan card: its name, its state ("Coming soon"), its opening line and its list. */
export interface PlanCard {
  name: string;
  state: string;
  /** "Everything in Free, plus:", or empty. */
  opening: string;
  lines: string[];
}

/** One plan column of the table: its name and its state line. */
export interface PlanColumn {
  name: string;
  state: string;
}

/** One cell of the table: a tick, a grey cross or a few words. */
export type PlanCell = { kind: 'yes' } | { kind: 'no' } | { kind: 'words'; words: string };

/** One feature row: its name, its benefit line, one cell per plan and an optional tip. */
export interface PlanFeature {
  name: string;
  benefit: string;
  cells: PlanCell[];
  /** The "i" tip's words, or empty for no tip. */
  tip: string;
}

/** One group of rows ("Reading"); rows before the first group have an empty name. */
export interface PlanGroup {
  name: string;
  features: PlanFeature[];
}

/** The values that draw a tick and a grey cross (the copy doc's ✓ and ✗, or the words). */
const tickValues = new Set(['✓', '✔', 'yes', 'da']);
const crossValues = new Set(['✗', '✘', 'no', 'nu']);

/**
 * The trimmed, non-empty lines of a field, as landing_plan_lines() reads them.
 *
 * @param words - the field's words
 * @returns the lines in order
 */
export function planLines(words: string): string[] {
  return words
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line !== '');
}

/**
 * The parts of one line between its "|" marks, each trimmed.
 *
 * @param line - one line
 * @returns the parts
 */
function partsOf(line: string): string[] {
  return line.split('|').map((part) => part.trim());
}

/**
 * Reads the cards of a Plan cards block. Lines before the first card are skipped, and so is a
 * card with no name.
 *
 * @param words - the "plans" field
 * @returns the cards in order
 */
export function parsePlanCards(words: string): PlanCard[] {
  const cards: PlanCard[] = [];
  let current: PlanCard | null = null;
  for (const line of planLines(words)) {
    // Step 1: "## Name | State | Opening" starts a card.
    if (line.startsWith('## ')) {
      const [name = '', state = '', opening = ''] = partsOf(line.slice(3));
      current = name === '' ? null : { name, state, opening, lines: [] };
      if (current !== null) cards.push(current);
      continue;
    }
    // Step 2: every other line is one line of the current card's list.
    current?.lines.push(line);
  }
  return cards;
}

/**
 * Reads the plan columns of a Plan table block. A line with no name is skipped.
 *
 * @param words - the "columns" field
 * @returns the columns in order
 */
export function parsePlanColumns(words: string): PlanColumn[] {
  return planLines(words)
    .map((line) => {
      const [name = '', state = ''] = partsOf(line);
      return { name, state };
    })
    .filter((column) => column.name !== '');
}

/**
 * Reads one value: a tick, a grey cross or words.
 *
 * @param value - the value as written
 * @returns the cell
 */
export function planCellOf(value: string): PlanCell {
  const lowered = value.toLowerCase();
  if (tickValues.has(lowered)) return { kind: 'yes' };
  if (crossValues.has(lowered)) return { kind: 'no' };
  return { kind: 'words', words: value };
}

/**
 * Reads one feature line, or null when it doesn't have a name, a benefit line and one value per
 * plan (with at most one tip after them).
 *
 * @param line - one line of the "rows" field
 * @param columnCount - how many plans the table has
 * @returns the feature, or null
 */
export function parsePlanFeature(line: string, columnCount: number): PlanFeature | null {
  const parts = partsOf(line);
  // Step 1: name, benefit, the values, then an optional tip; anything else is broken.
  if (parts.length !== columnCount + 2 && parts.length !== columnCount + 3) return null;
  const [name = '', benefit = '', ...rest] = parts;
  const values = rest.slice(0, columnCount);
  // Step 2: every part but the tip must be written.
  if (name === '' || benefit === '' || values.some((value) => value === '')) return null;
  return { name, benefit, cells: values.map(planCellOf), tip: rest[columnCount] ?? '' };
}

/**
 * Reads the rows of a Plan table block, in their groups.
 *
 * @param words - the "rows" field
 * @param columnCount - how many plans the table has
 * @returns the groups in order; a group with no feature is left out
 */
export function parsePlanRows(words: string, columnCount: number): PlanGroup[] {
  const groups: PlanGroup[] = [];
  let current: PlanGroup | null = null;
  for (const line of planLines(words)) {
    // Step 1: "# Reading" starts a group.
    if (line.startsWith('# ')) {
      current = { name: line.slice(2).trim(), features: [] };
      groups.push(current);
      continue;
    }
    // Step 2: a feature joins the current group (or an unnamed one at the top).
    const feature = parsePlanFeature(line, columnCount);
    if (feature === null) continue;
    if (current === null) {
      current = { name: '', features: [] };
      groups.push(current);
    }
    current.features.push(feature);
  }
  return groups.filter((group) => group.features.length > 0);
}

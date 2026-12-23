/**
 * howToDraft: a How-to chapter's fields as the editor holds them while the writer types (COOK-3a,
 * board K02), and the steps between that and the saved fields (src/schemas/layoutFields.ts).
 *
 * Same idea as recipeDraft.ts: the editor keeps every field as typed text, gives each row a key so
 * React keeps the right row when one moves, and tidies everything (numbers read, empty rows left
 * out) only when it saves.
 * Who calls it: useHowToFields (the editor's state) and its tests.
 * What it calls: the zod schema in src/schemas/layoutFields.ts, parseQuantity()
 * (src/lib/recipe-amounts.ts) and the shared row helpers in recipeDraft.ts.
 */
import { parseQuantity } from '@/lib/recipe-amounts';
import {
  howToFieldsSchema,
  missingLayoutFields,
  type DIFFICULTIES,
  type HowToFields,
  type LayoutPicture,
} from '@/schemas/layoutFields';

import { hasWordsOrPicture, newRowKey, parseMinutes, startFromParagraphs } from './recipeDraft';

/** Easy, Some practice or Hard (board K02); "" while the writer hasn't picked one. */
export type Difficulty = (typeof DIFFICULTIES)[number];

/** A material row as typed: an amount, a unit the writer types ("sheet", "m"), the item and a note. */
export interface MaterialDraft {
  key: string;
  quantity: string;
  unit: string;
  item: string;
  note: string;
}

/** A tool as typed ("try square"). */
export interface ToolDraft {
  key: string;
  text: string;
}

/** A step as typed, with its optional check line ("the seam should lie flat") and its picture. */
export interface HowToStepDraft {
  key: string;
  text: string;
  check: string;
  picture: LayoutPicture | null;
}

/** The whole guide as the editor holds it. */
export interface HowToDraft {
  /** The photo of the finished piece, or null (S1-E3-14). */
  picture: LayoutPicture | null;
  difficulty: Difficulty | '';
  /** The time split into hours and minutes for typing; saved as total_minutes. */
  hours: string;
  minutes: string;
  makes: string;
  /** Sharp or power tools, heat or chemicals: the safety notes become required (board K02). */
  riskyWork: boolean;
  /** Kept as saved: the editor has no field for it yet (drying or setting time). */
  waitingMinutes: number | undefined;
  materials: MaterialDraft[];
  tools: ToolDraft[];
  safetyNotes: string;
  steps: HowToStepDraft[];
  storyBehind: string;
}

/** What still keeps the guide from going live: required parts, and steps left empty. */
export interface HowToProblems {
  /** difficulty, time, materials, steps or safety_notes (layout_fields_missing()'s names). */
  missing: string[];
  /** The numbers (from 1) of the steps with no words. */
  emptySteps: number[];
}

/** The most minutes a guide takes (the schema's limit: a year, for drying or curing). */
const MAXIMUM_HOW_TO_MINUTES = 525600;

/** The most steps, materials and tools a guide holds (layout_steps() and the schema). */
export const MAXIMUM_HOW_TO_STEPS = 100;
export const MAXIMUM_MATERIALS = 100;
export const MAXIMUM_TOOLS = 40;

/** A number as text, or "" when there is none. */
function numberText(value: number | undefined): string {
  return value === undefined ? '' : String(value);
}

/** The text, trimmed, or undefined when nothing is left. */
function textOrNothing(typed: string): string | undefined {
  const text = typed.trim();
  return text === '' ? undefined : text;
}

/**
 * A total time split into the hours and minutes the editor shows.
 *
 * @param total - the stored total in minutes, or undefined
 * @returns the hours and minutes as typed text; an empty text for a part that is zero
 */
function hoursAndMinutesOf(total: number | undefined): Pick<HowToDraft, 'hours' | 'minutes'> {
  if (total === undefined) return { hours: '', minutes: '' };
  return {
    hours: total < 60 ? '' : String(Math.floor(total / 60)),
    minutes: total % 60 === 0 ? '' : String(total % 60),
  };
}

/**
 * The editor's guide from what the database holds.
 *
 * @param saved - chapters.draft_layout_fields, or null for a chapter that has none yet
 * @returns the guide as typed text; an empty guide when there is nothing readable
 */
export function howToDraftFrom(saved: unknown): HowToDraft {
  // Step 1: read what is stored through the schema; anything unreadable starts empty.
  const parsed = howToFieldsSchema.safeParse(saved ?? {});
  const fields = parsed.success ? parsed.data : howToFieldsSchema.parse({});
  // Step 2: the total time splits into hours and minutes ("2 h 30 min" is easier to type).
  return {
    picture: fields.picture ?? null,
    difficulty: fields.difficulty ?? '',
    ...hoursAndMinutesOf(fields.total_minutes),
    makes: fields.makes ?? '',
    riskyWork: fields.risky_work === true,
    waitingMinutes: fields.waiting_minutes,
    materials: fields.materials.map((row) => ({
      key: newRowKey(),
      quantity: numberText(row.quantity),
      unit: row.unit ?? '',
      item: row.item ?? '',
      note: row.note ?? '',
    })),
    tools: fields.tools.map((text) => ({ key: newRowKey(), text })),
    safetyNotes: fields.safety_notes ?? '',
    steps: fields.steps.map((step) => ({
      key: newRowKey(),
      text: step.text,
      check: step.check ?? '',
      picture: step.picture ?? null,
    })),
    storyBehind: fields.story_behind ?? '',
  };
}

/**
 * The total time in minutes from the hours and minutes typed.
 *
 * @param draft - the guide as the editor holds it
 * @returns the minutes (at most a year), or undefined when neither field holds a whole number
 *   above zero
 */
export function totalMinutesOf(draft: Pick<HowToDraft, 'hours' | 'minutes'>): number | undefined {
  const hours = parseMinutes(draft.hours);
  const minutes = parseMinutes(draft.minutes);
  if (hours === undefined && minutes === undefined) return undefined;
  const total = (hours ?? 0) * 60 + (minutes ?? 0);
  if (total === 0) return undefined;
  // A typo such as 99999 hours stays within the schema's year, so the save is never refused.
  return Math.min(total, MAXIMUM_HOW_TO_MINUTES);
}

/** The saved material rows, with rows the writer left empty dropped. */
function savedMaterials(rows: MaterialDraft[]): HowToFields['materials'] {
  return rows
    .map((row) => ({
      quantity: parseQuantity(row.quantity),
      unit: textOrNothing(row.unit),
      item: textOrNothing(row.item),
      note: textOrNothing(row.note),
    }))
    .filter((row) => Object.values(row).some((value) => value !== undefined));
}

/**
 * The fields to save: numbers read, text trimmed, empty rows, tools and steps left out.
 *
 * @param draft - the guide as the editor holds it
 * @returns the fields, valid for howToFieldsSchema
 */
export function howToFieldsFrom(draft: HowToDraft): HowToFields {
  return {
    picture: draft.picture ?? undefined,
    difficulty: draft.difficulty === '' ? undefined : draft.difficulty,
    total_minutes: totalMinutesOf(draft),
    makes: textOrNothing(draft.makes),
    risky_work: draft.riskyWork ? true : undefined,
    waiting_minutes: draft.waitingMinutes,
    materials: savedMaterials(draft.materials),
    tools: draft.tools.map((tool) => tool.text.trim()).filter((tool) => tool !== ''),
    safety_notes: textOrNothing(draft.safetyNotes),
    steps: draft.steps.filter(hasWordsOrPicture).map((step) => ({
      text: step.text.trim(),
      check: textOrNothing(step.check),
      picture: step.picture ?? undefined,
    })),
    story_behind: textOrNothing(draft.storyBehind),
  };
}

/**
 * What still keeps the guide from going live (board K02; the required parts match
 * layout_fields_missing(): difficulty, time, materials, steps, and safety notes for risky work).
 *
 * @param draft - the guide as the editor holds it
 * @returns the missing parts and the empty steps' numbers
 */
export function howToProblems(draft: HowToDraft): HowToProblems {
  const emptySteps = draft.steps.flatMap((step, index) =>
    step.text.trim() === '' ? [index + 1] : [],
  );
  return { missing: missingLayoutFields('how_to', howToFieldsFrom(draft)), emptySteps };
}

/**
 * True when nothing in the guide is filled in yet (the risky-work tick alone doesn't count).
 *
 * @param draft - the guide as the editor holds it
 * @returns true for an empty guide
 */
export function isHowToEmpty(draft: HowToDraft): boolean {
  const fields = howToFieldsFrom(draft);
  return (
    fields.picture === undefined &&
    fields.difficulty === undefined &&
    fields.total_minutes === undefined &&
    fields.makes === undefined &&
    fields.materials.length === 0 &&
    fields.tools.length === 0 &&
    fields.safety_notes === undefined &&
    fields.steps.length === 0 &&
    fields.story_behind === undefined
  );
}

/**
 * Steps from text a chapter already had, one step a paragraph, when a writer switches a chapter
 * to How-to, so every word and picture stays (the same rule as a recipe, recipeDraft's
 * startFromParagraphs()).
 *
 * @param text - the chapter's text, paragraphs separated by blank lines
 * @returns the photo at the top, if any, and the steps, at most 100, with no check lines
 */
export function howToStartFromText(text: string): Pick<HowToDraft, 'picture' | 'steps'> {
  const { picture, steps } = startFromParagraphs(text);
  return {
    picture,
    steps: steps.map((step) => ({
      key: step.key,
      text: step.text,
      check: '',
      picture: step.picture,
    })),
  };
}

/**
 * planSample: reads the lines of the Story Atlas page's own blocks (S1-E11-97), so a public page
 * can show the planner's parts with a sample story from the CMS.
 *   cast_lines     Name | who they are                    (the first one's page is the open one)
 *   sheet_lines    part | words                           (part: one of planSheetParts)
 *   world_names    Name                                   (the first one is the open one)
 *   world_rules    one rule a line
 *   act_chapters   Act | number | title | who tells it | words | published or draft
 *   idea_lines     kind | what it is about | words        ("| done" at the end once it is ticked)
 *   shared_cast    Name | who they are | chapter          (the chapter a reader sees them from)
 * landing_tool_problems() checks the same formats before publishing.
 * Who calls it: the parts in components/tools/plan/, PlanShareBlock and server/landing-words.ts.
 * What it calls: planLines() and partsOf().
 */
import { partsOf } from './atlasSample';
import { planLines } from './planBlocks';

/** The parts of a character's page a line may name: some of Story Atlas's own (sheetGroups). */
export const planSheetParts = [
  'appearance',
  'voice',
  'personality',
  'wants',
  'needs',
  'fear_or_wound',
  'secrets',
  'backstory',
] as const;
export type PlanSheetPart = (typeof planSheetParts)[number];

/** The kinds of note a line may name, the same as ideaKinds in Story Atlas. */
const ideaKinds = ['question', 'idea', 'todo', 'decision'] as const;

/** One character of a list. */
export interface PlanPerson {
  name: string;
  words: string;
}

/** One filled part of the open character's page. */
export interface PlanSheetLine {
  part: PlanSheetPart;
  words: string;
}

/** One chapter on the board. */
export interface PlanChapter {
  number: number;
  title: string;
  teller: string;
  wordCount: number;
  isPublished: boolean;
}

/** One act with its chapters. */
export interface PlanAct {
  name: string;
  chapters: PlanChapter[];
}

/** One note. */
export interface PlanIdea {
  kind: (typeof ideaKinds)[number];
  about: string;
  words: string;
  isDone: boolean;
}

/** One shared character and the chapter a reader sees them from (1 is the start). */
export interface SharedPerson extends PlanPerson {
  chapter: number;
}

/**
 * Reads a list of characters. A line without a name is left out.
 *
 * @param words - the field's words
 * @returns the characters in order
 */
export function parsePlanPeople(words: string): PlanPerson[] {
  return planLines(words)
    .map((line) => {
      const [name = '', about = ''] = partsOf(line);
      return { name, words: about };
    })
    .filter((person) => person.name !== '');
}

/**
 * Reads the open character's page. A line that names no known part is left out.
 *
 * @param words - the field's words
 * @returns the filled parts in order
 */
export function parsePlanSheet(words: string): PlanSheetLine[] {
  return planLines(words).flatMap((line) => {
    const [partName = '', about = ''] = partsOf(line);
    const part = planSheetParts.find((known) => known === partName);
    return part === undefined ? [] : [{ part, words: about }];
  });
}

/**
 * One chapter from the parts after its act.
 *
 * @param parts - number, title, who tells it, words, published or draft
 * @returns the chapter; words that are no number count as 0, so the preview never breaks
 */
function chapterOf(parts: readonly string[]): PlanChapter {
  const [number = '', title = '', teller = '', count = '', state = ''] = parts;
  return {
    number: Number.parseInt(number, 10) || 0,
    title,
    teller,
    wordCount: Number.parseInt(count, 10) || 0,
    isPublished: state === 'published',
  };
}

/**
 * Reads the chapters and puts them under their acts.
 *
 * @param words - the field's words
 * @returns the acts in the order they first appear, each with its chapters
 */
export function parsePlanActs(words: string): PlanAct[] {
  const acts: PlanAct[] = [];
  for (const line of planLines(words)) {
    const [name = '', ...chapterParts] = partsOf(line);
    // Step 1: the act, made the first time a line names it.
    let act = acts.find((known) => known.name === name);
    if (act === undefined) {
      act = { name, chapters: [] };
      acts.push(act);
    }
    // Step 2: the chapter.
    act.chapters.push(chapterOf(chapterParts));
  }
  return acts;
}

/**
 * Reads the notes. A line with an unknown kind is left out.
 *
 * @param words - the field's words
 * @returns the notes in order
 */
export function parsePlanIdeas(words: string): PlanIdea[] {
  return planLines(words).flatMap((line) => {
    const [kindName = '', about = '', note = '', mark = ''] = partsOf(line);
    const kind = ideaKinds.find((known) => known === kindName);
    return kind === undefined ? [] : [{ kind, about, words: note, isDone: mark === 'done' }];
  });
}

/**
 * Reads the shared characters. A line without a chapter shows from the start.
 *
 * @param words - the field's words
 * @returns the characters in order
 */
export function parseSharedPeople(words: string): SharedPerson[] {
  return planLines(words)
    .map((line) => {
      const [name = '', about = '', chapter = ''] = partsOf(line);
      return { name, words: about, chapter: Number.parseInt(chapter, 10) || 1 };
    })
    .filter((person) => person.name !== '');
}

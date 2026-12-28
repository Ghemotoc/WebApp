/**
 * What goes into the Atlas PDF (story PREMIUM-3; Robert, 30 Nov 2026; board E43 "Download the
 * Atlas").
 *
 * The rules:
 * - the writer ticks the parts: Cast (characters and their relationships, which hold the family
 *   tree), Story world, Ideas, Storyline, Chapter plans and the Marketing page. The cover (the
 *   title, the byline and At a glance) is always there, so "only Cast" gives the cover and the cast;
 * - Private notes off leaves out every item the writer keeps to themselves ("Only me"): a private
 *   character, relationship, world section with its entries, world entry or storyline event;
 * - "Whole series" puts every book in the series' order in one file, each part headed with its
 *   book's title; a series item (a character, relationship, world entry or idea the books share,
 *   PREMIUM-2b) shows once, in the first book that has it. Later books still name a series
 *   character in their own relationships and chapter plans;
 * - the user ID is left out: the file may go to an editor (CLAUDE.md rule 15).
 * Who calls it: makeAtlasPdf.ts. What it calls: the plan builder's parts from
 * src/features/data-export/lib/planForWord.ts, so the PDF reads like Download my data's plan.
 * It is pure, so it is tested alone (atlasPdfPlan.test.ts).
 */
import {
  planPartKeys,
  planPartsOf,
  storyRowsFrom,
  type PlanPartKey,
  type PlanTables,
  type PlanWords,
  type StoryRows,
} from '@/features/data-export/lib/planForWord';
import { startOfFileName } from '@/lib/startOfFileName';
import type { WordPlan, WordPlanPart } from '@/lib/word/wordTypes';

/** The parts the writer can tick, as the dialog names them (board E43). */
export const atlasPdfParts = [
  'cast',
  'world',
  'ideas',
  'storyline',
  'chapterPlans',
  'marketing',
] as const;

/** One part the writer can tick. */
export type AtlasPdfPart = (typeof atlasPdfParts)[number];

/** What the writer picked in the dialog. */
export interface AtlasPdfChoice {
  parts: AtlasPdfPart[];
  /** Draw the pictures that passed the picture check (initials otherwise). */
  withPictures: boolean;
  /** Keep the items marked "Only me". */
  withPrivate: boolean;
}

/** One book of the download, as atlas_download() hands it over. */
export interface AtlasPdfBook {
  id: string;
  slug: string;
  title: string;
  languageCode: string;
  tables: PlanTables;
}

/** The words the file needs besides the plan builder's own. */
export interface AtlasPdfNames {
  /** The file's title: the series' name or the book's title. */
  title: string;
  writerName: string;
  /** The line printed when nothing is planned yet. */
  emptyNote: string;
}

/** The plan builder's parts behind each part the writer ticks; the cover is always there. */
const planPartsOfChoice: Record<AtlasPdfPart, PlanPartKey[]> = {
  cast: ['characters', 'connections'],
  world: ['bible'],
  ideas: ['ideas'],
  storyline: ['storyline'],
  chapterPlans: ['chapterPlans'],
  marketing: ['marketing'],
};

/** The plan builder's parts for the writer's choice, At a glance first, in Story Atlas's order. */
function chosenPlanParts(choice: AtlasPdfChoice): PlanPartKey[] {
  const keys = new Set<PlanPartKey>(['glance']);
  for (const part of choice.parts) for (const key of planPartsOfChoice[part]) keys.add(key);
  return planPartKeys.filter((key) => keys.has(key));
}

/** The items already printed for an earlier book of the series, by ID (PREMIUM-2b). */
export interface PrintedItems {
  characters: Set<string>;
  connections: Set<string>;
  entries: Set<string>;
  ideas: Set<string>;
}

/** An empty record, for the first book. */
export function noPrintedItems(): PrintedItems {
  return { characters: new Set(), connections: new Set(), entries: new Set(), ideas: new Set() };
}

/** Keeps the rows whose ID isn't printed yet, and marks them printed. */
function keepNew<Row extends { id: string }>(rows: Row[], printed: Set<string>): Row[] {
  const fresh = rows.filter((row) => !printed.has(row.id));
  for (const row of fresh) printed.add(row.id);
  return fresh;
}

/**
 * The rows each part lists, with the series items an earlier book printed left out. Only the
 * list a part prints shrinks: the relationships and chapter plans still find a series
 * character's name in the book's full cast.
 *
 * @param rows - one book's rows
 * @param printed - the items earlier books printed; this book's are added
 * @returns the rows for each part
 */
export function rowsByPart(rows: StoryRows, printed: PrintedItems): Record<PlanPartKey, StoryRows> {
  const characters = keepNew(rows.characters, printed.characters);
  const connections = keepNew(rows.connections, printed.connections);
  const entries = keepNew(rows.entries, printed.entries);
  const ideas = keepNew(rows.ideas, printed.ideas);
  return {
    glance: rows,
    characters: { ...rows, characters },
    connections: { ...rows, connections },
    bible: { ...rows, entries },
    storyline: rows,
    chapterPlans: rows,
    ideas: { ...rows, ideas },
    marketing: rows,
  };
}

/**
 * One story's rows without the items marked "Only me" (Private notes off, board E43).
 *
 * @param rows - the story's rows
 * @returns the same rows, the private items and what hangs off them left out
 */
export function withoutPrivateItems(rows: StoryRows): StoryRows {
  // Step 1: the private items themselves; a private section takes its entries with it.
  const characters = rows.characters.filter((character) => !character.is_private);
  const sections = rows.sections.filter((section) => !section.is_private);
  const sectionIds = new Set(sections.map((section) => section.id));
  // Step 2: a relationship or a chapter's people list never names a character that is left out.
  const characterIds = new Set(characters.map((character) => character.id));
  return {
    ...rows,
    characters,
    connections: rows.connections.filter(
      (connection) =>
        !connection.is_private &&
        characterIds.has(connection.from_character_id) &&
        characterIds.has(connection.to_character_id),
    ),
    sections,
    entries: rows.entries.filter((entry) => !entry.is_private && sectionIds.has(entry.section_id)),
    events: rows.events.filter((event) => !event.is_private),
    present: rows.present.filter((person) => characterIds.has(person.character_id)),
  };
}

/** One book's parts; with more than one book, each heading says whose part it is. */
function bookParts(
  book: AtlasPdfBook,
  words: PlanWords,
  choice: AtlasPdfChoice,
  series: { printed: PrintedItems; isOneOfMany: boolean },
): WordPlanPart[] {
  // Step 1: the book's rows, without "Only me" items when Private notes is off.
  const allRows = storyRowsFrom(book.tables, book.id);
  const rows = choice.withPrivate ? allRows : withoutPrivateItems(allRows);
  // Step 2: each chosen part from its rows, series items printed once (PREMIUM-2b).
  const partRows = rowsByPart(rows, series.printed);
  const parts = chosenPlanParts(choice).flatMap((key) => planPartsOf(partRows[key], words, [key]));
  // Step 3: with more than one book, each heading names its book.
  if (!series.isOneOfMany) return parts;
  return parts.map((part) => ({ ...part, heading: `${book.title}: ${part.heading}` }));
}

/**
 * The Atlas PDF's plan: the cover, then the chosen parts of each book in order.
 *
 * @param books - one book, or every book of the series in the writer's order
 * @param words - the translated words (the same as Download my data's plan)
 * @param choice - what the writer ticked
 * @param names - the file's title, the writer's name and the empty line
 * @returns the plan, ready for planToPdf()
 */
export function atlasPdfPlan(
  books: AtlasPdfBook[],
  words: PlanWords,
  choice: AtlasPdfChoice,
  names: AtlasPdfNames,
): WordPlan {
  const isOneOfMany = books.length > 1;
  // One record for the whole file, so a series item prints in the first book that has it.
  const printed = noPrintedItems();
  return {
    title: names.title,
    writerName: names.writerName,
    // Empty: planToPdf() then leaves the user ID line out.
    userId: '',
    languageCode: books[0]?.languageCode ?? 'ro',
    parts: books.flatMap((book) => bookParts(book, words, choice, { printed, isOneOfMany })),
    emptyNote: names.emptyNote,
  };
}

/**
 * The file's name: "<title> Atlas <date>.pdf", as the dialog promises (board E43), with the
 * characters a file name can't hold taken out. A very long title is cut, so that the file can be saved
 * (S1-E17-37); "Atlas" and the date always stay.
 *
 * @param title - the series' name or the book's title
 * @param atlasWord - "Atlas", translated
 * @param date - today, already written out ("30 Nov 2026")
 * @returns the file name
 */
export function atlasPdfFileName(title: string, atlasWord: string, date: string): string {
  const safeTitle = title
    .replace(/[\\/:*?"<>|]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
  const wordsAfterTitle = ` ${atlasWord} ${date}`;
  return `${startOfFileName(safeTitle, wordsAfterTitle)}${wordsAfterTitle}.pdf`;
}

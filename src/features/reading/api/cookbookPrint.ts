/**
 * Reads everything the "Print the book" button prints (COOK-4d, board K07b): the cookbook's title,
 * the writer's @username and every published recipe and how-to the reader may read, in book order.
 *
 * Who calls it: recipe/PrintBookButton.tsx, when the reader presses Print the book.
 * What it calls next: cookbook_print(story_slug)
 * (supabase/migrations/20270205101260_cook4d_cookbook_print.sql), which answers null for a visitor
 * or a reader who may not read the whole text, and leaves drafts and prose out. Each chapter's
 * fields are read through the same zod schemas as the reader (readRecipeFields, readHowToFields),
 * so a chapter whose fields don't read is left out rather than printed half empty.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import type { HowToFields, RecipeFields } from '@/schemas/layoutFields';

import { readHowToFields } from '../recipe/howToReading';
import { readRecipeFields } from '../recipe/recipeReading';

/** One printed chapter: a recipe or a how-to with its fields. */
export type CookbookPrintChapter =
  | { layout: 'recipe'; code: string; number: number; title: string; fields: RecipeFields }
  | { layout: 'how_to'; code: string; number: number; title: string; fields: HowToFields };

/** The whole book as it prints. */
export interface CookbookPrint {
  title: string;
  /** The writer's @username, without the @. */
  writerHandle: string;
  chapters: CookbookPrintChapter[];
}

/** One chapter as cookbook_print() sends it. */
interface CookbookPrintRow {
  code: string;
  number: number;
  title: string;
  layout: string;
  fields: unknown;
}

/** The whole answer as cookbook_print() sends it. */
interface CookbookPrintAnswer {
  title: string;
  writer_handle: string;
  chapters: CookbookPrintRow[];
}

/**
 * Turns one row into a printed chapter, through the reader's own field schemas.
 *
 * @param row - the chapter as the database sent it
 * @returns the chapter, or null when its layout or fields don't read
 */
export function printChapterFrom(row: CookbookPrintRow): CookbookPrintChapter | null {
  const place = { code: row.code, number: row.number, title: row.title };
  if (row.layout === 'recipe') {
    const fields = readRecipeFields(row.fields);
    return fields === null ? null : { ...place, layout: 'recipe', fields };
  }
  if (row.layout === 'how_to') {
    const fields = readHowToFields(row.fields);
    return fields === null ? null : { ...place, layout: 'how_to', fields };
  }
  return null;
}

/**
 * Reads the book for printing.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @returns the book, or null when the reader may not print it
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchCookbookPrint(
  client: AppSupabaseClient,
  slug: string,
): Promise<CookbookPrint | null> {
  const { data, error } = await client.rpc('cookbook_print', { story_slug: slug });
  if (error !== null) throw new Error(`Could not read the book: ${error.message}`);
  if (data === null) return null;
  const answer = data as unknown as CookbookPrintAnswer;
  // Keep only the chapters whose fields read, in the order the database sent them (book order).
  const chapters = answer.chapters
    .map(printChapterFrom)
    .filter((chapter): chapter is CookbookPrintChapter => chapter !== null);
  return { title: answer.title, writerHandle: answer.writer_handle, chapters };
}

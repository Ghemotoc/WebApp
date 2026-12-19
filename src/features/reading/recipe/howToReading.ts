/**
 * howToReading: what the how-to reader works out from a How-to chapter's fields (COOK-3b, board
 * K02): reading the stored fields and writing a material's amount.
 *
 * Who calls it: HowToChapter and its parts.
 * What it calls: howToFieldsSchema (src/schemas/layoutFields.ts) and formatQuantity()
 * (src/lib/recipe-amounts.ts).
 */
import { formatQuantity } from '@/lib/recipe-amounts';
import { howToFieldsSchema, type HowToFields } from '@/schemas/layoutFields';

/** One material row, as stored. */
export type MaterialRow = HowToFields['materials'][number];

/**
 * The guide's fields from what get_chapter() answered.
 *
 * @param stored - get_chapter()'s layout_fields (any shape)
 * @returns the fields, or null when they can't be read or hold neither materials nor steps (the
 *   reader then shows the chapter's Markdown text instead)
 */
export function readHowToFields(stored: unknown): HowToFields | null {
  // Step 1: anything the schema refuses is treated as no fields at all.
  const parsed = howToFieldsSchema.safeParse(stored ?? null);
  if (!parsed.success) return null;
  // Step 2: a guide with nothing to make from reads better as its text.
  const fields = parsed.data;
  if (fields.materials.length === 0 && fields.steps.length === 0) return null;
  return fields;
}

/**
 * A material's amount column: the number in the reader's language and the unit as the writer
 * typed it ("2", "1 sheet", "0,5 m"). Guides never scale (board K02 has no scaler).
 *
 * @param row - the material
 * @param locale - the reader's interface language
 * @returns the amount, or "" when the writer gave none
 */
export function materialAmountText(row: MaterialRow, locale: string): string {
  const number = row.quantity === undefined ? '' : formatQuantity(row.quantity, locale);
  return [number, row.unit ?? ''].filter((part) => part !== '').join(' ');
}

/**
 * The words a material reads as: the item and the writer's note.
 *
 * @param row - the material
 * @returns "pine battens, 45 × 45 mm"
 */
export function materialName(row: MaterialRow): string {
  return [row.item, row.note].filter(Boolean).join(', ');
}

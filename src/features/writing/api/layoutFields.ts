/**
 * layoutFields: saves a Recipe or How-to chapter's fields (COOK-2; the contract is COOK-1's
 * save_chapter_layout_fields()).
 *
 * The fields share the chapter's draft version with its text: the autosave saves the text first
 * (save_chapter_draft() answers the new version), then the fields with that version, so a copy
 * open on another device is still spotted as a conflict.
 * Who calls it: useAutosave (sendOnce), after a text save went through.
 * What it calls: the database function save_chapter_layout_fields(), which tidies the fields with
 * clean_layout_fields() and answers the missing parts.
 */
import type { AppSupabaseClient } from '@/lib/supabase';
import type { Json } from '@/lib/database.types';

/** What save_chapter_layout_fields() answers. */
export type SaveLayoutFieldsResult =
  | { status: 'saved'; version: number; missing: string[] }
  | { status: 'conflict'; version: number }
  | { status: 'not_active' }
  | { status: 'not_found' }
  | { status: 'wrong_layout' };

/** The JSON shape the function answers. */
interface SaveLayoutFieldsAnswer {
  status?: string;
  version?: number;
  missing?: unknown;
}

/** The error for an answer the editor doesn't know. */
function unexpectedAnswer(answer: unknown): Error {
  return new Error(`Unexpected answer from save_chapter_layout_fields: ${JSON.stringify(answer)}`);
}

/** The missing parts as a list of names, whatever the database sent. */
function missingNames(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  return value.filter((name): name is string => typeof name === 'string');
}

/**
 * Reads the function's answer.
 *
 * @param data - the JSON answer
 * @returns the result
 * Errors: throws on an answer the editor doesn't know.
 */
export function toSaveLayoutFieldsResult(data: unknown): SaveLayoutFieldsResult {
  const answer = (data ?? {}) as SaveLayoutFieldsAnswer;
  switch (answer.status) {
    case 'saved':
    case 'conflict':
      if (typeof answer.version !== 'number') throw unexpectedAnswer(answer);
      if (answer.status === 'conflict') return { status: 'conflict', version: answer.version };
      return { status: 'saved', version: answer.version, missing: missingNames(answer.missing) };
    case 'not_active':
    case 'not_found':
    case 'wrong_layout':
      return { status: answer.status };
    default:
      throw unexpectedAnswer(answer);
  }
}

/**
 * Saves the fields of the writer's own Recipe or How-to chapter.
 *
 * @param client - the shared Supabase client
 * @param code - the chapter's code
 * @param fields - the tidied fields (recipeFieldsFrom())
 * @param expectedVersion - the draft version the fields are based on (the text save's answer)
 * @returns the result: saved (with the new version and the missing parts), conflict or a refusal
 * Errors: throws when the database can't be reached or refuses the fields (a value too long).
 */
export async function saveChapterLayoutFields(
  client: AppSupabaseClient,
  code: string,
  fields: Json,
  expectedVersion: number,
): Promise<SaveLayoutFieldsResult> {
  const { data, error } = await client.rpc('save_chapter_layout_fields', {
    chapter_code: code,
    fields,
    expected_version: expectedVersion,
  });
  if (error !== null) throw new Error(`Could not save the recipe: ${error.message}`);
  return toSaveLayoutFieldsResult(data);
}

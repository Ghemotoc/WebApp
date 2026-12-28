/**
 * The text of a case as it was when somebody reported it, beside the text of now (story S1-E10-40).
 *
 * Who calls it: hooks/useCaseKeptText.ts (CaseKeptTextPanel and KeptTextQuoteField).
 * What it calls next: admin_case_kept_text() (…_s1_e10_40_report_keeps_the_text.sql), which checks
 * at that moment that the caller may see the case and logs the read of a private message as a
 * sensitive read (architecture 1.8.3).
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { failureFromCode, ModerationError } from './moderationQueue';

/** The names a text of an item can have, as case_item_words() gives them. */
export const keptFields = [
  'author_name',
  'bio',
  'blurb',
  'content_note',
  'criteria',
  'description',
  'event_date',
  'file_address',
  'handle',
  'headline',
  'link',
  'message',
  'name',
  'other_answers',
  'pen_name',
  'picture_description',
  'play_cast',
  'questions',
  'rating',
  'relationship',
  'rules',
  'signature',
  'stories',
  'text',
  'title',
  'website_url',
  'welcome_note',
] as const;
export type KeptField = (typeof keptFields)[number];

/** One named text of an item: its blurb, its title, or one message of a private chat. */
export interface KeptLine {
  field: KeptField;
  words: string;
  /** Only for a private message: who wrote it, when, and whether it is the reported one. */
  message: { fromHandle: string; sentAt: string; isReported: boolean } | null;
}

/** The text as a case kept it at one moment. */
export interface KeptVersion {
  id: string;
  keptAt: string;
  /** The report, notice or case that brought it, for example "R-000123". */
  reference: string;
  lines: KeptLine[];
}

/** What a case knows about its text. */
export interface CaseKeptText {
  /** Oldest first; empty for an older case, or when the copy failed. */
  versions: KeptVersion[];
  /** The text as it is now; empty when it is deleted. */
  now: KeptLine[];
  hasChanged: boolean;
  isDeleted: boolean;
}

/** A JSON object's fields. */
type JsonRecord = Record<string, Json | undefined>;

/**
 * The objects in a JSON list.
 *
 * @param value - a part of the answer
 * @returns its objects; nothing for anything else
 */
function recordsOf(value: Json | undefined): JsonRecord[] {
  if (!Array.isArray(value)) return [];
  return value.filter(
    (entry): entry is JsonRecord =>
      entry !== null && typeof entry === 'object' && !Array.isArray(entry),
  );
}

/** A text field, or an empty text. */
function textOf(record: JsonRecord, key: string): string {
  const value = record[key];
  return typeof value === 'string' ? value : '';
}

/**
 * One line of the words. A name this page doesn't know yet reads as "Text", so no words are lost.
 *
 * @param record - {field, words}, and for a private message its writer and time
 * @returns the line
 */
function lineFrom(record: JsonRecord): KeptLine {
  const field = keptFields.find((known) => known === record.field) ?? 'text';
  const message = {
    fromHandle: textOf(record, 'from_handle'),
    sentAt: textOf(record, 'sent_at'),
    isReported: record.is_reported === true,
  };
  return {
    field,
    words: textOf(record, 'words'),
    message: field === 'message' ? message : null,
  };
}

/**
 * Reads admin_case_kept_text()'s JSON.
 *
 * @param data - as the database returns it
 * @returns the texts, or null while the switch is off and nothing was kept
 */
export function caseKeptTextFrom(data: Json): CaseKeptText | null {
  if (data === null || typeof data !== 'object' || Array.isArray(data)) return null;
  return {
    versions: recordsOf(data.kept).map((version) => ({
      id: textOf(version, 'id'),
      keptAt: textOf(version, 'kept_at'),
      reference: textOf(version, 'reference'),
      lines: recordsOf(version.words).map(lineFrom),
    })),
    now: recordsOf(data.now).map(lineFrom),
    hasChanged: data.has_changed === true,
    isDeleted: data.is_deleted === true,
  };
}

/**
 * Reads the kept text of a case and its text of now.
 *
 * @param client - the shared Supabase client
 * @param caseId - the case's ID
 * @returns the texts, or null while the switch keep_reported_text is off and nothing was kept
 * @throws ModerationError when the caller may not see the case or the database can't be reached
 */
export async function fetchCaseKeptText(
  client: AppSupabaseClient,
  caseId: string,
): Promise<CaseKeptText | null> {
  const { data, error } = await client.rpc('admin_case_kept_text', { target_case_id: caseId });
  if (error !== null) throw new ModerationError(failureFromCode(error.code));
  return caseKeptTextFrom(data);
}

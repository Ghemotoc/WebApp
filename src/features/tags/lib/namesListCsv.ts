/**
 * The list of names as a CSV file: staff download what a language lacks, a translator fills in the
 * last column, and staff load the file again (story S1-E18-16).
 *
 * Who calls it: components/staff/NamesListFiles.tsx. What it calls: splitCsv() and the browser's
 * names of languages. The columns are kind, key, English, Romanian and the language's English name,
 * the same as the lists the languages team prepares.
 */
import { splitCsv } from '@/features/staff/lib/parseClassicsCsv';
import { languageNameIn } from '@/lib/language-names';

import type { NameToWrite, WrittenName } from '../api/namesToWrite';

/** What reading a file gave: its names, or why it can't be used. */
export type ParsedNamesList =
  | { isValid: true; names: WrittenName[] }
  | { isValid: false; problem: 'columns' | 'other_language' | 'no_names' };

/** Quotes a cell when it holds a comma, a quote or a line break (RFC 4180). */
function csvCell(cell: string): string {
  return /[",\r\n]/.test(cell) ? `"${cell.replaceAll('"', '""')}"` : cell;
}

/**
 * The file's text, with the last column empty.
 *
 * @param names - what the language lacks
 * @param languageCode - the language, such as "sv"
 * @returns the CSV text; it starts with a byte-order mark, so spreadsheets read ș and ä correctly
 */
export function namesListText(names: NameToWrite[], languageCode: string): string {
  const header = ['kind', 'key', 'English', 'Romanian', languageNameIn(languageCode, 'en')];
  const rows = names.map((name) => [name.kind, name.key, name.english, name.romanian, '']);
  return `\uFEFF${[header, ...rows].map((row) => row.map(csvCell).join(',')).join('\r\n')}\r\n`;
}

/** The first word of a language's name: "Norwegian (Bokmål)" and "Norwegian Bokmål" are one. */
function firstWordOf(languageName: string): string {
  return languageName.trim().split(/[\s(]/)[0]?.toLowerCase() ?? '';
}

/**
 * Reads a filled-in list.
 *
 * @param text - the file's text
 * @param languageCode - the language staff picked; a list of another language is refused, so
 *   Danish names never land in Swedish
 * @returns the names that are filled in, or why the file can't be used
 */
export function parseNamesList(text: string, languageCode: string): ParsedNamesList {
  // Step 1: the header, without a spreadsheet's byte-order mark.
  const [header = [], ...lines] = splitCsv(text.replace(/^\uFEFF/, ''));
  if (header.length !== 5 || header[0]?.trim() !== 'kind' || header[1]?.trim() !== 'key') {
    return { isValid: false, problem: 'columns' };
  }
  if (firstWordOf(header[4] ?? '') !== firstWordOf(languageNameIn(languageCode, 'en'))) {
    return { isValid: false, problem: 'other_language' };
  }
  // Step 2: the rows somebody filled in; an empty last column is a name still to write.
  const names = lines
    .map((line) => ({
      kind: (line[0] ?? '').trim(),
      key: (line[1] ?? '').trim(),
      name: (line[4] ?? '').trim(),
    }))
    .filter((row) => row.name !== '');
  return names.length === 0 ? { isValid: false, problem: 'no_names' } : { isValid: true, names };
}

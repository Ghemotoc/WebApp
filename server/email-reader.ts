/**
 * Reads one email's words in a person's language: the file text (server/email-texts.ts) with the staff's
 * own wording laid over it ("email:" and "statements:" overrides, S1-E11-19) and the placeholders filled.
 *
 * Why it is one place: every email builder did these steps for itself, each with its own pair of
 * Romanian and English texts, so a third language could never be added (S1-E18-03).
 * Who calls it: the email builders in server/. What it calls: textOf() and statementTextOf() in
 * server/send-email.ts, and the overrides reader it is given.
 */
import type { InterfaceLanguage } from '../src/schemas/interfaceLanguages';

import { emailLanguageFor, emailTextsIn, statementTextsIn } from './email-texts';
import { statementTextOf, textOf, type EmailNames } from './send-email';

/** Reads one text by its path ("signOff", "ageProof.guardianBody") and fills its placeholders. */
export type ReadEmailText = (path: string, values?: Record<string, string | number>) => string;

/** What a reader needs: the names, and where the staff's wording comes from. */
export interface EmailReaderOptions extends Omit<EmailNames, 'companyName'> {
  companyName?: string;
  /** The live overrides of a language; left out, or on a failure, the file text is used. */
  readOverrides?: (locale: string) => Promise<Map<string, string>>;
}

/** One language's words, ready to read. */
export interface EmailWords {
  /** The language the words are in, for the dates and the email's lang attribute. */
  language: InterfaceLanguage;
  read: ReadEmailText;
}

/**
 * Fills {{name}} placeholders with values; product and company names are filled by textOf().
 *
 * @param text - the text with placeholders
 * @param values - the values by name
 * @returns the filled text
 */
export function fillPlaceholders(text: string, values: Record<string, string | number>): string {
  let filled = text;
  for (const [name, value] of Object.entries(values)) {
    filled = filled.split(`{{${name}}}`).join(String(value));
  }
  return filled;
}

/**
 * The words in a language, with overrides that were already read.
 *
 * @param language - the person's language
 * @param overrides - the staff's wording for it
 * @param names - the product and company names
 * @returns the language used and its reader
 */
export function emailWordsWith(
  language: string | null | undefined,
  overrides: Map<string, string>,
  names: EmailNames,
): EmailWords {
  const texts = emailTextsIn(language);
  const statements = statementTextsIn(language);
  return {
    language: emailLanguageFor(language),
    read: (path, values = {}) =>
      fillPlaceholders(
        path.startsWith('statements:')
          ? statementTextOf(statements, overrides, path)
          : textOf(texts, overrides, path, names),
        values,
      ),
  };
}

/**
 * The words in a person's language, with the staff's wording.
 *
 * @param language - the person's language, or nothing when it isn't known (then English)
 * @param options - the names and where overrides come from
 * @returns the language used and its reader. Errors: none; without the overrides the file text is used
 */
export async function emailWordsFor(
  language: string | null | undefined,
  options: EmailReaderOptions,
): Promise<EmailWords> {
  const readOverrides = options.readOverrides ?? (() => Promise.resolve(new Map<string, string>()));
  const overrides = await readOverrides(emailLanguageFor(language)).catch(
    () => new Map<string, string>(),
  );
  const { productName, companyName = '', supportEmail } = options;
  return emailWordsWith(language, overrides, { productName, companyName, supportEmail });
}

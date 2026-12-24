/**
 * The words of every email the site sends, per language, and which language a person gets (S1-E18-03;
 * Laura, LEGAL, 23 Dec 2026: decisions, a parent's or guardian's consent, the age check, data requests
 * and account deletion in the member's language).
 *
 * How a new language gets its emails: import its email.json and statements.json below and add one line
 * to emailTextsByLanguage. Nothing else changes. email-texts.test.ts fails when a language has the files
 * and no line here, so a finished translation can't be left out.
 * What a person gets: their own language when it has a line here, else English, never Romanian (LANG-1:
 * English is the site's default). A text the translation doesn't have yet is in English too, so no
 * email ever has an empty line.
 * Who calls it: every email builder in server/, most of them through server/email-reader.ts.
 * What it calls: nothing outside the locale files.
 */
import { dateLocaleFor } from '../src/lib/romania-time';
import englishEmail from '../src/locales/en/email.json';
import englishStatements from '../src/locales/en/statements.json';
import romanianEmail from '../src/locales/ro/email.json';
import romanianStatements from '../src/locales/ro/statements.json';
import { isInterfaceLanguage, type InterfaceLanguage } from '../src/schemas/interfaceLanguages';

/** The texts of one language, as in email.json. */
export type EmailTexts = Record<string, string | Record<string, string>>;

/** The two text files the emails read in one language. */
export interface LanguageEmailFiles {
  /** email.json: every email's own words. */
  email: object;
  /** statements.json: the words of a decision, shared with Reports and decisions (S1-E13-14). */
  statements: object;
}

/** The languages that have their emails written. */
export const emailTextsByLanguage: { en: LanguageEmailFiles } & Partial<
  Record<InterfaceLanguage, LanguageEmailFiles>
> = {
  en: { email: englishEmail, statements: englishStatements },
  ro: { email: romanianEmail, statements: romanianStatements },
};

/**
 * The language to write an email in.
 *
 * @param language - the person's language, or nothing when it isn't known
 * @returns their language when its emails are written, else English
 */
export function emailLanguageFor(language: string | null | undefined): InterfaceLanguage {
  if (!isInterfaceLanguage(language)) return 'en';
  return emailTextsByLanguage[language] === undefined ? 'en' : language;
}

/**
 * The locale to write an email's dates with, so the date is always in the language of the words.
 *
 * @param language - the person's language
 * @returns for example "en-GB" or "ro"
 */
export function emailDateLocale(language: string | null | undefined): string {
  return dateLocaleFor(emailLanguageFor(language));
}

/**
 * Lays one language's texts over the English ones, group by group.
 *
 * @param own - the language's texts
 * @param english - the English texts, which have every key
 * @returns every key, in the language where it has the text
 */
function withEnglishBehind(own: object, english: object): Record<string, unknown> {
  const merged: Record<string, unknown> = { ...english, ...own };
  for (const [key, englishValue] of Object.entries(english)) {
    const ownValue = (own as Record<string, unknown>)[key];
    // Only a group of texts is merged further; a single text is taken whole.
    if (typeof englishValue === 'object' && typeof ownValue === 'object' && ownValue !== null) {
      merged[key] = withEnglishBehind(ownValue, englishValue as object);
    }
  }
  return merged;
}

/**
 * Every email text in one language.
 *
 * @param language - the person's language
 * @returns email.json in the language emailLanguageFor() picks, with English for a missing text
 */
export function emailTextsIn(language: string | null | undefined): EmailTexts {
  const own = emailTextsByLanguage[emailLanguageFor(language)] ?? emailTextsByLanguage.en;
  return withEnglishBehind(own.email, emailTextsByLanguage.en.email) as EmailTexts;
}

/**
 * Every text about a decision in one language.
 *
 * @param language - the person's language
 * @returns statements.json in the language emailLanguageFor() picks, with English for a missing text
 */
export function statementTextsIn(language: string | null | undefined): object {
  const own = emailTextsByLanguage[emailLanguageFor(language)] ?? emailTextsByLanguage.en;
  return withEnglishBehind(own.statements, emailTextsByLanguage.en.statements);
}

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
 * What it calls: src/lib/withEnglishBehind.ts; the rest is the locale files.
 */
import { dateLocaleFor } from '../src/lib/romania-time';
import englishEmail from '../src/locales/en/email.json';
import englishStatements from '../src/locales/en/statements.json';
import romanianEmail from '../src/locales/ro/email.json';
import romanianStatements from '../src/locales/ro/statements.json';
import swedishEmail from '../src/locales/sv/email.json';
import swedishStatements from '../src/locales/sv/statements.json';
import norwegianEmail from '../src/locales/nb/email.json';
import norwegianStatements from '../src/locales/nb/statements.json';
import danishEmail from '../src/locales/da/email.json';
import danishStatements from '../src/locales/da/statements.json';
import germanEmail from '../src/locales/de/email.json';
import germanStatements from '../src/locales/de/statements.json';
import frenchEmail from '../src/locales/fr/email.json';
import frenchStatements from '../src/locales/fr/statements.json';
import spanishEmail from '../src/locales/es/email.json';
import spanishStatements from '../src/locales/es/statements.json';
import italianEmail from '../src/locales/it/email.json';
import italianStatements from '../src/locales/it/statements.json';
import portugueseEmail from '../src/locales/pt/email.json';
import portugueseStatements from '../src/locales/pt/statements.json';
import { withEnglishBehind } from '../src/lib/withEnglishBehind';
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
  sv: { email: swedishEmail, statements: swedishStatements },
  nb: { email: norwegianEmail, statements: norwegianStatements },
  da: { email: danishEmail, statements: danishStatements },
  de: { email: germanEmail, statements: germanStatements },
  fr: { email: frenchEmail, statements: frenchStatements },
  es: { email: spanishEmail, statements: spanishStatements },
  it: { email: italianEmail, statements: italianStatements },
  pt: { email: portugueseEmail, statements: portugueseStatements },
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

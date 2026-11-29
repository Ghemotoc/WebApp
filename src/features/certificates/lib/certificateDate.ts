/**
 * certificateDate: a date as words in a certificate's language (bundle CLASSES, part e; story
 * S1-E8-12; DoD: dates use locale-aware formatting).
 *
 * Who calls it: CertificateSheet, CertificateSentence, MyCertificatesPage, PrintedNameForm and
 * VerifyCertificatePage.
 */
import { writtenLanguageFor } from '@/schemas/interfaceLanguages';

/** The two languages a certificate prints in. */
export type CertificateLanguage = 'ro' | 'en';

/**
 * A date in a language, such as "2 noiembrie 2026" or "2 November 2026".
 *
 * @param isoDate - the date from the database
 * @param language - the language to write it in
 * @returns the date as words
 */
export function certificateDate(isoDate: string, language: CertificateLanguage): string {
  // English certificates use British dates ("15 June 2027"), like the rest of the interface.
  const locale = language === 'en' ? 'en-GB' : 'ro';
  return new Intl.DateTimeFormat(locale, { dateStyle: 'long' }).format(new Date(isoDate));
}

/**
 * A month and year in a language, such as "noiembrie 2026" or "November 2026": the sheet's sentence
 * ends with it (board G16, "…with Class 9B, November 2026").
 *
 * @param isoDate - the date from the database
 * @param language - the language to write it in
 * @returns the month and year as words
 */
export function certificateMonth(isoDate: string, language: CertificateLanguage): string {
  // The same locales as certificateDate, so both dates on a sheet read alike.
  const locale = language === 'en' ? 'en-GB' : 'ro';
  return new Intl.DateTimeFormat(locale, { month: 'long', year: 'numeric' }).format(
    new Date(isoDate),
  );
}

/**
 * The certificate language that matches the page's language: Romanian for Romanian, English for
 * English, Swedish, Danish and Norwegian (MARKETS-2a: they read in English until their texts
 * exist), Romanian when nothing is known.
 *
 * @param pageLanguage - i18n.language
 * @returns 'en' or 'ro'
 */
export function certificateLanguageOf(pageLanguage: string): CertificateLanguage {
  return writtenLanguageFor(pageLanguage);
}

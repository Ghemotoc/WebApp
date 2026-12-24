/**
 * Staff › Settings › Markets and languages (story S1-E11-05): each language with the moderators who
 * read it, each market with its legal check, and changing their status.
 *
 * Who calls it: hooks/useMarketsAdmin.ts and, for one staff member's languages, the staff roles
 * page (features/staff/components/StaffLanguages.tsx).
 * What it calls next: language_moderator_counts(), language_opening_checks() and
 * admin_check_report_texts() (S1-E18-04), the markets table (anyone reads it) and
 * admin_set_language_status(), admin_set_market() and admin_set_staff_languages()
 * (…_s1_e11_05_markets_and_languages.sql). The database applies the rules (a moderator for each
 * open language, the legal check, the owner opens a market) and writes the audit log.
 */
import type { Enums } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';

import { settingsErrorFrom } from './settingsAdmin';

/** Open, Ready to open or Closed. */
export type OpeningStatus = Enums<'market_status'>;

/** A market's legal check. */
export type LegalCheckStatus = Enums<'legal_check_status'>;

/** One language as the settings screen shows it. */
export interface LanguageRow {
  code: string;
  status: OpeningStatus;
  isInterface: boolean;
  moderators: number;
}

/** What an interface language still lacks before it can open (S1-E18-04). */
export interface LanguageOpeningCheck {
  code: string;
  /** 'names' (usernames and pen names), 'comments' (the kind-words nudge), both or none. */
  missingWordLists: string[];
  /** Countries where most readers of the language live and whose help numbers are missing. */
  countriesWithoutHelp: string[];
  /** Whether staff checked the report form, reasons, decision notice and appeal in it. */
  areReportTextsChecked: boolean;
  /** Tags, genres and moods without a name in it. */
  missingNames: number;
}

/** One market as the settings screen shows it. */
export interface MarketRow {
  countryCode: string;
  status: OpeningStatus;
  legalCheck: LegalCheckStatus;
  languages: string[];
}

/**
 * Reads every language with how many moderators read it.
 *
 * @param client - the shared Supabase client
 * @returns the languages, interface languages first
 * Errors: throws SettingsAdminError when the database can't be read.
 */
export async function fetchLanguages(client: AppSupabaseClient): Promise<LanguageRow[]> {
  const { data, error } = await client.rpc('language_moderator_counts');
  if (error !== null) throw settingsErrorFrom(error);
  return data.map((row) => ({
    code: row.code,
    status: row.status,
    isInterface: row.is_interface,
    moderators: row.moderators,
  }));
}

/**
 * Reads what each interface language still lacks before it can open (S1-E18-04).
 *
 * @param client - the shared Supabase client
 * @returns one entry per interface language
 * Errors: throws SettingsAdminError when the database can't be read.
 */
export async function fetchLanguageOpeningChecks(
  client: AppSupabaseClient,
): Promise<LanguageOpeningCheck[]> {
  const { data, error } = await client.rpc('language_opening_checks');
  if (error !== null) throw settingsErrorFrom(error);
  return data.map((row) => ({
    code: row.code,
    missingWordLists: row.missing_word_lists,
    countriesWithoutHelp: row.countries_without_help,
    areReportTextsChecked: row.are_report_texts_checked,
    missingNames: row.missing_names,
  }));
}

/**
 * Records that staff checked the report texts in a language, or takes the check back.
 *
 * @param client - the shared Supabase client
 * @param languageCode - for example 'sv'
 * @param isChecked - the new value
 * Errors: throws SettingsAdminError; "invalid" carries language_is_open for an open language.
 */
export async function setReportTextsChecked(
  client: AppSupabaseClient,
  languageCode: string,
  isChecked: boolean,
): Promise<void> {
  const { error } = await client.rpc('admin_check_report_texts', {
    language_code: languageCode,
    is_checked: isChecked,
  });
  if (error !== null) throw settingsErrorFrom(error);
}

/**
 * Reads every market, open ones first.
 *
 * @param client - the shared Supabase client
 * @returns the markets
 * Errors: throws SettingsAdminError when the database can't be read.
 */
export async function fetchMarkets(client: AppSupabaseClient): Promise<MarketRow[]> {
  const { data, error } = await client
    .from('markets')
    .select('country_code, status, legal_check, languages')
    .order('is_open', { ascending: false })
    .order('country_code');
  if (error !== null) throw settingsErrorFrom(error);
  return data.map((row) => ({
    countryCode: row.country_code,
    status: row.status,
    legalCheck: row.legal_check,
    languages: row.languages,
  }));
}

/**
 * Opens, readies or closes a language.
 *
 * @param client - the shared Supabase client
 * @param languageCode - for example 'ro'
 * @param status - the new status
 * Errors: throws SettingsAdminError; "invalid" carries no_moderator, interface_language,
 *   names_missing, word_lists_missing, help_numbers_missing or report_texts_unchecked.
 */
export async function setLanguageStatus(
  client: AppSupabaseClient,
  languageCode: string,
  status: OpeningStatus,
): Promise<void> {
  const { error } = await client.rpc('admin_set_language_status', {
    language_code: languageCode,
    new_status: status,
  });
  if (error !== null) throw settingsErrorFrom(error);
}

/**
 * Changes a market's status and legal check.
 *
 * @param client - the shared Supabase client
 * @param market - the market with its new status and legal check
 * Errors: throws SettingsAdminError; "invalid" carries legal_check_not_done or no_open_language,
 *   "not_allowed" carries owner_only when an admin tries to open a market.
 */
export async function saveMarket(
  client: AppSupabaseClient,
  market: Pick<MarketRow, 'countryCode' | 'status' | 'legalCheck'>,
): Promise<void> {
  const { error } = await client.rpc('admin_set_market', {
    market_country: market.countryCode,
    new_status: market.status,
    new_legal_check: market.legalCheck,
  });
  if (error !== null) throw settingsErrorFrom(error);
}

/**
 * Reads the codes of the languages table, interface languages first: the languages staff and
 * moderators can say they read (S1-E11-05). Story languages are wider since S1-E3-01 (any
 * language of the world), but who reads what stays the table's list.
 *
 * @param client - the shared Supabase client
 * @returns the codes, for example ['ro', 'en', 'sv']
 * Errors: throws SettingsAdminError when the database can't be read.
 */
export async function fetchLanguageTableCodes(client: AppSupabaseClient): Promise<string[]> {
  const { data, error } = await client.rpc('story_language_choices');
  if (error !== null) throw settingsErrorFrom(error);
  return data.map((row) => row.code);
}

/**
 * Reads the languages one staff member reads.
 *
 * @param client - the shared Supabase client
 * @param staffUserId - the staff member's user ID
 * @returns their language codes
 * Errors: throws SettingsAdminError when the database can't be read.
 */
export async function fetchStaffLanguages(
  client: AppSupabaseClient,
  staffUserId: string,
): Promise<string[]> {
  const { data, error } = await client
    .from('staff_languages')
    .select('language_code')
    .eq('user_id', staffUserId)
    .order('language_code');
  if (error !== null) throw settingsErrorFrom(error);
  return data.map((row) => row.language_code);
}

/**
 * Records the languages a staff member reads (the whole list).
 *
 * @param client - the shared Supabase client
 * @param staffUserId - the staff member's user ID
 * @param languageCodes - every language they read
 * Errors: throws SettingsAdminError.
 */
export async function saveStaffLanguages(
  client: AppSupabaseClient,
  staffUserId: string,
  languageCodes: string[],
): Promise<void> {
  const { error } = await client.rpc('admin_set_staff_languages', {
    target_user_id: staffUserId,
    language_codes: languageCodes,
  });
  if (error !== null) throw settingsErrorFrom(error);
}

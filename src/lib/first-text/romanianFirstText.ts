/**
 * The Romanian interface text every page needs before its first screen, in one file (SPEED-3,
 * S1-E4-13), so a visit fetches it in one trip.
 *
 * Who calls it: src/lib/i18n-loading.ts, only for somebody who reads in Romanian; /start-files.js asks
 * for the built file as soon as the page opens (server/start-files.ts). Its twin is englishFirstText.ts.
 * What it holds: firstTextNamespaces, as i18n-loading.ts explains.
 */
import account from '@/locales/ro/account.json';
import ads from '@/locales/ro/ads.json';
import authorNames from '@/locales/ro/authorNames.json';
import common from '@/locales/ro/common.json';
import legal from '@/locales/ro/legal.json';
import reading from '@/locales/ro/reading.json';
import writing from '@/locales/ro/writing.json';

import { rememberLanguageTexts } from '../otherLanguageTexts';

/** The text of each namespace, by its name. */
export const firstText = { common, legal, account, writing, reading, ads };

// The descriptions that stand for a classic's author are read without i18next (S1-E18-29).
rememberLanguageTexts('ro', { authorNames });

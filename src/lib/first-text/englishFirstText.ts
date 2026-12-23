/**
 * The English interface text every page needs before its first screen, in one file (SPEED-3,
 * S1-E4-13), so a visit fetches it in one trip.
 *
 * Who calls it: src/lib/i18n-loading.ts, only for somebody who reads in English; /start-files.js asks
 * for the built file as soon as the page opens (server/start-files.ts). Its twin is romanianFirstText.ts.
 * What it holds: firstTextNamespaces, as i18n-loading.ts explains.
 */
import account from '@/locales/en/account.json';
import ads from '@/locales/en/ads.json';
import common from '@/locales/en/common.json';
import legal from '@/locales/en/legal.json';
import reading from '@/locales/en/reading.json';
import writing from '@/locales/en/writing.json';

/** The text of each namespace, by its name. */
export const firstText = { common, legal, account, writing, reading, ads };

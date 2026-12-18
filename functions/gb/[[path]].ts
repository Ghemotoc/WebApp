/**
 * Cloudflare Pages Function for every address under /gb/: the older country-and-language
 * addresses (LOCALISE-1), such as "/gb/en/help", which now forward for good to the address that
 * names only its language (LANG-1).
 *
 * The file's name is what makes Cloudflare run it for this country's addresses only; the work is
 * in server/localised-page-function.ts, shared by every language's and country's file.
 */
export { onRequestGet } from '../../server/localised-page-function';

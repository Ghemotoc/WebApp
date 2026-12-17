/**
 * Cloudflare Pages Function for every address under /nb/: the website pages in this language,
 * such as "/nb/help" (LANG-1).
 *
 * The file's name is what makes Cloudflare run it for this language's addresses only; the work is
 * in server/localised-page-function.ts, shared by every language's file.
 */
export { onRequestGet } from '../../server/localised-page-function';

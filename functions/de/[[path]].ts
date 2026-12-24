/**
 * Cloudflare Pages Function for every address under /de/: the pages in this language, such as
 * "/de/discover" and "/de/help" (LANG-1, LANG-2; every language since S1-E18-02).
 *
 * The file's name is what makes Cloudflare run it for this language's addresses only; the work is
 * in server/language-pages-function.ts, shared by every language's file.
 */
export { onRequestGet } from '../../server/language-pages-function';

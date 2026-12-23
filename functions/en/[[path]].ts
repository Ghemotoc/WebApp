/**
 * Cloudflare Pages Function for every address under /en/ (S1-E11-62). English lives at the plain
 * address ("/guides"), so "/en/guides" forwards there for good.
 *
 * The file's name is what makes Cloudflare run it for these addresses only; the work is in
 * server/localised-page-function.ts, shared by every language's file.
 */
export { onRequestGet } from '../../server/localised-page-function';

/**
 * Cloudflare Pages Function for every address under /ro/: the Romanian website pages, such as
 * "/ro/help" (LANG-1), and the older "/ro/<language>/…" addresses, which forward for good.
 *
 * The file's name is what makes Cloudflare run it for these addresses only; the work is in
 * server/localised-page-function.ts, shared by every language's and country's file.
 */
export { onRequestGet } from '../../server/localised-page-function';

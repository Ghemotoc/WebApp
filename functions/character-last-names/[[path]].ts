/**
 * Cloudflare Pages Function for the last names for characters: "/character-last-names" and every
 * address under it (S1-E3-34).
 *
 * The answer is the first names' one: server/names-head.ts reads from the address which kind of
 * names the page shows. What it calls: functions/character-names/[[path]].ts.
 */
export { onRequestGet } from '../character-names/[[path]]';

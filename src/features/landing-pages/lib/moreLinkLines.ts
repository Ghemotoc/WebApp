/**
 * moreLinkLines: reads the More links block, one link a line (S1-E11-100):
 *   Name | what waits there | /address
 * The address is a page of ours, without a language in front; the page adds "/ro" itself.
 * landing_tool_problems() checks the same format before publishing.
 * Who calls it: MoreLinksBlock, talkLines and server/landing-words.ts. What it calls: planLines(), so every
 * block reads lines the same way.
 */
import { planLines } from './planBlocks';

/** One link to another page. */
export interface MoreLink {
  name: string;
  words: string;
  address: string;
}

/**
 * Reads the links. A line without a name, or whose address isn't a page of ours, is left out, so
 * nothing on the page can send a visitor to another site.
 *
 * @param words - the field's words
 * @returns the links in order
 */
export function parseMoreLinks(words: string): MoreLink[] {
  const links: MoreLink[] = [];
  for (const line of planLines(words)) {
    const [name = '', body = '', address = ''] = line.split('|').map((part) => part.trim());
    // "//name" would open another site, so a second slash is refused.
    const isOurPage = /^\/[a-z0-9_-]/.test(address);
    if (name === '' || !isOurPage) continue;
    links.push({ name, words: body, address });
  }
  return links;
}

/**
 * The first post of a forum thread started from a chapter passage (bundle 14d IDEAS-3, part f;
 * idea IDEA-20261102-10, criterion 1): the passage quoted, then a link back to the chapter.
 *
 * The quote is the same short passage sharing already allows (at most 280 characters and five
 * blocks), so the copy limits stay as they are. The link is the passage link (S1-E4-11): no
 * sharer ID and no tracking code.
 * Who calls it: components/DiscussPassageButton.tsx. What it calls: lib/shareLink.ts.
 */
import type { SpotRange } from '@/lib/chapter-blocks';

import type { ChapterAddress } from '../api/sharing';

import { passageShareLink, plainLink } from './shareLink';

/** The forum a passage goes to: "Book talk", in Reading. */
export const passageForumSlug = 'book-talk';

/** What the new-thread form gets through the router's state. */
export interface PassageThreadDraft {
  initialBody: string;
}

/**
 * A passage as a Markdown quote. A poem keeps its shape (S1-E5-20): two spaces end each line, and an
 * empty line between stanzas stays inside the quote.
 *
 * @param passage - the passage
 * @returns the quote, every line starting with ">"
 */
function quoteInMarkdown(passage: string): string {
  return passage
    .trim()
    .split(/\n{2,}/)
    .map((stanza) => `> ${stanza.split('\n').join('  \n> ')}`)
    .join('\n>\n');
}

/**
 * Builds the first post's words.
 *
 * @param passage - the selected passage, its spaces already made single; a poem with its lines
 * @param linkText - the link's words, already translated ("From chapter 3 of “Ploaia”")
 * @param link - where it points: the chapter's address and the passage's blocks
 * @param link.address - the chapter
 * @param link.blocks - the blocks the passage covers
 * @returns the Markdown: a quote, a blank line, then the link
 */
export function passageThreadBody(
  passage: string,
  linkText: string,
  link: { address: ChapterAddress; blocks: SpotRange },
): string {
  // Square brackets would end the link's words early, so they become round ones.
  const safeLinkText = linkText.replace(/\[/g, '(').replace(/\]/g, ')');
  return `${quoteInMarkdown(passage)}\n\n[${safeLinkText}](${plainLink(passageShareLink(link.address, link.blocks))})\n\n`;
}

/**
 * Reads the draft a passage button sent, from the router's state.
 *
 * @param state - location.state, whatever it holds
 * @returns the first post's words, or an empty string when the page wasn't opened from a passage
 */
export function initialBodyFrom(state: unknown): string {
  if (typeof state !== 'object' || state === null) return '';
  const body = (state as Partial<PassageThreadDraft>).initialBody;
  return typeof body === 'string' ? body : '';
}

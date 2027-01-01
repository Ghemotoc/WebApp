/**
 * Finds the web addresses in a message from the team, so they can be pressed (story S1-E10-41).
 *
 * Who calls it: TeamMessagePanel. What it calls: nothing. Only https addresses become links: staff
 * write the words, and the ready message holds the address of a list of helplines.
 */

/** One piece of the message. */
export interface MessagePart {
  text: string;
  isLink: boolean;
  /** Where it starts in the message, which names the piece for React. */
  start: number;
}

/** An https address up to the next space, without the full stop or comma that ends the sentence. */
const addressPattern = /https:\/\/[^\s<>"]*[^\s<>".,;:!?)]/g;

/**
 * Cuts a message into plain words and addresses, in order.
 *
 * @param words - the message
 * @returns its pieces; together they are the message again
 */
export function splitLinks(words: string): MessagePart[] {
  const parts: MessagePart[] = [];
  let end = 0;
  for (const found of words.matchAll(addressPattern)) {
    // Step 1: the words before the address, when there are any.
    if (found.index > end) {
      parts.push({ text: words.slice(end, found.index), isLink: false, start: end });
    }
    // Step 2: the address.
    parts.push({ text: found[0], isLink: true, start: found.index });
    end = found.index + found[0].length;
  }
  // Step 3: the words after the last address.
  if (end < words.length) parts.push({ text: words.slice(end), isLink: false, start: end });
  return parts;
}

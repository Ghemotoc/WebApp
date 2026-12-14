/**
 * heroTitle: whether a landing hero's raspberry line is a sentence of its own (LANDING-FIX-1a,
 * doc finding F7: "Write stories online, one chapter at a time. Find the people who want to read
 * them." reads as two sentences, so the second goes on its own line).
 *
 * Who calls it: components/LandingHero.tsx. What it calls: nothing.
 * Older copy whose raspberry end carries on the title's sentence ("…one chapter at a time and
 * find the people…", campaign and About us pages) keeps it on the same line.
 */

/** The marks that end a sentence. */
const sentenceEnd = /[.!?…]["”’)]*$/u;

/**
 * Whether the title is a finished sentence, so the raspberry line starts a new one.
 *
 * @param title - the hero's title
 * @returns true when the title ends with a full stop, a question or exclamation mark or "…"
 */
export function isAccentOwnSentence(title: string): boolean {
  return sentenceEnd.test(title.trim());
}

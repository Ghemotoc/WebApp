/**
 * boldNumber: draws a counted phrase with its number in bold, as board F01 draws the forum
 * numbers ("**312** threads", kit .fonum b) (NEWLOOK-9b).
 *
 * The phrase comes whole from the locale files, so each language keeps its own word order
 * ("312 threads", "312 de fire"); this only finds the formatted number inside it and wraps it.
 * Who uses it: ForumRow. What it calls: nothing.
 */
import type { ReactNode } from 'react';

/**
 * Wraps the first copy of the number inside the phrase in <b>.
 *
 * @param phrase - the translated phrase, such as "312 threads"
 * @param formattedNumber - the number exactly as the phrase shows it, such as "312" or "4.1K"
 * @returns the phrase with the number in bold, or the phrase as it is when the number isn't in it
 */
export function boldNumber(phrase: string, formattedNumber: string): ReactNode {
  // Step 1: find the number; a translation that spells it differently keeps the plain phrase.
  const start = phrase.indexOf(formattedNumber);
  if (formattedNumber === '' || start === -1) return phrase;
  // Step 2: the words before, the number in bold, the words after.
  const end = start + formattedNumber.length;
  return (
    <>
      {phrase.slice(0, start)}
      <b className="type-label font-semibold text-ink">{formattedNumber}</b>
      {phrase.slice(end)}
    </>
  );
}

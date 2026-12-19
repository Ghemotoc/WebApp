/**
 * BoldWords: words with **bold** parts, as staff write them in the About us page's lines (the UN
 * goals' targets, Meet Robert's big line). Real <b> elements, never raw HTML (rule 8).
 * Who draws it: the About blocks. What it calls: boldParts() in lib/aboutLines.ts.
 */
import { boldParts } from '../../lib/aboutLines';

/** What the words need: the words, and the class of the bold parts. */
interface BoldWordsProps {
  words: string;
  boldClassName?: string;
}

/**
 * Renders the words.
 *
 * @returns the plain and bold parts in order
 */
export function BoldWords({ words, boldClassName = 'font-semibold' }: BoldWordsProps) {
  return (
    <>
      {boldParts(words).map((part, position) =>
        part.isBold ? (
          <b key={position} className={boldClassName}>
            {part.text}
          </b>
        ) : (
          <span key={position}>{part.text}</span>
        ),
      )}
    </>
  );
}

/**
 * PassageLines: a passage taken out of a chapter, drawn as its writer set it (story S1-E5-20; Robert,
 * 23 Dec 2026, 13:07 UTC: a poem on the home page has to look like a poem).
 *
 * Prose is one paragraph. A poem is one paragraph for each stanza, with every line on a line of its
 * own: a line too long for its place goes on under itself, set in, and an indented line stays
 * indented, as in the reader (the `.tmc-poem-line` styles in src/styles/index.css). Each line is its
 * own block, so a screen reader reads line by line.
 * The type and the colour come from the element around it, usually a <blockquote>.
 * Who uses it: LandingPassagePanel (home page), ClassicsPassageCard (Classics), FirstChapterPaper
 * (landing pages) and LinesReadersLoved (Writing). Every new place that shows a passage uses it too.
 * What it calls: stanzasOf (src/lib/verseLines.ts).
 */
import { isVerse, stanzasOf, type VerseLine } from '@/lib/verseLines';
import { cn } from '@/lib/utils';

/**
 * Takes out the backslash a chapter's Markdown puts before a sign ("\4\. Macht hoch" is
 * "4. Macht hoch"), because a passage is shown as plain text (S1-E18-22).
 *
 * @param passage - the passage as the database sends it
 * @returns the passage without those backslashes
 */
function withoutEscapes(passage: string): string {
  return passage.replace(/\\(?=[\d!-/:-@[-`{-~])/g, '');
}

/** One line of a poem, set in as far as its writer set it. */
function PoemLine({ line }: { line: VerseLine }) {
  return (
    <span
      className={cn('tmc-poem-line', line.indentSteps > 0 && `tmc-poem-indent-${line.indentSteps}`)}
    >
      {line.words}
    </span>
  );
}

/**
 * Renders the passage.
 *
 * @param props.passage - the words; a line break ends a poem's line, an empty line ends a stanza
 * @returns one paragraph of prose, or the poem's stanzas
 */
export function PassageLines({ passage }: { passage: string }) {
  const plainPassage = withoutEscapes(passage);
  if (!isVerse(plainPassage)) return <p className="m-0">{plainPassage}</p>;
  return (
    <div className="tmc-passage-poem">
      {stanzasOf(plainPassage).map((stanza, stanzaIndex) => (
        <p key={stanzaIndex} className="m-0 mt-4 first:mt-0">
          {stanza.map((line, lineIndex) => (
            <PoemLine key={lineIndex} line={line} />
          ))}
        </p>
      ))}
    </div>
  );
}

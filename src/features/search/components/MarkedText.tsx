/**
 * MarkedText: a piece of a search result with the searched words marked, as board A08 of the
 * website new look draws them (NEWLOOK-4c: "The <mark>Salt</mark> Mine Choir").
 *
 * Each match is a <mark> on the yellow card colour with the heading colour (dark grey with white
 * at night), the kit's `mark`. Matching ignores capitals and accents, as the database's search
 * does, so "stefan" marks "Ștefan" (highlightMatches, shared with the Story Atlas).
 * Who uses it: StoryResultRow. What it calls: highlightMatches().
 */
import { highlightMatches } from '@/features/atlas/lib/highlightMatches';

/**
 * Renders the text with its matches marked.
 *
 * @param props.text - the text to show (a title or a blurb)
 * @param props.term - what the reader searched for
 * @returns the pieces, to sit inside the caller's element
 */
export function MarkedText({ text, term }: { text: string; term: string }) {
  return (
    <>
      {highlightMatches(text, term).map((part, place) =>
        part.isMatch ? (
          <mark key={place} className="bg-card-yellow px-1 text-ink-heading">
            {part.text}
          </mark>
        ) : (
          <span key={place}>{part.text}</span>
        ),
      )}
    </>
  );
}

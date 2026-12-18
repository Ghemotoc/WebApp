/**
 * HistoricalReaderNote: the one lazy door to a historical document's two reader notes (story
 * HISTDOC-1, board B25), so the chapter reader keeps a single import for both and stays inside
 * its download budget (scripts/check-bundle-size.ts).
 * Who shows it: ChapterReading, lazily, only for a historical document: once above the text and
 * once in the left rail.
 * What it calls next: HistoricalContextNote (above the text) or HistoricalSideNote (the rail).
 */
import { HistoricalContextNote } from './HistoricalContextNote';
import { HistoricalSideNote } from './HistoricalSideNote';

/**
 * Renders the note for its place.
 *
 * @param props.place - 'text' for the note above the chapter, 'rail' for the left rail's note
 * @param props.isFirstChapter - on the first chapter the note above the text is the full one
 * @returns the note
 */
export default function HistoricalReaderNote(props: {
  place: 'text' | 'rail';
  isFirstChapter?: boolean;
}) {
  if (props.place === 'rail') return <HistoricalSideNote />;
  return <HistoricalContextNote isFirstChapter={props.isFirstChapter === true} />;
}

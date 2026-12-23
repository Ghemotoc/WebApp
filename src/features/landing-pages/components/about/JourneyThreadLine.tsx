/**
 * JourneyThreadLine: the About us journey's thread, drawn behind the stops' dots (ABOUT-3, board
 * v5.8; gliding since ABOUT-5b, board v10; Robert, 22 Dec 2026, 20:33 UTC).
 *
 * Grey runs under everything. Over it the line glides down as the reader scrolls: raspberry to
 * today's stop, where the red ends (Robert, 19 Dec 2026, 16:21 UTC), then plum. The last stop to
 * the open end is dashed raspberry.
 * It is its own component because it draws again on every frame of the glide, and the stops
 * beside it need not.
 * Who draws it: JourneyBlock. What it calls: useJourneyGlide().
 */
import { useJourneyGlide, type JourneyGlideOptions } from '../../hooks/useJourneyGlide';

/**
 * One straight piece of the thread, drawn down the middle of the dots.
 *
 * @returns the piece, or null when it has no length
 */
function ThreadPiece({ from, to, look }: { from: number; to: number; look: string }) {
  if (to <= from) return null;
  return (
    <span
      aria-hidden="true"
      className={`absolute left-[22px] w-1 lg:left-[30px] ${look}`}
      style={{ top: from, height: to - from }}
    />
  );
}

/**
 * Renders the thread's four pieces.
 *
 * @param props - the list, its dots, today's place and what opening a stop does
 * @returns the pieces, or null before the first measure
 */
export function JourneyThreadLine(props: JourneyGlideOptions) {
  const thread = useJourneyGlide(props);
  if (thread === null) return null;
  return (
    <>
      <ThreadPiece from={thread.start} to={thread.last} look="bg-hairline" />
      <ThreadPiece from={thread.start} to={Math.min(thread.tip, thread.now)} look="bg-link" />
      <ThreadPiece from={thread.now} to={thread.tip} look="bg-chip-on" />
      <ThreadPiece from={thread.last} to={thread.end} look="border-l-4 border-dashed border-link" />
    </>
  );
}

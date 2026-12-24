/**
 * PlayLines: a scene as readers see it, in the live play layout (S1-E11-92). It draws the same
 * parts with the same classes as a published play (playScript.ts, styles in src/styles/index.css),
 * so a change to the reader's layout changes this box too. The name keeps its colon for screen
 * readers, as the reader does. `tmc-play--box` narrows the names' column for half a page.
 * Who shows it: TryPlayBlock and RenameCastBlock. What it calls: nothing.
 */
import type { CSSProperties } from 'react';

import type { TypedPlayLine } from '../../lib/typedPlay';

/** The reader's text at the reading step (20/34), in the story font. */
const readingSize = {
  '--reading-font-size': '20px',
  '--reading-line-height': '34px',
} as CSSProperties;

/**
 * One line of the scene.
 *
 * @returns the speech, direction, heading or plain paragraph
 */
function PlayLine({ line }: { line: TypedPlayLine }) {
  if (line.kind === 'speech') {
    return (
      <p className="tmc-play-say">
        <span className="tmc-play-who">
          {line.name}
          <span className="sr-only">:</span>
        </span>
        <span className="tmc-play-line"> {line.words}</span>
      </p>
    );
  }
  if (line.kind === 'direction') return <p className="tmc-play-direction">{line.words}</p>;
  // Acts and scenes keep the reader's own heading levels, under this part's h2.
  if (line.kind === 'act') return <h2>{line.words}</h2>;
  if (line.kind === 'scene') return <h3>{line.words}</h3>;
  return <p>{line.words}</p>;
}

/**
 * Renders the scene.
 *
 * @param props.lines - the lines, read by readTypedPlay()
 * @returns the text in the reader's look
 */
export function PlayLines({ lines }: { lines: readonly TypedPlayLine[] }) {
  return (
    <div data-reading-font="serif" style={readingSize}>
      <div className="tmc-chapter-text tmc-chapter-text--reader tmc-play tmc-play--box">
        {lines.map((line, place) => (
          <PlayLine key={place} line={line} />
        ))}
      </div>
    </div>
  );
}

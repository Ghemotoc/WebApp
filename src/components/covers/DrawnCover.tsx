/**
 * DrawnCover: a story cover we draw ourselves: a design, two palette colours, the title and the
 * pen name (story S1-E3-01; S1-E3-13 reuses it for automatic covers).
 *
 * The rules (DoD design rules, covers; decided 16 Oct 2026):
 *   - The full title is always shown: it wraps on spaces and keeps its look's one size, shrinking
 *     only when it would run past its room (src/lib/cover-title.ts; Robert, 26 Nov 2026), never
 *     an ellipsis, a broken word or clipping. The writer's line counts in that room (S1-E3-21).
 *   - The title is real text; the artwork behind it is decorative and hidden from screen readers.
 *   - Dark or light title text is chosen so it always reaches 4.5:1 on its surface.
 *   - On a patterned design the words sit on a solid box, so no line crosses them (FIXES-1b;
 *     titleSurfaceFor() in coverDesigns.ts).
 * The artwork is drawn on a 100 × 160 canvas and scaled to the box.
 * Corners and shadow (board Q01, kit/ag.css .cv; NEWLOOK-1b re-check, 5 Dec 2026): 6 px corners
 * (--radius-cover) and the cover shadow (--shadow-cover, none at night), with no edge line.
 * The three looks (bundle CALM-4, handover Step 2; choice.style): Label puts the pattern behind a
 * paper label near the top (80.8% of the width, 9.6% each side, 12% from the top, 4 px corners)
 * holding the title alone; Big title sets the title large at the top left on the plain colour;
 * Initial sets the Big title's words over the title's first letter, huge and faint, cropped by the
 * right edge and the foot. The writer (pen name, else @username; a classic's author) sits under
 * the title, after a short raspberry line, wherever a place passes one (canvas V92, Robert,
 * 12 Dec 2026, option C: "it should show like that everywhere"), so the cover alone carries the
 * title and the writer and nothing is written under it. The writer is smaller than the title and
 * always fits without splitting a word (CoverWriterLine; Robert, 13 Dec 2026). Every size inside is in cqi (1% of the cover's width; the cover-* classes in index.css),
 * so a cover looks the same at every width; under 100 px it shows the title only, because the
 * title is written beside it. The title font is Literata 600 unless the writer picked another
 * (choice.titleFont). These replace the per-size padding and title tables of S1-E3-01; `size`
 * stays as a label for tests and styles.
 * Colours (bundle NEWLOOK-1b): the twelve new-look colours of coverDesigns.ts. Ink draws through
 * the night-only --cover-ink token (#3A1547), falling back to #2A0E33 by day, so it stands off the
 * black page
 * (board Q01n); classics are plain colours like any other cover (the painted backdrops went on
 * 4 Dec 2026, 21:13 UTC).
 * Who uses it: StoryCard (shelves), DrawnCoverPicker, NewStoryPreview and StorySettingsSide (the writer's previews),
 * WriterStoryRow (Writing), and later the story page and the teaser.
 */
import type { CSSProperties } from 'react';

import { anthemFlagAddress, anthemFlagRatio } from '@/lib/anthemFlags';
import { coverFlagRoom, coverTitleFitVariables, type CoverFlagRoom } from '@/lib/cover-title';
import { firstLetterOf } from '@/lib/first-letter';
import { cn } from '@/lib/utils';

import {
  coverDesignByKey,
  coverPalette,
  coverWordsAreLight,
  titleColourOn,
  type DrawnCoverChoice,
} from './coverDesigns';
import { coverArtwork } from './coverArtwork';
import { CoverWriterLine } from './CoverWriterLine';

/**
 * The places a drawn cover is shown. Since CALM-4 the sizes inside the cover follow its width, so
 * this only names the place (data-cover-size), for tests and for anyone reading the page.
 */
export type DrawnCoverSize = 'tile' | 'preview' | 'card' | 'shelf' | 'wall';

/** What a DrawnCover needs. */
export interface DrawnCoverProps {
  title: string;
  /** The pen name or @username drawn under the title (canvas V92); left out on picker tiles. */
  penName?: string;
  choice: DrawnCoverChoice;
  size: DrawnCoverSize;
  /**
   * True when the real title is repeated as text right beside the cover (shelf cards), so screen
   * readers don't read it twice: the whole cover is then hidden from them.
   */
  isDecorative?: boolean;
  className?: string;
}

/**
 * Draws the pattern artwork for a design in the accent colour, scaled to the cover.
 *
 * @returns the SVG, hidden from screen readers, or nothing for a plain design
 */
function CoverArtwork({ choice }: { choice: DrawnCoverChoice }) {
  const { kind } = coverDesignByKey(choice.design);
  const artwork = coverArtwork(kind);
  if (artwork.fillPath === '' && artwork.strokePath === '') return null;
  return (
    <svg
      viewBox="0 0 100 160"
      preserveAspectRatio="xMidYMax slice"
      aria-hidden="true"
      focusable="false"
      className="absolute inset-0 h-full w-full"
      style={{ color: coverPalette[choice.accent] }}
    >
      {artwork.fillPath !== '' && <path d={artwork.fillPath} fill="currentColor" />}
      {artwork.strokePath !== '' && (
        <path
          d={artwork.strokePath}
          fill="none"
          stroke="currentColor"
          strokeWidth={artwork.strokeWidth}
          strokeLinecap="round"
          strokeLinejoin="round"
        />
      )}
    </svg>
  );
}

/** The title and pen name, shared by the three looks; each look places and sizes them. */
interface CoverWordsProps {
  title: string;
  penName?: string;
}

/**
 * Label: the paper label near the top with the title (Literata 600 at 12cqi, board Q01; 10cqi
 * before Robert's 13 Dec 2026 "titles also bigger"). The
 * label is always paper with dark ink, so it reads at 4.5:1 on every colour and pattern.
 *
 * @returns the label, with the writer under the title when one is passed
 */
function LabelWords({ title, penName }: CoverWordsProps) {
  return (
    <span className="cover-label">
      <span className="cover-words-title">{title}</span>
      <CoverWriterLine penName={penName} look="label" />
    </span>
  );
}

/**
 * Big title: the title large at the top left, straight on the plain background in whichever ink
 * reads best on it (board Q01, .cv.bigt).
 *
 * @returns the words
 */
function BigTitleWords({ title, penName }: CoverWordsProps) {
  return (
    <span className="cover-inner cover-big">
      <span className="cover-words-title">{title}</span>
      <CoverWriterLine penName={penName} look="big_title" />
    </span>
  );
}

/**
 * How strong the Initial's big letter is (board Q01): 32% in white words, 14% in dark ones.
 *
 * @param background - the cover's background hex
 * @returns the opacity the CSS reads as --cover-glyph-opacity
 */
function glyphStrengthOn(background: string): string {
  return coverWordsAreLight(background) ? '0.32' : '0.14';
}

/**
 * Initial: the Big title's words over the title's first letter, drawn huge and faint in the words'
 * own colour and cropped by the cover's right edge and foot (board Q01, .cv .ini).
 *
 * @returns the letter and the words
 */
function InitialWords({ title, penName }: CoverWordsProps) {
  // The first letter, so "Șapte" gives "Ș"; Array.from keeps a letter with a mark whole.
  const firstLetter = firstLetterOf(title);
  return (
    <>
      <span className="cover-glyph" aria-hidden="true">
        {firstLetter}
      </span>
      <span className="cover-inner cover-initial">
        <span className="cover-words-title">{title}</span>
        <CoverWriterLine penName={penName} look="initial" />
      </span>
    </>
  );
}

/**
 * An official national anthem's flag under the words (ANTHEM-FLAGS-1; Robert's thread, 16 Dec
 * 2026, board B24): our own copy of the flag in its own shape, inside a box 40% of the cover wide
 * and 26.7cqi tall, 15% of the height from the foot, with 2 px corners and a hairline (--flag-edge).
 * From 64 to 95 px it is a third of the width, 7% from the foot; under 64 px it sits alone in the
 * middle (index.css .cover-flag). A long title wins: the flag narrows to 28% or is left out
 * (coverFlagRoom; room "none" hides it in index.css except under 64 px, where no words show). It
 * is decoration, hidden from screen readers: the story page says the country in words.
 *
 * @returns the flag
 */
function CoverFlag({ countryCode, room }: { countryCode: string; room: CoverFlagRoom }) {
  const flagStyle = { '--flag-ratio': String(anthemFlagRatio(countryCode)) } as CSSProperties;
  return (
    <span className="cover-flag" data-flag-room={room} style={flagStyle} aria-hidden="true">
      <img src={anthemFlagAddress(countryCode)} alt="" loading="lazy" decoding="async" />
    </span>
  );
}

/**
 * The flag an official national anthem's cover draws, sized by the room its words leave (a long
 * title wins; ANTHEM-FLAGS-1).
 *
 * @returns the flag, or nothing for a cover with no flag
 */
function AnthemFlagOf({
  choice,
  title,
  penName,
}: {
  choice: DrawnCoverChoice;
  title: string;
  penName?: string;
}) {
  if (choice.flag === undefined) return null;
  const room = coverFlagRoom(
    title,
    choice.style ?? 'label',
    choice.titleFont ?? 'reading',
    penName,
  );
  return <CoverFlag countryCode={choice.flag} room={room} />;
}

/**
 * The background colour the cover paints. Ink is the one colour that changes at night (board
 * Q01n, NEWLOOK-1b): the night-only --cover-ink token draws it, falling back to the day value; the
 * day value still picks the words' colour, which is white on both.
 *
 * @param choice - the cover's colours
 * @returns a CSS colour
 */
function paintedBackground(choice: DrawnCoverChoice): string {
  if (choice.background === 'ink') return 'var(--cover-ink, #2A0E33)';
  return coverPalette[choice.background];
}

/**
 * Renders the cover: the background, then the look the writer picked. The box is 2:3 (DESIGN,
 * 20 Nov 2026, CALM-4 check: "covers are 2:3"; bundle.css aspect-ratio 2 / 3); an upload is
 * cropped to it with object-fit: cover (StoryCoverArt). Give it a width with className. It has 6 px corners and
 * casts the cover shadow, with no edge line (board Q01, kit/ag.css .cv; NEWLOOK-1b re-check).
 *
 * @returns the cover
 */
export function DrawnCover({
  title,
  penName,
  choice,
  size,
  isDecorative = false,
  className,
}: DrawnCoverProps) {
  const style = choice.style ?? 'label';
  const background = coverPalette[choice.background];

  // The values the CSS reads: the accent, the title's size steps (its length, its longest word and
  // the room the look and the writer's line leave it) and, off the label, the ink that reads best
  // on the background (the label itself is always paper with dark ink).
  const coverStyle = {
    backgroundColor: paintedBackground(choice),
    color: titleColourOn(background),
    '--cover-glyph-opacity': glyphStrengthOn(background),
    '--book-accent': coverPalette[choice.accent],
    ...coverTitleFitVariables(title, style, choice.titleFont ?? 'reading', penName),
  } as CSSProperties;

  return (
    <span
      aria-hidden={isDecorative ? 'true' : undefined}
      data-cover-design={choice.design}
      data-cover-style={style}
      data-cover-size={size}
      data-title-font={choice.titleFont ?? 'reading'}
      data-cover-flag={choice.flag}
      className={cn(
        'cover-book relative box-border block aspect-[2/3] overflow-hidden rounded-cover shadow-cover',
        className,
      )}
      style={coverStyle}
    >
      {style === 'label' && <CoverArtwork choice={choice} />}
      {style === 'label' && <LabelWords title={title} penName={penName} />}
      {style === 'big_title' && <BigTitleWords title={title} penName={penName} />}
      {style === 'initial' && <InitialWords title={title} penName={penName} />}
      <AnthemFlagOf choice={choice} title={title} penName={penName} />
    </span>
  );
}

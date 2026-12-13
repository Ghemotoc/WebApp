/**
 * ShowcaseReader: the chapter reader at night, drawn small for the Read page's hero (bundle
 * LANDING-CTA; board A10e, kit `.pnight`, `.pprog`): where the reader is, the text size bar
 * (A−, Aa, A+), the story text in Literata with the line the reader stopped on highlighted, then
 * the reading progress and its line ("62% · the place is kept for next time").
 * The panel carries data-theme="night", so it takes the night tokens whatever the page's look
 * (the same way ReadingPaper does). Words come from the hero's showcase_* fields; only the text
 * size marks are interface text.
 * Who shows it: LandingShowcase. What it calls: showcaseParagraphsOf and readingProgressOf.
 */
import { cn } from '@/lib/utils';

import {
  readingProgressOf,
  showcaseParagraphsOf,
  type ShowcaseWords,
} from '../../lib/showcaseLines';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

/** The text size bar's marks, smaller to larger. */
const sizeKeys = ['smaller', 'textSize', 'larger'] as const;

/**
 * The top line: where the reader is on the left, the text size marks on the right.
 *
 * @param props.label - showcase_label ("The Salt Mine Choir · Chapter 3")
 * @returns the line
 */
function ReaderTopLine({ label }: { label: string }) {
  const { t } = useLandingPageTranslation();
  return (
    <div className="flex flex-wrap items-center gap-2 border-b border-hairline pb-3">
      {label !== '' && (
        <span className="min-w-0 flex-1 type-meta text-ink-muted wrap-anywhere">{label}</span>
      )}
      {sizeKeys.map((key) => (
        <span
          key={key}
          className="inline-flex h-7 min-w-7 items-center justify-center rounded-field bg-surface px-2 type-meta font-semibold text-ink-heading"
        >
          {t(`showcase.${key}`)}
        </span>
      ))}
    </div>
  );
}

/**
 * The bottom: a thin progress bar when the meta line starts with a share, then the line itself.
 *
 * @param props.meta - showcase_meta
 * @returns the bar and line, or null when staff wrote no meta line
 */
function ReaderProgress({ meta }: { meta: string }) {
  if (meta === '') return null;
  const progress = readingProgressOf(meta);
  return (
    <div className="flex flex-col gap-2 border-t border-hairline pt-3">
      {progress !== null && (
        <span className="block h-1 overflow-hidden rounded-full bg-hairline">
          <span className="block h-full bg-link" style={{ width: `${String(progress)}%` }} />
        </span>
      )}
      <span className="type-meta text-ink-muted">{meta}</span>
    </div>
  );
}

/**
 * Renders the reader drawing.
 *
 * @param props.words - the picture's words
 * @returns the drawing, in the night look
 */
export function ShowcaseReader({ words }: { words: ShowcaseWords }) {
  const paragraphs = showcaseParagraphsOf(words.text);
  return (
    <div data-theme="night" className="flex flex-col gap-3 bg-story-paper p-6">
      <ReaderTopLine label={words.label} />
      {paragraphs.map((paragraph, position) => (
        <p
          key={`${String(position)}-${paragraph.words}`}
          className={cn(
            'm-0 font-story type-long text-story-ink wrap-anywhere',
            paragraph.isHighlighted && 'rounded-field bg-tint px-2 py-1',
          )}
        >
          {paragraph.words}
        </p>
      ))}
      <ReaderProgress meta={words.meta} />
    </div>
  );
}

/**
 * ShowcaseEditor: the editor drawn small for the Write page's hero (bundle LANDING-CTA; board
 * A10d, kit `.pedbar`, `.pttl`, `.ptxt`, `.pcm`): the toolbar with its save state, the chapter's
 * title, the story text in Literata with the paragraph a reader commented on highlighted and the
 * caret after the last word, the reader's comment, then when the chapter goes up and Publish.
 * Every word comes from the hero's showcase_* fields except the toolbar's fixed marks.
 * Who shows it: LandingShowcase. What it calls: showcaseLinesOf, showcaseParagraphsOf and
 * ShowcaseBubble.
 */
import { cn } from '@/lib/utils';

import {
  showcaseLinesOf,
  showcaseParagraphsOf,
  type ShowcaseLine,
  type ShowcaseWords,
} from '../../lib/showcaseLines';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

import { ShowcaseBubble } from './ShowcaseBubble';

/** The toolbar's marks, in the editor's order: bold, italic, quote and text size. */
const toolbarKeys = ['bold', 'italic', 'quote', 'textSize'] as const;

/**
 * The toolbar: four small marks on the left and the save state on the right.
 *
 * @param props.status - showcase_status ("Saved · 2,140 words")
 * @returns the bar
 */
function EditorToolbar({ status }: { status: string }) {
  const { t } = useLandingPageTranslation();
  return (
    <div className="flex flex-wrap items-center gap-2 border-b border-hairline pb-3">
      {toolbarKeys.map((key) => (
        <span
          key={key}
          className="inline-flex h-7 min-w-7 items-center justify-center rounded-field bg-surface px-2 type-meta font-semibold text-ink-heading"
        >
          {t(`showcase.${key}`)}
        </span>
      ))}
      {status !== '' && <span className="ml-auto type-meta text-ink-muted">{status}</span>}
    </div>
  );
}

/**
 * One paragraph of the story; the last one ends in the caret, where the writer is typing.
 *
 * @param props.paragraph - the words and whether a reader commented on them
 * @param props.isLast - true for the paragraph that carries the caret
 * @returns the paragraph
 */
function EditorParagraph({ paragraph, isLast }: { paragraph: ShowcaseLine; isLast: boolean }) {
  return (
    <p
      className={cn(
        'm-0 font-story type-long text-ink wrap-anywhere',
        paragraph.isHighlighted && 'rounded-field bg-tint px-2 py-1',
      )}
    >
      {paragraph.words}
      {isLast && (
        <span className="ml-1 inline-block h-5 w-0.5 translate-y-1 bg-plum-to align-baseline" />
      )}
    </p>
  );
}

/**
 * Renders the editor drawing.
 *
 * @param props.words - the picture's words
 * @returns the drawing
 */
export function ShowcaseEditor({ words }: { words: ShowcaseWords }) {
  const { t } = useLandingPageTranslation();
  const paragraphs = showcaseParagraphsOf(words.text);
  const comments = showcaseLinesOf(words.lines);
  return (
    <div className="flex flex-col gap-3 bg-surface-inner p-6">
      <EditorToolbar status={words.status} />
      {words.title !== '' && (
        <p className="m-0 font-story type-subheading text-ink-heading wrap-anywhere">
          {words.title}
        </p>
      )}
      {paragraphs.map((paragraph, position) => (
        <EditorParagraph
          key={`${String(position)}-${paragraph.words}`}
          paragraph={paragraph}
          isLast={position === paragraphs.length - 1}
        />
      ))}
      {comments.map((comment, position) => (
        <ShowcaseBubble key={`${String(position)}-${comment.name}`} line={comment} />
      ))}
      <div className="flex flex-wrap items-center gap-3 border-t border-hairline pt-3">
        {words.meta !== '' && (
          <span className="inline-flex h-8 items-center rounded-field bg-tint px-3 type-meta text-ink-heading">
            {words.meta}
          </span>
        )}
        <span className="ml-auto inline-flex h-9 items-center rounded-field bg-plum-to px-4 type-label text-on-plum">
          {t('showcase.publish')}
        </span>
      </div>
    </div>
  );
}

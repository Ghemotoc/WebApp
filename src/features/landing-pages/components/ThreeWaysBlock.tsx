/**
 * ThreeWaysBlock: the Write page's signature section (bundle LANDING-FIX-1b; board A10dp, kit
 * threeWays()): one paragraph shown three ways side by side, as a note in a notes app, in our
 * editor and published, with a reader's note on the line they marked. It shows a writer the whole
 * road from the phone's notes to chapter one in a single glance.
 *
 * Every word comes from the CMS (CLAUDE.md rule 4): the three labels, the notes app's line, the
 * editor's title, the published chapter's line, the paragraph, the marked words and the note. The
 * editor's toolbar letters and its "Saved" are interface text. The three pictures are drawings of
 * our own screens, so each is a figure with its label as the caption; nothing in them is a control.
 * Who shows it: SignatureBlockView. What it calls: wordsOf and splitHighlight.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import { splitHighlight } from '../lib/signatureLines';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the block and each of its pictures need. */
interface ThreeWaysProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** The caption above each picture, in the card title type (kit .h-4). */
const captionClass = 'm-0 type-card-title text-ink-heading';

/**
 * Step 1: the paragraph as a phone's note, on the white inner card.
 *
 * @returns the figure
 */
function NotesWay({ block, language }: ThreeWaysProps) {
  const meta = wordsOf(block, language, 'notes_meta');
  return (
    <figure className="m-0 flex min-w-0 flex-col gap-3">
      <figcaption className={captionClass}>{wordsOf(block, language, 'notes_label')}</figcaption>
      <div className="flex flex-col gap-2 rounded-card border border-hairline bg-note-paper p-6">
        {meta !== '' && <p className="m-0 type-meta text-ink-muted">{meta}</p>}
        <p className="m-0 type-body text-on-note">{wordsOf(block, language, 'passage')}</p>
      </div>
    </figure>
  );
}

/**
 * Step 2: the paragraph in our editor, with its quiet toolbar and the chapter's title.
 *
 * @returns the figure
 */
function EditorWay({ block, language }: ThreeWaysProps) {
  const { t } = useLandingPageTranslation();
  return (
    <figure className="m-0 flex min-w-0 flex-col gap-3">
      <figcaption className={captionClass}>{wordsOf(block, language, 'editor_label')}</figcaption>
      <div className="flex flex-col gap-3 rounded-card border border-hairline bg-editor-paper p-6">
        {/* The toolbar is a drawing: its letters are hidden from screen readers. */}
        <p className="m-0 flex items-center gap-3 border-b border-hairline pb-2 type-meta text-ink-muted">
          <span aria-hidden="true" className="font-semibold text-ink">
            {t('threeWays.tools')}
          </span>
          <span className="ml-auto">{t('threeWays.saved')}</span>
        </p>
        <p className="m-0 type-subheading text-ink-heading">
          {wordsOf(block, language, 'editor_title')}
        </p>
        <p className="m-0 font-story type-long text-story-ink">
          {wordsOf(block, language, 'passage')}
        </p>
      </div>
    </figure>
  );
}

/**
 * Step 3: the published chapter on reading paper, the reader's marked words and their note.
 *
 * @returns the figure
 */
function PublishedWay({ block, language }: ThreeWaysProps) {
  const parts = splitHighlight(
    wordsOf(block, language, 'passage'),
    wordsOf(block, language, 'highlight'),
  );
  const noteBy = wordsOf(block, language, 'note_by');
  const note = wordsOf(block, language, 'note');
  return (
    <figure className="m-0 flex min-w-0 flex-col gap-3">
      <figcaption className={captionClass}>
        {wordsOf(block, language, 'published_label')}
      </figcaption>
      <div className="flex flex-col gap-3 rounded-card border border-hairline bg-story-paper p-6">
        <p className="m-0 type-meta text-ink-muted">
          {wordsOf(block, language, 'published_title')}
        </p>
        <p className="m-0 font-story type-long text-story-ink">
          {parts.before}
          {parts.marked !== '' && (
            <mark className="bg-card-yellow text-on-card">{parts.marked}</mark>
          )}
          {parts.after}
        </p>
        {note !== '' && (
          <p className="m-0 border-t border-hairline pt-3 type-body text-ink">
            {noteBy !== '' && <b className="font-semibold text-ink-heading">{noteBy} </b>}
            {note}
          </p>
        )}
      </div>
    </figure>
  );
}

/**
 * Renders the block: the heading and line, then the three ways, side by side from 1024 px.
 *
 * @returns the section
 */
export function ThreeWaysBlock({ block, language }: ThreeWaysProps) {
  const body = wordsOf(block, language, 'body');
  return (
    <section className="flex flex-col gap-8">
      <div className="flex flex-col gap-3">
        <h2 className="m-0 type-h2 text-ink-heading">{wordsOf(block, language, 'heading')}</h2>
        {body !== '' && <p className="m-0 type-long text-ink">{body}</p>}
      </div>
      {/* The three steps in order, a list so screen readers say "1 of 3". */}
      <ol className="m-0 grid list-none gap-8 p-0 lg:grid-cols-3">
        <li className="min-w-0">
          <NotesWay block={block} language={language} />
        </li>
        <li className="min-w-0">
          <EditorWay block={block} language={language} />
        </li>
        <li className="min-w-0">
          <PublishedWay block={block} language={language} />
        </li>
      </ol>
    </section>
  );
}

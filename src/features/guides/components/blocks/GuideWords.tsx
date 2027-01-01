/**
 * The words inside a guide's visual blocks, and the marks in them (story S1-E11-126).
 *
 * GuideWords draws a text with its paragraphs, lists, bold and italics in one of the sizes the
 * blocks use. NoteNumber is the raspberry circle a mark and its note share, and NumberedNotes the
 * list of notes. A screen reader hears a mark's number as "note 1".
 * Who shows them: the other files in this folder, GuideTryIt and GuideBook. What they call:
 * CmsMarkdown.
 */
import type { ReactNode } from 'react';

import { cn } from '@/lib/utils';
import { CmsMarkdown } from '@/features/website/components/CmsMarkdown';
import type { NumberedPhrase } from '@/features/website/lib/markPhrases';

import { useGuidePageTranslation } from '../../registerGuidePageTranslations';

/** The sizes: story text, plain text, and the small line that names a source. */
const wordStyles = {
  story: 'gap-4 type-lead font-story text-story-ink',
  plain: 'gap-3 type-body text-ink',
  source: 'gap-1 type-meta',
} as const;

/** What a text needs. */
interface GuideWordsProps {
  markdown: string;
  /** The guide's language. */
  language: string;
  look: keyof typeof wordStyles;
  /** Phrases to mark, each with its note's number. */
  phrases?: readonly NumberedPhrase[];
}

/**
 * The circle with a note's number.
 *
 * @param props.number - the number
 * @param props.isMark - true inside a scene, where a screen reader hears "note 1"; in the list of
 *   notes the list counts for itself
 * @returns the circle
 */
export function NoteNumber({ number, isMark = false }: { number: number; isMark?: boolean }) {
  const { t } = useGuidePageTranslation();
  return (
    <>
      {isMark && <span className="sr-only">{` (${t('guidePage.note', { number })}) `}</span>}
      <span
        aria-hidden="true"
        className="inline-grid size-5 shrink-0 place-items-center rounded-full bg-guide-number type-kicker tracking-normal text-on-footer"
      >
        {number}
      </span>
    </>
  );
}

/** The longest last word that is held on one line with its number; a longer one may break. */
const longestHeldWord = 16;

/**
 * A marked phrase with its number after it. Its last word, the number and the punctuation after them
 * stay on one line (Sasha, 1 January 2027), so a closing quotation mark never stands alone.
 *
 * @param words - the phrase
 * @param number - its note's number
 * @param signsAfter - the punctuation right after the phrase
 * @returns the mark
 */
function drawMark(words: string, number: number, signsAfter: string): ReactNode {
  const lastWord = /\S+\s*$/u.exec(words)?.[0] ?? '';
  const held = lastWord.length <= longestHeldWord ? lastWord : '';
  const start = words.slice(0, words.length - held.length);
  const color = 'box-decoration-clone bg-guide-mark text-on-card';
  return (
    <mark className="bg-transparent text-story-ink">
      {start !== '' && (
        <span className={cn(color, 'rounded-s-[4px] ps-1', held === '' && 'rounded-e-[4px] pe-1')}>
          {start}
        </span>
      )}
      <span className="whitespace-nowrap">
        {held !== '' && (
          <span
            className={cn(color, 'rounded-e-[4px] pe-1', start === '' && 'rounded-s-[4px] ps-1')}
          >
            {held}
          </span>
        )}{' '}
        <NoteNumber number={number} isMark />
        {signsAfter}
      </span>
    </mark>
  );
}

/**
 * Renders a text of a block.
 *
 * @param props.markdown - the words
 * @param props.language - the guide's language
 * @param props.look - the size
 * @param props.phrases - what to mark; nothing without it
 * @returns the text
 */
export function GuideWords({ markdown, language, look, phrases }: GuideWordsProps) {
  return (
    <CmsMarkdown
      markdown={markdown}
      language={language}
      textClass={`min-w-0 wrap-anywhere ${wordStyles[look]}`}
      phrases={phrases}
      drawMark={drawMark}
    />
  );
}

/**
 * The notes to the marks, numbered as the marks are.
 *
 * @param props.notes - the notes, in order
 * @param props.language - the guide's language
 * @returns the list
 */
export function NumberedNotes({ notes, language }: { notes: readonly string[]; language: string }) {
  return (
    <ol className="m-0 flex list-none flex-col gap-4 p-0">
      {notes.map((note, index) => (
        <li key={`${index}-${note}`} className="flex items-start gap-3">
          <span className="flex h-6 items-center">
            <NoteNumber number={index + 1} />
          </span>
          <GuideWords markdown={note} language={language} look="plain" />
        </li>
      ))}
    </ol>
  );
}

/**
 * ChapterFootnoteList: the chapter's notes, listed under the text (BOOKS-D05b; board
 * B15-ReaderFootnotes, approved "as drawn").
 *
 * Board values (B15, the kit's `.fnlist`, NEWLOOK-5b): 32 px under the text a line, then "Notes"
 * in the 20 px Literata heading and the notes in order, 12 px apart, each row the number and the
 * note in Inter 15/24, with a raspberry Back link (named "Back to the text, note 1") that goes to
 * the number in the text and puts focus on it. A row the reader came to from its address is tinted (:target). It
 * shows only when the chapter has notes. This is the way to every note for anyone who doesn't open
 * the numbers one by one, and the place a tablet or phone reader can read them all at once.
 * The numbers come from footnotesIn() (src/lib/chapter-footnotes.ts), which counts the notes in
 * the same order as the text's numbers (lib/numberFootnotes.ts).
 * Who uses it: ChapterText. What it calls: footnotesIn.
 */
import type { MouseEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { footnotesIn } from '@/lib/chapter-footnotes';

import { footnoteReferenceId } from '../lib/numberFootnotes';
import { languageAttributes } from '@/lib/text-direction';

/** What the list needs. */
export interface ChapterFootnoteListProps {
  /** The chapter as stored. */
  markdown: string;
  /** The story's language, for the notes' words (WCAG 3.1.2). */
  language: string;
  /** The same id start as the text's numbers. */
  idPrefix: string;
}

/**
 * Goes back to a note's number: scrolls it into view and moves focus to it, which following the
 * address alone doesn't do for a button.
 *
 * @param event - the Back link's click
 * @param referenceId - the number's element id
 */
function goBackToNumber(event: MouseEvent<HTMLAnchorElement>, referenceId: string) {
  const marker = document.getElementById(referenceId);
  if (marker === null) return;
  event.preventDefault();
  marker.scrollIntoView({ block: 'center' });
  marker.focus({ preventScroll: true });
}

/**
 * Renders the list, or nothing while the chapter has no notes.
 *
 * @returns the Notes section
 */
export function ChapterFootnoteList({ markdown, language, idPrefix }: ChapterFootnoteListProps) {
  const { t } = useTranslation('reading');
  const notes = footnotesIn(markdown);
  if (notes.length === 0) return null;
  const headingId = `${idPrefix}-notes-heading`;
  return (
    <section aria-labelledby={headingId} className="mt-8 border-t border-border pt-5">
      <h2
        id={headingId}
        className="m-0 mb-3 font-heading type-subheading font-semibold text-ink-heading"
      >
        {t('footnote.notesHeading')}
      </h2>
      <ol className="m-0 flex list-none flex-col gap-3 p-0">
        {notes.map((note, index) => {
          const number = index + 1;
          const referenceId = footnoteReferenceId(idPrefix, number);
          return (
            <li
              key={number}
              id={`${idPrefix}-footnote-${number}`}
              className="tmc-footnote-row grid grid-cols-[24px_minmax(0,1fr)_auto] items-start gap-2"
            >
              <span className="type-body text-ink">{number}</span>
              <span {...languageAttributes(language)} className="type-body break-words text-ink">
                {note}
              </span>
              <a
                href={`#${referenceId}`}
                aria-label={t('footnote.backLabel', { number })}
                onClick={(event) => goBackToNumber(event, referenceId)}
                className="inline-flex min-h-6 items-center type-meta font-semibold whitespace-nowrap text-link underline underline-offset-2"
              >
                {t('footnote.back')}
              </a>
            </li>
          );
        })}
      </ol>
    </section>
  );
}

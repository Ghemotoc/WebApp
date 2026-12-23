/**
 * ThreeWaysBlock: the Write page's signature section (bundle LANDING-FIX-1b): one paragraph shown
 * three ways side by side, as a note in a notes app, in our editor and published, with a reader's
 * note on the line they marked. It shows a writer the whole road from the phone's notes to chapter
 * one in a single glance.
 *
 * Redrawn in S1-E11-93 (Anna's drawing of 23 Dec 2026): a numbered circle and a name over each
 * sheet, and three sheets told apart by their tint alone, with no lines around or inside them
 * (Robert, 23 Dec 2026, 13:03 UTC).
 * Every word comes from the CMS (CLAUDE.md rule 4) but the editor's "Saved", which is interface
 * text. The sheets are drawings of our own screens, so nothing in them is a control.
 * Who shows it: SignatureBlockView. What it calls: wordsOf, splitHighlight and splitMeta.
 */
import type { ReactNode } from 'react';

import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';
import { splitHighlight, splitMeta } from '../lib/signatureLines';
import { useLandingPageTranslation } from '../registerLandingPageTranslations';

/** What the block and each of its sheets need. */
interface ThreeWaysProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** The story's own words on a sheet. */
const passageClass = 'm-0 font-story type-reading text-on-card';

/**
 * One step: its number and name over a tinted sheet, whose first line is small, one part at each
 * end ("Notes" and "23:14").
 *
 * @returns the list item
 */
function Way({
  place,
  label,
  tint,
  meta,
  children,
}: {
  place: number;
  label: string;
  /** The sheet's background class. */
  tint: string;
  meta: readonly [string, string];
  children: ReactNode;
}) {
  return (
    <li className="flex min-w-0 flex-col gap-5">
      <h3 className="m-0 flex items-center gap-3 type-subheading text-ink-heading">
        {/* The list already says the number, so the circle is only drawn. */}
        <span
          aria-hidden="true"
          className="grid size-11 shrink-0 place-items-center rounded-full bg-chip-on text-chip-on-text"
        >
          {place}
        </span>
        {label}
      </h3>
      <div
        className={`flex flex-1 flex-col gap-3 rounded-card p-5 text-on-card sm:p-6 lg:min-h-[280px] ${tint}`}
      >
        <p className="m-0 flex max-w-none justify-between gap-3 type-meta text-on-card">
          <span>{meta[0]}</span>
          <span>{meta[1]}</span>
        </p>
        {children}
      </div>
    </li>
  );
}

/**
 * The published chapter: the reader's marked words and their note.
 *
 * @returns the passage and the note
 */
function PublishedWords({ block, language }: ThreeWaysProps) {
  const parts = splitHighlight(
    wordsOf(block, language, 'passage'),
    wordsOf(block, language, 'highlight'),
  );
  const noteBy = wordsOf(block, language, 'note_by');
  const note = wordsOf(block, language, 'note');
  return (
    <>
      <p className={passageClass}>
        {parts.before}
        {parts.marked !== '' && <mark className="bg-card-yellow text-on-card">{parts.marked}</mark>}
        {parts.after}
      </p>
      {note !== '' && (
        // The wrapper takes the room left over, so the note sits at the foot of the sheet.
        <div className="flex grow items-end">
          <p className="m-0 w-fit rounded-card rounded-bl-tail bg-paper px-5 py-3 type-body text-ink-heading">
            {noteBy !== '' && (
              <b className="block type-meta font-semibold text-ink-heading">{noteBy} </b>
            )}
            {note}
          </p>
        </div>
      )}
    </>
  );
}

/**
 * Renders the block: the heading and line, then the three ways, side by side from 1024 px.
 *
 * @returns the section
 */
export function ThreeWaysBlock({ block, language }: ThreeWaysProps) {
  const { t } = useLandingPageTranslation();
  const body = wordsOf(block, language, 'body');
  const passage = wordsOf(block, language, 'passage');
  // "The Salt Mine Choir · Chapter 1": the editor's sheet shows the chapter, the last one both.
  const published = splitMeta(wordsOf(block, language, 'published_title'));
  return (
    <section className="flex flex-col gap-10">
      <div className="flex flex-col gap-4">
        <h2 className="m-0 type-h2 text-balance text-ink-heading sm:type-title lg:type-display">
          {wordsOf(block, language, 'heading')}
        </h2>
        {body !== '' && <p className="m-0 type-lead text-ink">{body}</p>}
      </div>
      {/* The three steps in order, a list so screen readers say "1 of 3". */}
      <ol className="m-0 grid list-none gap-8 p-0 lg:grid-cols-3">
        <Way
          place={1}
          label={wordsOf(block, language, 'notes_label')}
          tint="bg-surface"
          meta={splitMeta(wordsOf(block, language, 'notes_meta'))}
        >
          <p className="m-0 type-long">{passage}</p>
        </Way>
        <Way
          place={2}
          label={wordsOf(block, language, 'editor_label')}
          tint="bg-card-sky"
          meta={[published[1], t('threeWays.saved')]}
        >
          <p className="m-0 type-card-title">{wordsOf(block, language, 'editor_title')}</p>
          <p className={passageClass}>{passage}</p>
        </Way>
        <Way
          place={3}
          label={wordsOf(block, language, 'published_label')}
          tint="bg-card-pink"
          meta={published}
        >
          <PublishedWords block={block} language={language} />
        </Way>
      </ol>
    </section>
  );
}

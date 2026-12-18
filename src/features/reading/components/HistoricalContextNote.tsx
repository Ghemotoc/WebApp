/**
 * HistoricalContextNote: the note a classic published as a historical document opens with in the
 * reader (story HISTDOC-1, board B25; Robert, 18 Dec 2026, 07:02 UTC: "we also add another blurb
 * before they start reading" and "on every page, on a side, we put a message about this").
 *
 * On the first chapter it is the full context note above the chapter's title (B25 frame 2). On
 * every other chapter, below 1280 px, where the reader has no left rail for HistoricalSideNote,
 * it is the short side note in the same place, so no chapter goes without it (B25 frame 3 draws
 * the rail only; a builder's reading for narrower screens, noted in the pull request).
 * The words come from the historicalDocument locale files (historicalGate.*), which staff can edit in
 * Staff › Website › Interface text without a release (S1-E11-18): one fixed text per interface
 * language, never written per book and never in the blurb.
 * Who shows it: ChapterReading (RowText), lazily, only for a historical document.
 * What it calls next: nothing; "Why we publish it" links to Terms of use section 16.
 */
import { Link } from 'react-router';

import { useHistoricalTranslation } from '../registerHistoricalTranslations';

import { HISTORICAL_TERMS_ADDRESS } from './HistoricalGateParts';

/**
 * Renders the note.
 *
 * @param props.isFirstChapter - true on the first chapter readers can open: the full note shows
 * @returns the note
 */
export function HistoricalContextNote(props: { isFirstChapter: boolean }) {
  const { t } = useHistoricalTranslation();
  // Step 1: the full note opens the first chapter at every width; elsewhere the short note shows
  // only where there is no left rail (under 1280 px, `xl:hidden`).
  const where = props.isFirstChapter ? '' : 'xl:hidden';
  const body = props.isFirstChapter ? t('historicalGate.noteBody') : t('historicalGate.side');
  return (
    <aside
      role="note"
      aria-label={t('historicalGate.noteTitle')}
      data-testid="historical-context-note"
      className={`box-surface mb-8 flex flex-col gap-2 rounded-card border border-border p-4 ${where}`}
    >
      <b className="type-label font-semibold text-ink-heading">{t('historicalGate.noteTitle')}</b>
      <p className="m-0 type-body text-ink">{body}</p>
      <p className="m-0 type-meta">
        <Link to={HISTORICAL_TERMS_ADDRESS} className="text-link underline">
          {t('historicalGate.whyWePublish')}
        </Link>
      </p>
    </aside>
  );
}

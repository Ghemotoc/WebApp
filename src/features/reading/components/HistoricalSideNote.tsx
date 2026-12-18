/**
 * HistoricalSideNote: the short note in the reader's left rail on every chapter of a classic
 * published as a historical document (story HISTDOC-1, board B25 frame 3; Robert, 18 Dec 2026,
 * 07:02 UTC: "on every page, on a side, we put a message about this").
 *
 * It takes the left advert's place (the right rail keeps its advert) and stays in view as the
 * page scrolls: the `.tmc-reader-rail--left` classes in styles/index.css draw it from 1280 px,
 * sticky under the chapter bar. Under 1280 px HistoricalContextNote shows the same words above
 * the text instead. Words from the historicalDocument locale files (historicalGate.*), editable by staff.
 * Who shows it: ChapterReading (ReaderRow), lazily, only for a historical document.
 * What it calls next: nothing; "Why we publish it" links to Terms of use section 16.
 */
import { Link } from 'react-router';

import { useHistoricalTranslation } from '../registerHistoricalTranslations';

import { HISTORICAL_TERMS_ADDRESS } from './HistoricalGateParts';

/**
 * Renders the side note.
 *
 * @returns the note in the left rail
 */
export function HistoricalSideNote() {
  const { t } = useHistoricalTranslation();
  return (
    <aside
      role="note"
      aria-label={t('historicalGate.noteTitle')}
      data-testid="historical-side-note"
      className="tmc-reader-rail tmc-reader-rail--left"
    >
      <div className="box-surface flex flex-col gap-2 rounded-card border border-border p-3">
        <b className="type-meta font-semibold text-ink-heading">{t('historicalGate.noteTitle')}</b>
        <p className="m-0 type-meta text-ink">{t('historicalGate.side')}</p>
        <p className="m-0 type-meta">
          <Link to={HISTORICAL_TERMS_ADDRESS} className="text-link underline">
            {t('historicalGate.whyWePublish')}
          </Link>
        </p>
      </div>
    </aside>
  );
}

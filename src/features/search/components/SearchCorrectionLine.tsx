/**
 * SearchCorrectionLine: what the Stories tab says about a misspelt search (SEARCH-2a).
 *
 * Board A08c, when the typed search found nothing: a box "Showing results for salt mine choir."
 * with "Search for slat mine choir instead" under it, which keeps the words as typed. Board A08b,
 * when the typed search found stories: one line "Did you mean dragons?" above them, a link to the
 * corrected search.
 * Who uses it: SearchStoriesTab. What it calls: nothing; the links only change the address.
 */
import { Trans } from 'react-i18next';
import { Link } from 'react-router';

import { useSearchTranslation } from '../registerSearchTranslations';
import type { SearchCorrection } from '../lib/searchFilters';

/** What the page knows about the correction. */
export interface SearchCorrectionInfo {
  kind: SearchCorrection;
  /** What the reader typed. */
  typed: string;
  /** The corrected search. */
  suggestion: string;
  /** The address of the search with the words as typed (for "replace"). */
  typedAddress: string;
  /** The address of the corrected search (for "offer"). */
  suggestionAddress: string;
}

/** The link look of the board's `.lk` and `.sqdym a`: the link colour, underlined 3 px below. */
// The locale texts mark the link with <go>, never <link>: the translation parser reads <link> as
// the empty HTML element of that name and leaves the words outside it (an empty, nameless link).
const linkClass = 'text-link underline underline-offset-[3px]';

/**
 * Renders the box or the line.
 *
 * @param props.correction - the correction, or null for none
 * @returns the box, the line, or nothing
 */
export function SearchCorrectionLine({ correction }: { correction: SearchCorrectionInfo | null }) {
  const { t } = useSearchTranslation();
  if (correction === null) return null;
  if (correction.kind === 'offer') {
    return (
      <p className="m-0 type-body text-ink">
        <Trans
          t={t}
          i18nKey="correction.didYouMean"
          values={{ suggestion: correction.suggestion }}
          components={{ go: <Link to={correction.suggestionAddress} className={linkClass} /> }}
        />
      </p>
    );
  }
  return (
    <div className="grid gap-1 rounded-card border border-border bg-surface p-4">
      <p className="m-0 type-body text-ink">
        <Trans
          t={t}
          i18nKey="correction.showing"
          values={{ suggestion: correction.suggestion }}
          components={{ strong: <b className="font-semibold" /> }}
        />
      </p>
      <p className="m-0 type-meta text-ink-muted">
        <Trans
          t={t}
          i18nKey="correction.searchInstead"
          values={{ typed: correction.typed }}
          components={{ go: <Link to={correction.typedAddress} className={linkClass} /> }}
        />
      </p>
    </div>
  );
}

/**
 * AtlasDownloadScope: "What" in "Download the Atlas" (story PREMIUM-3, board E43): This book, or
 * the Whole series with every book in order. It shows only when the story is in a series.
 * Each is a bordered card with a tick at the right (AtlasChoiceCard, NEWLOOK-8b).
 * Who uses it: AtlasDownloadForm. What it calls: AtlasChoiceCard.
 */
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasChoiceCard } from './AtlasChoiceCard';

/** What the choice needs. */
interface AtlasDownloadScopeProps {
  bookTitle: string;
  seriesName: string;
  /** How many books the series holds: two say "both books" (board E43). */
  bookCount: number;
  wholeSeries: boolean;
  onChange: (wholeSeries: boolean) => void;
}

/**
 * Renders the two radio buttons.
 *
 * @returns the group, labelled "What"
 */
export function AtlasDownloadScope({
  bookTitle,
  seriesName,
  bookCount,
  wholeSeries,
  onChange,
}: AtlasDownloadScopeProps) {
  const { t } = useAtlasTranslation();
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-3 border-0 p-0">
      <legend className="mb-2 type-label font-semibold text-ink-heading">
        {t('download.what')}
      </legend>
      <AtlasChoiceCard
        id="atlas-download-this-book"
        name="atlas-download-scope"
        label={t('download.thisBook')}
        note={t('download.thisBookNote', { title: bookTitle })}
        isChosen={!wholeSeries}
        onChoose={() => onChange(false)}
      />
      <AtlasChoiceCard
        id="atlas-download-whole-series"
        name="atlas-download-scope"
        label={t('download.wholeSeries')}
        note={t(bookCount === 2 ? 'download.wholeSeriesNoteTwo' : 'download.wholeSeriesNote', {
          name: seriesName,
        })}
        isChosen={wholeSeries}
        onChoose={() => onChange(true)}
      />
    </fieldset>
  );
}

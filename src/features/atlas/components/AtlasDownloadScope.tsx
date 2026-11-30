/**
 * AtlasDownloadScope: "What" in "Download the Atlas" (story PREMIUM-3, board E43): This book, or
 * the Whole series with every book in order. It shows only when the story is in a series.
 * Who uses it: AtlasDownloadForm. What it calls: AtlasDownloadChoiceRow.
 */
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasDownloadChoiceRow } from './AtlasDownloadChoiceRow';

/** What the choice needs. */
interface AtlasDownloadScopeProps {
  bookTitle: string;
  seriesName: string;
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
  wholeSeries,
  onChange,
}: AtlasDownloadScopeProps) {
  const { t } = useAtlasTranslation();
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-3 border-0 p-0">
      <legend className="mb-2 type-label font-semibold text-ink-heading">
        {t('download.what')}
      </legend>
      <AtlasDownloadChoiceRow
        id="atlas-download-this-book"
        type="radio"
        name="atlas-download-scope"
        label={t('download.thisBook')}
        note={t('download.thisBookNote', { title: bookTitle })}
        isChosen={!wholeSeries}
        onChange={() => onChange(false)}
      />
      <AtlasDownloadChoiceRow
        id="atlas-download-whole-series"
        type="radio"
        name="atlas-download-scope"
        label={t('download.wholeSeries')}
        note={t('download.wholeSeriesNote', { name: seriesName })}
        isChosen={wholeSeries}
        onChange={() => onChange(true)}
      />
    </fieldset>
  );
}

/**
 * MakeSeriesDialog: "Make a series" over the Atlas list (story PREMIUM-2a, board E39): a 640 px
 * dialog in the middle of the screen with Close ×; Escape closes it too.
 * Who uses it: AtlasHomePage, from its "Make a series" button. What it calls: Sheet and
 * MakeSeriesForm, given the first suggestion from old plans (series_suggestions()).
 */
import { Sheet } from '@/components/ui/Sheet';

import { useMySeries } from '../hooks/useSeries';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { MakeSeriesForm } from './MakeSeriesForm';

/**
 * Renders the dialog; nothing shows while it is closed.
 *
 * @param props.isOpen - whether it shows
 * @param props.onClose - closes it
 * @returns the dialog
 */
export function MakeSeriesDialog({ isOpen, onClose }: { isOpen: boolean; onClose: () => void }) {
  const { t } = useAtlasTranslation();
  const { suggestions } = useMySeries();
  return (
    <Sheet isOpen={isOpen} onClose={onClose} title={t('series.make')} placement="centre" isWide>
      {/* Mounted only once the suggestions are known, so the form starts from the right one. */}
      {isOpen && suggestions !== undefined && (
        <MakeSeriesForm suggestion={suggestions[0]} onCancel={onClose} />
      )}
    </Sheet>
  );
}

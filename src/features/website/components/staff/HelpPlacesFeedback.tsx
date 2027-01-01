/**
 * HelpPlacesFeedback: says whether a page's group or the note was saved (S1-E20-04). It is a live
 * region, so a screen reader hears it too.
 * Who shows it: HelpGroupField and HelpNotePicker. What it calls: Notice.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';

import type { HelpPlacesState } from '../../hooks/useHelpPlaces';

/**
 * Renders the message of one kind of change.
 *
 * @param props.places - the state that useHelpPlaces gives
 * @param props.kind - which change this place is about
 * @returns the live region, empty when there is nothing to say
 */
export function HelpPlacesFeedback({
  places,
  kind,
}: {
  places: HelpPlacesState;
  kind: 'group' | 'note';
}) {
  const { t } = useTranslation('websiteAdmin');
  return (
    <div aria-live="polite">
      {(places.failed === kind || places.loadFailed) && (
        <Notice tone="error">{t('help.places.failed')}</Notice>
      )}
      {places.saved === kind && (
        <p className="m-0 type-body text-(--success-text)">{t(`help.places.${kind}.saved`)}</p>
      )}
    </div>
  );
}

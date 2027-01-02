/**
 * WaitingLinkPictures: on Today, how many old link pictures are not deleted yet after 30 minutes
 * (story S1-E10-45; Nora, SAFETY, 1 Jan 2027).
 *
 * Why: a link picture can show a cover, so it has to go when that cover is hidden or removed. The
 * site deletes it by itself and tries again every two minutes; a person only hears about it when
 * that doesn't work. The line gives the number only, never a file, a story or a picture.
 * The database refuses staff without the safeguarding permission, and then nothing shows.
 * Who shows it: StaffHomePage. What it calls: useWaitingLinkPictures.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';

import { useWaitingLinkPictures } from '../hooks/useWaitingLinkPictures';
import { registerModerationTranslations } from '../registerModerationTranslations';

/**
 * Renders the line.
 *
 * @returns the warning, an error when the number can't be read, or null while nothing waits
 */
export function WaitingLinkPictures() {
  const { t, i18n } = useTranslation('moderation');
  registerModerationTranslations(i18n);
  const { count, failure } = useWaitingLinkPictures();
  // Today asks for every staff member; a refusal means that this one has no such permission.
  if (failure !== null && failure !== 'not_allowed') {
    return <Notice tone="error">{t('waitingLinkPictures.failed')}</Notice>;
  }
  if (count === 0) return null;
  return <Notice tone="warning">{t('waitingLinkPictures.waiting', { count })}</Notice>;
}

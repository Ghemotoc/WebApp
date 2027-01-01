/**
 * ImportDoneNotice: "12 chapters saved as drafts." on the story's Chapters page, right after an
 * import (story S1-E3-31).
 *
 * Who shows it: ManageChaptersPage. What it reads: the router's state (importedState.ts).
 */
import { useLocation } from 'react-router';

import { Notice } from '@/components/ui/Notice';

import { importedCountFrom } from '../lib/importedState';
import { useImportTranslation } from '../registerManuscriptImportTranslations';

/**
 * Renders the notice.
 *
 * @returns the notice, or nothing for a writer who came another way
 */
export function ImportDoneNotice() {
  const { t } = useImportTranslation();
  const count = importedCountFrom(useLocation().state);
  if (count === 0) return null;
  return <Notice tone="success">{t('counted.done', { count })}</Notice>;
}

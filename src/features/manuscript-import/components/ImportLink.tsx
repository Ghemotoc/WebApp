/**
 * ImportLink: "Import" beside "New chapter" on a story's Chapters page (story S1-E3-31, board D03i).
 *
 * Who shows it: ManageChaptersPage. Where it leads: ImportManuscriptPage.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { useImportTranslation } from '../registerManuscriptImportTranslations';

/**
 * Renders the quiet button.
 *
 * @param props.storySlug - the story's address
 * @returns the link
 */
export function ImportLink({ storySlug }: { storySlug: string }) {
  const { t } = useImportTranslation();
  return (
    <Link to={`/write/s/${storySlug}/import`} className={buttonClassName({ variant: 'secondary' })}>
      <ActionIcon name="import" size={20} />
      {t('chapters.importButton')}
    </Link>
  );
}

/**
 * PageSearchSaveButton: the Save button under one language's search words on Staff › Website ›
 * Search and sharing (bundle SEO-META-1b).
 *
 * Save waits only for a change: there is nothing to save before one (design books item 9).
 * Who shows it: PageSearchWordsForm. What it calls: onSave.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';

/** What the button needs. */
interface PageSearchSaveButtonProps {
  /** The language's name in the interface language ("English"). */
  languageName: string;
  isBusy: boolean;
  isUnchanged: boolean;
  onSave: () => void;
}

/**
 * Renders the button in its row.
 *
 * @returns a row with Save
 */
export function PageSearchSaveButton({
  languageName,
  isBusy,
  isUnchanged,
  onSave,
}: PageSearchSaveButtonProps) {
  const { t } = useTranslation('websiteAdmin');
  return (
    <div className="flex flex-wrap items-center gap-3">
      <Button
        type="button"
        variant="primary"
        isLoading={isBusy}
        disabled={isBusy || isUnchanged}
        onClick={onSave}
      >
        {t('pageSearch.save', { language: languageName })}
      </Button>
    </div>
  );
}

/**
 * AtlasDownloadButton: "Download" in the Story Atlas top bar (story PREMIUM-3; board E43). It
 * opens "Download the Atlas". A quiet button on every Atlas page since NEWLOOK-8a (boards E21 to
 * E34 draw it in every bar), so a page's own main button stays its one main button.
 * Who uses it: AtlasTopBar. What it calls: AtlasDownloadDialog.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';

import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasDownloadDialog } from './AtlasDownloadDialog';

/**
 * Renders the button and its dialog.
 *
 * @param props.storySlug - the story whose Atlas is open
 * @returns the button, and the dialog while it is open
 */
export function AtlasDownloadButton({ storySlug }: { storySlug: string }) {
  const { t } = useAtlasTranslation();
  const [isOpen, setIsOpen] = useState(false);
  return (
    <>
      <Button variant="secondary" onClick={() => setIsOpen(true)}>
        <ActionIcon name="download" />
        {t('download.open')}
      </Button>
      <AtlasDownloadDialog storySlug={storySlug} isOpen={isOpen} onClose={() => setIsOpen(false)} />
    </>
  );
}

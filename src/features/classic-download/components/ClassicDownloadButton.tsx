/**
 * ClassicDownloadButton: the quiet "Download" button on a classic's page (story S1-E5-31, boards
 * B29 and B29b).
 *
 * It shows only when the database says yes for this book and this reader. Otherwise nothing shows
 * at all: no greyed-out button, no gap and no line about it (Laura, 26 Dec 2026). A visitor sees it
 * too. The dialog arrives with the first press, so the page itself stays as light as before.
 * Who shows it: StoryHeroActions, for classics only. What it calls: useClassicDownload, then
 * ClassicDownloadDialog.
 */
import { lazy, Suspense, useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import type { StoryPageData } from '@/features/reading/api/storyPage';

import { useClassicDownload } from '../hooks/useClassicDownload';
import { useClassicDownloadTranslation } from '../registerClassicDownloadTranslations';

const ClassicDownloadDialog = lazy(() => import('./ClassicDownloadDialog'));

/**
 * Renders the button, and its dialog once it was pressed.
 *
 * @param props.story - the story page's data
 * @returns the button, or nothing
 */
export default function ClassicDownloadButton({ story }: { story: StoryPageData }) {
  const { t } = useClassicDownloadTranslation();
  const facts = useClassicDownload(story);
  const [hasOpened, setHasOpened] = useState(false);
  const [isOpen, setIsOpen] = useState(false);
  if (facts === null) return null;

  /** Opens the dialog; the first press also loads it. */
  function open() {
    setHasOpened(true);
    setIsOpen(true);
  }

  return (
    <>
      <Button variant="secondary" className="w-full" aria-haspopup="dialog" onClick={open}>
        <ActionIcon name="download" size={20} />
        {t('button')}
      </Button>
      {hasOpened && (
        <Suspense fallback={null}>
          <ClassicDownloadDialog
            story={story}
            facts={facts}
            isOpen={isOpen}
            onClose={() => setIsOpen(false)}
          />
        </Suspense>
      )}
    </>
  );
}

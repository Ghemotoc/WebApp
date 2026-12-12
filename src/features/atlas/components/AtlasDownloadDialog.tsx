/**
 * AtlasDownloadDialog: "Download the Atlas" over At a glance (story PREMIUM-3; board E43): a
 * dialog in the middle of the screen with Close ×; Escape closes it too. Once premium closes, a
 * free writer sees the Premium note in it instead of the form (board E44).
 * Who uses it: AtlasDownloadButton. What it calls: Sheet, usePremium('atlas_pdf'), useMySeries
 * (is the story in a series?), useMyStories (its title), AtlasDownloadForm and PremiumNote.
 */
import { Sheet } from '@/components/ui/Sheet';
import { PremiumNote } from '@/features/premium/components/PremiumNote';
import { usePremium } from '@/features/premium/hooks/usePremium';
import { useMyStories } from '@/features/writing/hooks/useMyStories';

import { useMySeries } from '../hooks/useSeries';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasDownloadForm } from './AtlasDownloadForm';

/** What the dialog needs. */
interface AtlasDownloadDialogProps {
  storySlug: string;
  isOpen: boolean;
  onClose: () => void;
}

/**
 * The story's title and its series, once the series answer is in.
 *
 * @param storySlug - the story whose Atlas is open
 * @returns bookTitle, seriesName (null for a story in no series), seriesBookCount and isKnown
 */
function useDownloadSubject(storySlug: string) {
  const { series } = useMySeries();
  const { stories } = useMyStories();
  const story = stories.find((candidate) => candidate.slug === storySlug);
  const storySeries = series?.find((oneSeries) =>
    oneSeries.books.some((book) => book.slug === storySlug),
  );
  return {
    bookTitle: story?.title ?? '',
    seriesName: storySeries?.name ?? null,
    seriesBookCount: storySeries?.books.length ?? 0,
    isKnown: series !== undefined,
  };
}

/**
 * Renders the dialog; nothing shows while it is closed.
 *
 * @returns the dialog
 */
export function AtlasDownloadDialog({ storySlug, isOpen, onClose }: AtlasDownloadDialogProps) {
  const { t } = useAtlasTranslation();
  const premium = usePremium('atlas_pdf');
  const subject = useDownloadSubject(storySlug);
  // The form mounts once both answers are in, so "Whole series" starts chosen for a series.
  const isReady = isOpen && premium.isKnown && subject.isKnown;
  return (
    <Sheet isOpen={isOpen} onClose={onClose} title={t('download.title')} placement="centre" isWide>
      {isReady && !premium.canUse && <PremiumNote sentence={t('download.premiumNote')} />}
      {isReady && premium.canUse && (
        <AtlasDownloadForm
          storySlug={storySlug}
          bookTitle={subject.bookTitle}
          seriesName={subject.seriesName}
          seriesBookCount={subject.seriesBookCount}
          isOpenToAll={premium.openToAll}
          onCancel={onClose}
        />
      )}
    </Sheet>
  );
}

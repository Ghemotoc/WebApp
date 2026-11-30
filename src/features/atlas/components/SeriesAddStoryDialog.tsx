/**
 * SeriesAddStoryDialog: "Add a story" on the series Atlas (story PREMIUM-2a, board E40). It lists
 * the writer's stories that are in no series yet; Add puts one at the end of the series. Once
 * premium closes, a free writer pressing Add sees the Premium note under the list (board E44).
 * (Choosing what the book brings, board E41, comes with PREMIUM-2c.)
 * Who uses it: SeriesAtlasPage. What it calls: Sheet, useMySeries and useMyStories for the stories
 * that are free, and the page's addStory().
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { Sheet } from '@/components/ui/Sheet';
import { PremiumNote } from '@/features/premium/components/PremiumNote';
import { useMyStories } from '@/features/writing/hooks/useMyStories';

import { refusalHintOf } from '../api/checkedAnswer';
import { useMySeries } from '../hooks/useSeries';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { SeriesBookCover } from './SeriesBookCover';

/** What the dialog needs. */
interface SeriesAddStoryDialogProps {
  isOpen: boolean;
  onClose: () => void;
  /** Adds the story; throws AtlasChangeError when the database refuses. */
  addStory: (storyId: string) => Promise<void>;
}

/** The stories in no series yet, and the result of the last Add. */
function FreeStories({ addStory, onClose }: Omit<SeriesAddStoryDialogProps, 'isOpen'>) {
  const { t } = useAtlasTranslation();
  const { stories } = useMyStories();
  const { series } = useMySeries();
  const [refusal, setRefusal] = useState<'none' | 'premium' | 'other'>('none');
  const taken = new Set(
    (series ?? []).flatMap((oneSeries) => oneSeries.books.map((book) => book.storyId)),
  );
  const free = stories.filter((story) => story.deletedAt === null && !taken.has(story.id));

  /** Adds one story and closes, or says why not. */
  async function add(storyId: string) {
    setRefusal('none');
    try {
      await addStory(storyId);
      onClose();
    } catch (error: unknown) {
      setRefusal(refusalHintOf(error) === 'premium' ? 'premium' : 'other');
    }
  }

  if (free.length === 0)
    return <p className="m-0 type-body text-ink-muted">{t('series.add.none')}</p>;
  return (
    <div className="flex flex-col gap-3">
      <p className="m-0 type-meta">{t('series.add.lead')}</p>
      <ul className="m-0 flex list-none flex-col gap-2 p-0">
        {free.map((story) => (
          <li key={story.id} className="flex min-w-0 items-center gap-3">
            <SeriesBookCover story={story} className="w-10 shrink-0" />
            <span className="min-w-0 flex-1 type-body font-semibold break-words text-ink-heading">
              {story.title}
            </span>
            <Button variant="secondary" onClick={() => void add(story.id)}>
              {t('series.add.add')}
            </Button>
          </li>
        ))}
      </ul>
      <div aria-live="polite">
        {refusal === 'premium' && <PremiumNote sentence={t('series.premiumNote')} />}
        {refusal === 'other' && <Notice tone="error">{t('series.changeFailed')}</Notice>}
      </div>
    </div>
  );
}

/**
 * Renders the dialog; nothing shows while it is closed.
 *
 * @returns the dialog
 */
export function SeriesAddStoryDialog({ isOpen, onClose, addStory }: SeriesAddStoryDialogProps) {
  const { t } = useAtlasTranslation();
  return (
    <Sheet isOpen={isOpen} onClose={onClose} title={t('series.atlas.addStory')} placement="centre">
      {isOpen && <FreeStories addStory={addStory} onClose={onClose} />}
    </Sheet>
  );
}

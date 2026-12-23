/**
 * AdultClosedNote: the note over a private 18+ story by a writer under 18 (ADULT-18b, story
 * S1-E10-17; Robert, 22 Dec 2026, 23:36 UTC: "Only over-18s can access it").
 *
 * It says that only the writer sees the story and how to share it again. The full reasons, with the
 * button to appeal, are the statement on Reports and decisions (close_adult_work_of()).
 * Who uses it: StorySettingsPage. What it calls: useRatingsIMayGive() for the writer's age limit.
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';

import type { MyStory } from '../api/stories';
import { useRatingsIMayGive } from '../hooks/useRatingsIMayGive';

/**
 * Renders the note.
 *
 * @param story - the story whose settings are open
 * @returns the note, or nothing for any other story, or while the writer's age isn't known
 */
export function AdultClosedNote({ story }: { story: Pick<MyStory, 'rating' | 'visibility'> }) {
  const { t } = useTranslation('writing');
  const { limit } = useRatingsIMayGive();
  if (limit === null || story.rating !== '18_plus' || story.visibility !== 'private') return null;
  return (
    <div className="mb-8">
      <Notice tone="warning">
        {t('labels.adultClosed')} {t('labels.adultNeeds18')}
      </Notice>
    </div>
  );
}

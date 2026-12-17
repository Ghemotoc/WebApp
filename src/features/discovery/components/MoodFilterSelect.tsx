/**
 * MoodFilterSelect: the Mood drop-down inside "Filter and sort" on a See all, category, tag or
 * genre page (MOODS-2; Robert, 17 Dec 2026, proposal 3 of the genres and tags doc: readers look
 * for a feeling, "sad poems", as often as for a genre).
 *
 * It lists only the moods that stories this reader may see carry (story_list_moods()), so no
 * choice leads to an empty page. "Any mood" turns the filter off. The choice goes into the
 * address (?mood=), like every filter.
 * Who uses it: StoryListFilters. What it calls: hooks/useStoryListMoods.ts.
 */
import { useTranslation } from 'react-i18next';

import { Select } from '@/components/ui/Select';
import { moodName } from '@/features/writing/api/moods';

import type { ListRequest } from '../api/storyLists';
import { useStoryListMoods } from '../hooks/useStoryListMoods';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** The value the drop-down uses for "Any mood". */
const anyMood = '';

/** What the drop-down needs. */
export interface MoodFilterSelectProps {
  request: ListRequest;
  onChange: (request: ListRequest) => void;
  /** The list is read only once the panel opens, so a page that isn't filtered doesn't pay. */
  isPanelOpen: boolean;
}

/**
 * Renders the drop-down, or nothing while no story carries a mood yet.
 *
 * @returns the drop-down
 */
export function MoodFilterSelect({ request, onChange, isPanelOpen }: MoodFilterSelectProps) {
  const { t } = useDiscoveryTranslation();
  const { i18n } = useTranslation();
  const moods = useStoryListMoods(isPanelOpen || request.moodSlug != null);
  const chosen = request.moodSlug ?? anyMood;
  // Step 1: one choice per mood in use, in the list's order.
  const options = [
    { value: anyMood, label: t('seeAll.anyMood') },
    ...moods.map((mood) => ({ value: mood.slug, label: moodName(mood, i18n.language) })),
  ];
  // Step 2: a mood from the address that no visible story carries now stays chosen, so the
  // drop-down never claims "Any mood" while the list is still filtered.
  if (chosen !== anyMood && !moods.some((mood) => mood.slug === chosen)) {
    options.push({ value: chosen, label: chosen });
  }
  if (options.length === 1) return null;
  return (
    <Select
      id="story-list-mood"
      label={t('seeAll.mood')}
      isLabelVisible
      options={options}
      value={chosen}
      onChange={(value) => onChange({ ...request, moodSlug: value === anyMood ? null : value })}
    />
  );
}

/**
 * SearchMoodFilter: the Mood drop-down of the search's filters (story S1-E5-16, SEARCH-MOOD;
 * approved by Robert, 23 Dec 2026), so a reader finds a story for the feeling they want.
 *
 * It offers the twelve moods a writer can tick (MOODS-1), not only the ones in use as Discover
 * does (MoodFilterSelect): reading the moods in use goes through every story the reader may see,
 * and search must stay as fast as it was. The twelve come from one small table, kept for an hour,
 * and the results never wait for them. A mood that no found story has leads to the page's
 * "No stories match …" with Clear filters.
 * Twelve radio buttons would push the other groups off the screen, so this one is a drop-down.
 * The choice goes into the address (?mood=), like every filter; browse_stories() does the
 * filtering (mood_slug, MOODS-2), so the count and the pages stay right.
 * Who uses it: SearchFilterFields. What it calls: useMoods() (the moods table) and Select; the
 * parent applies the new request.
 */
import { useId } from 'react';
import { useTranslation } from 'react-i18next';

import { Select } from '@/components/ui/Select';
import type { ListRequest } from '@/features/discovery/api/storyLists';
import { moodName } from '@/features/writing/api/moods';
import { useMoods } from '@/features/writing/hooks/useMoods';

import { useSearchTranslation } from '../registerSearchTranslations';

/** The value the drop-down uses for "Any mood". */
const anyMood = '';

/** What the drop-down needs. */
export interface SearchMoodFilterProps {
  request: ListRequest;
  onChange: (next: ListRequest) => void;
}

/**
 * Renders the Mood drop-down, or nothing when the moods can't be read and none is picked.
 *
 * @param props.request - the search list with its filters
 * @param props.onChange - applies a new set of filters
 * @returns the drop-down, in a group closed by a line like the radio groups around it
 */
export function SearchMoodFilter({ request, onChange }: SearchMoodFilterProps) {
  const { t } = useSearchTranslation();
  const { i18n } = useTranslation();
  // The filters can be on the page twice (the column and the open sheet), so the id is made here.
  const id = useId();
  const { moods, loadFailed } = useMoods();
  const chosen = request.moodSlug ?? anyMood;
  // Step 1: "Any mood", then the moods in the list's order.
  const options = [
    { value: anyMood, label: t('filters.anyMood') },
    ...moods.map((mood) => ({ value: mood.slug, label: moodName(mood, i18n.language) })),
  ];
  // Step 2: a mood from the address stays the choice even when the list doesn't hold it (still
  // loading, or an old link), so the drop-down never says "Any mood" over a filtered list.
  if (chosen !== anyMood && !moods.some((mood) => mood.slug === chosen)) {
    options.push({ value: chosen, label: chosen });
  }
  // Step 3: with no mood to pick, a drop-down holding only "Any mood" would do nothing.
  if (loadFailed && options.length === 1) return null;
  return (
    <div className="border-b border-border pb-4">
      <Select
        id={id}
        label={t('filters.mood')}
        isLabelAbove
        options={options}
        value={chosen}
        onChange={(slug) => onChange({ ...request, moodSlug: slug === anyMood ? null : slug })}
      />
    </div>
  );
}

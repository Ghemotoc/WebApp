/**
 * SearchRangeFilters: the Rating and Length filters of the search results (user story 1.8,
 * board A08-SearchResults), under Sort, Status and Language.
 *
 * Rating keeps one rating (or any), and Everyone finds the stories saved as all_ages and as
 * 13_plus together (S1-E3-15; api/storyLists.ts asks for both); Length keeps stories under 10 readable chapters or with 10
 * or more (or any). The database does the filtering (browse_stories(), story_rating and
 * story_length), so the count and the pages stay right. A rating above the reader's age never
 * shows whatever is picked (CLAUDE.md rule 18), which the hint under Rating says.
 * Who uses it: SearchFilterFields.
 * What it calls: FilterRadios; the parent applies the new request.
 */
import { useTranslation } from 'react-i18next';

import { FactTip } from '@/components/ui/FactTip';
import { storyLengths } from '@/features/discovery/api/storyLists';
import type { ListRequest } from '@/features/discovery/api/storyLists';
import { isForEveryone, ratingChoices } from '@/schemas/storyRatings';

import { useSearchTranslation } from '../registerSearchTranslations';

import { FilterRadios } from './FilterRadios';

/** The value both groups use for "no filter". */
const anyValue = 'any';

/** What the two groups need. */
export interface SearchRangeFiltersProps {
  request: ListRequest;
  onChange: (next: ListRequest) => void;
}

/**
 * Renders the Rating and Length groups.
 *
 * @param props.request - the search list with its filters
 * @param props.onChange - applies a new set of filters
 * @returns the two fieldsets
 */
export function SearchRangeFilters({ request, onChange }: SearchRangeFiltersProps) {
  const { t } = useSearchTranslation();
  const { t: tWriting } = useTranslation('writing');
  // An old address with the 13_plus filter shows Everyone, which finds the same stories.
  const wanted = request.storyRating ?? null;
  const shownRating = wanted !== null && isForEveryone(wanted) ? 'all_ages' : (wanted ?? anyValue);
  return (
    <>
      <FilterRadios
        legend={t('filters.rating')}
        choices={[
          { value: anyValue, label: t('filters.anyRating') },
          ...ratingChoices.map((rating) => ({
            value: rating,
            label: tWriting(`rating.${rating}`),
          })),
        ]}
        value={shownRating}
        onChoose={(picked) => {
          // Only a known rating becomes a filter; "Any rating" clears it.
          const storyRating = ratingChoices.find((rating) => rating === picked) ?? null;
          onChange({ ...request, storyRating });
        }}
      />
      {/* "Hidden by age" with the rule in the i (canvas Version 41, board A08). */}
      <FactTip
        className="text-ink-muted"
        fact={t('filters.ratingHiddenFact')}
        text={t('filters.ratingHint')}
        buttonLabel={t('filters.ratingHiddenTipLabel')}
      />
      <FilterRadios
        legend={t('filters.length')}
        choices={[
          { value: anyValue, label: t('filters.anyLength') },
          ...storyLengths.map((length) => ({
            value: length,
            label: t(`filters.lengths.${length}`),
          })),
        ]}
        value={request.storyLength ?? anyValue}
        onChoose={(picked) => {
          const storyLength = storyLengths.find((length) => length === picked) ?? null;
          onChange({ ...request, storyLength });
        }}
      />
    </>
  );
}

/**
 * SearchFilterFields: the filters and the sort for the stories a search found (user story 1.8,
 * board A08-SearchResults): Sort by, Mood (a drop-down, S1-E5-16), Status, Language, Rating and
 * Length, then Clear filters.
 *
 * Each choice applies at once (board A08: "the filters apply at once"), by rewriting the address
 * in place.
 * Who uses it: SearchStoriesTab, in the left column from 1024 px and in a sheet below.
 * What it calls: FilterRadios, SearchMoodFilter, SearchLanguageFilter (only the languages stories are written in,
 * S1-E3-01) and SearchRangeFilters; the parent applies the new request.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import type { ListRequest } from '@/features/discovery/api/storyLists';

import { filtersOn, searchSorts, sortInUse, withoutFilters } from '../lib/searchFilters';
import { useSearchTranslation } from '../registerSearchTranslations';

import { FilterRadios } from './FilterRadios';
import { SearchLanguageFilter } from './SearchLanguageFilter';
import { SearchMoodFilter } from './SearchMoodFilter';
import { SearchRangeFilters } from './SearchRangeFilters';

/** What the fields need. */
export interface SearchFilterFieldsProps {
  request: ListRequest;
  onChange: (next: ListRequest) => void;
  /** True once the stories have answered; the language list is read only then (S1-E5-41). */
  haveStoriesAnswered: boolean;
}

/** The value a radio group uses for "no filter". */
const both = 'both';

/**
 * Renders the six groups and Clear filters.
 *
 * @param props.request - the search list with its filters
 * @param props.onChange - applies a new set of filters
 * @param props.haveStoriesAnswered - whether the language list may be read
 * @returns the fields
 */
export function SearchFilterFields({
  request,
  onChange,
  haveStoriesAnswered,
}: SearchFilterFieldsProps) {
  const { t } = useSearchTranslation();
  const { t: tWriting } = useTranslation('writing');
  return (
    <div className="flex flex-col gap-6">
      <FilterRadios
        legend={t('filters.sortBy')}
        choices={searchSorts.map((sort) => ({ value: sort, label: t(`filters.sort.${sort}`) }))}
        value={sortInUse(request)}
        onChoose={(sort) => {
          const sortOrder = searchSorts.find((choice) => choice === sort) ?? null;
          onChange({ ...request, sortOrder });
        }}
      />
      <SearchMoodFilter request={request} onChange={onChange} />
      <FilterRadios
        legend={t('filters.status')}
        choices={[
          { value: 'ongoing', label: tWriting('status.ongoing') },
          { value: 'completed', label: tWriting('status.completed') },
          { value: both, label: t('filters.both') },
        ]}
        value={request.completion ?? both}
        onChoose={(status) => {
          const completion = status === 'ongoing' || status === 'completed' ? status : null;
          onChange({ ...request, completion });
        }}
      />
      <SearchLanguageFilter request={request} onChange={onChange} isReady={haveStoriesAnswered} />
      <SearchRangeFilters request={request} onChange={onChange} />
      {filtersOn(request) > 0 && (
        <Button
          variant="text"
          className="self-center"
          onClick={() => onChange(withoutFilters(request))}
        >
          {t('filters.clear')}
        </Button>
      )}
    </div>
  );
}

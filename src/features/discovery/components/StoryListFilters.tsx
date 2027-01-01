/**
 * StoryListFilters: the filters on a See all, category or tag page (story S1-E5-09; board 3.10;
 * user story 1.5, board A05-ReadList).
 *
 * On the page there is one quiet "Filter and sort" button and a short line saying what is in use
 * ("Ongoing and completed · Sorted by: Popular"). The button opens one panel, as on a shop (user
 * story 1.5, which replaces the G7c choice of keeping the filters on the page): the sort first,
 * then Ongoing, Completed or Both, the language, "Popular in" on the Popular list, the genre
 * (S1-E3-01: only genres in use, GenreFilterSelect), the mood (MOODS-2: only moods in use,
 * MoodFilterSelect), the category chips, then "Ratings up to",
 * Length and "Leave out" (StoryListReaderChoices, the follow-up of user story 1.5). A filter the
 * page already is (the category on a category page, the status on Completed) isn't offered.
 * Every change applies at once and goes into the address, so the filtered list can be shared
 * (S1-E5-09, fourth criterion); Done closes the panel.
 * Who uses it: StoryListPage. What it calls: Sheet, useStoryCategories (the categories),
 * useLanguagesWrittenIn (only the languages stories are written in, S1-E3-01) and
 * StoryListReaderChoices.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { ChoiceChips, type ChoiceOption } from '@/components/ui/ChoiceChips';
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { Select } from '@/components/ui/Select';
import { Sheet } from '@/components/ui/Sheet';
import { useStoryCategories } from '@/features/writing/hooks/useStoryCategories';
import { isForEveryone } from '@/schemas/storyRatings';
import { everyLanguage, followsReadingLanguages } from '@/lib/storyListQuestion';

import { type CompletionStatus, type ListRequest, type SortOrder } from '../api/storyLists';
import { useLanguagesWrittenIn } from '../hooks/useLanguagesWrittenIn';
import { categoryAccent } from '../lib/categoryAccents';
import { sortChoicesFor } from '../lib/listAddresses';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

import { GenreFilterSelect } from './GenreFilterSelect';
import { MoodFilterSelect } from './MoodFilterSelect';
import { PopularInSelect } from './PopularInSelect';
import { StoryListReaderChoices } from './StoryListReaderChoices';

/** What the filters need. */
export interface StoryListFiltersProps {
  request: ListRequest;
  /** The sort in use: the address's, the one kept for this tab, or the list's own. */
  sortOrder: SortOrder;
  /** Called with the request after one filter changed. */
  onChange: (request: ListRequest) => void;
}

/** The value the chips, the segments and the drop-down use for "Any". */
const anyValue = '';

/**
 * The category chips, with the board's coloured dot.
 *
 * @returns "Any category" and one chip per category
 */
function useCategoryOptions(): ChoiceOption[] {
  const { t } = useDiscoveryTranslation();
  const { categories } = useStoryCategories();
  return [
    { value: anyValue, label: t('seeAll.anyCategory') },
    ...categories.map((category) => ({
      value: category.slug,
      label: t(`categories.${category.slug}`, { ns: 'writing' }),
      // The tone's text colour, 7:1 on white (categoryAccents.ts).
      dotColour: `var(--pill-${categoryAccent(category.slug)}-text)`,
    })),
  ];
}

/**
 * Ongoing, Completed or Both, as a segmented control (boards DiscoverTag and DiscoverAll).
 *
 * @returns the control
 */
function StatusSegments({ request, onChange }: Omit<StoryListFiltersProps, 'sortOrder'>) {
  const { t } = useDiscoveryTranslation();
  const options = [
    { value: 'ongoing', label: t('seeAll.ongoing') },
    { value: 'completed', label: t('seeAll.completed') },
    { value: anyValue, label: t('seeAll.anyStatus') },
  ];
  return (
    <SegmentedControl
      legend={t('seeAll.status')}
      isLegendVisible={false}
      name="story-list-status"
      options={options}
      value={request.completion ?? anyValue}
      onChange={(value) =>
        onChange({
          ...request,
          completion: value === anyValue ? null : (value as CompletionStatus),
        })
      }
    />
  );
}

/**
 * The language drop-down: only the languages at least one story this reader may see is written
 * in (S1-E3-01; Robert, 26 Nov 2026), plus the one in the address, so a shared link still shows
 * its filter. A list of codes ("sv,en", the reading languages) is not one choice. On the lists
 * that follow the languages someone reads (MARKETS-2c), the first choice is "Languages I read"
 * and "Every language" turns the filter off.
 *
 * @returns the drop-down
 */
function LanguageSelect({ request, onChange }: Omit<StoryListFiltersProps, 'sortOrder'>) {
  const { t } = useDiscoveryTranslation();
  const chosen = request.languageCode;
  const isOneLanguage = chosen !== null && chosen !== everyLanguage && !chosen.includes(',');
  const { languages } = useLanguagesWrittenIn(isOneLanguage ? [chosen] : []);
  const firstOptions = followsReadingLanguages(request.kind)
    ? [
        { value: anyValue, label: t('seeAll.readingLanguages') },
        { value: everyLanguage, label: t('seeAll.everyLanguage') },
      ]
    : [{ value: anyValue, label: t('seeAll.anyLanguage') }];
  const languageOptions = [
    ...firstOptions,
    ...languages.map(({ code, label }) => ({ value: code, label })),
  ];
  return (
    <Select
      id="story-list-language"
      label={t('seeAll.language')}
      isLabelVisible
      options={languageOptions}
      value={request.languageCode ?? anyValue}
      onChange={(value) =>
        onChange({ ...request, languageCode: value === anyValue ? null : value })
      }
    />
  );
}

/**
 * The "Sort by" drop-down, with the sorts this kind of list offers.
 *
 * @returns the drop-down
 */
function SortSelect({ request, sortOrder, onChange }: StoryListFiltersProps) {
  const { t } = useDiscoveryTranslation();
  const sortOptions = sortChoicesFor(request.kind).map((order) => ({
    value: order,
    label: t(`sort.${order}`),
  }));
  return (
    <Select
      id="story-list-sort"
      label={t('seeAll.sortBy')}
      isLabelVisible
      options={sortOptions}
      value={sortOrder}
      onChange={(value) => onChange({ ...request, sortOrder: value as SortOrder })}
    />
  );
}

/**
 * The fields inside the panel, top to bottom: sort, status, language, "Popular in", genre,
 * category, "Ratings up to", Length and "Leave out".
 *
 * @returns the group of filters
 */
function FilterFields({
  request,
  sortOrder,
  onChange,
  isPanelOpen,
}: StoryListFiltersProps & { isPanelOpen: boolean }) {
  const { t } = useDiscoveryTranslation();
  const categoryOptions = useCategoryOptions();
  return (
    <div role="group" aria-label={t('seeAll.filtersLabel')} className="flex flex-col gap-6">
      <SortSelect request={request} sortOrder={sortOrder} onChange={onChange} />
      {request.kind !== 'completed' && <StatusSegments request={request} onChange={onChange} />}
      <LanguageSelect request={request} onChange={onChange} />
      {/* MARKETS-2d: Popular can be ranked by one country. */}
      {request.kind === 'popular' && (
        <PopularInSelect
          id="story-list-popular-in"
          value={request.popularIn ?? ''}
          onChange={(value) => onChange({ ...request, popularIn: value })}
        />
      )}
      <GenreFilterSelect request={request} onChange={onChange} isPanelOpen={isPanelOpen} />
      <MoodFilterSelect request={request} onChange={onChange} isPanelOpen={isPanelOpen} />
      {request.kind !== 'category' && categoryOptions.length > 1 && (
        <ChoiceChips
          label={t('seeAll.category')}
          isLabelVisible
          options={categoryOptions}
          value={request.categorySlug ?? anyValue}
          onChange={(value) =>
            onChange({ ...request, categorySlug: value === anyValue ? null : value })
          }
        />
      )}
      <StoryListReaderChoices request={request} onChange={onChange} />
    </div>
  );
}

/**
 * The parts of the summary line for "Ratings up to", Length and "Leave out", only those in use
 * (user story 1.5): "Up to Young Adult", "Under 10 chapters", "Leaving out 2 labels".
 *
 * @returns the parts, possibly none
 */
function useReaderChoiceParts(request: ListRequest): string[] {
  const { t } = useDiscoveryTranslation();
  const { t: tWriting } = useTranslation('writing');
  const parts: string[] = [];
  if (request.highestRating != null) {
    // Nothing sits below Everyone, so that cap needs no "Up to" (S1-E3-15).
    const rating = tWriting(`rating.${request.highestRating}`);
    parts.push(isForEveryone(request.highestRating) ? rating : t('seeAll.upToRating', { rating }));
  }
  if (request.storyLength != null) parts.push(t(`seeAll.lengths.${request.storyLength}`));
  const leftOutCount = request.leftOutLabels?.length ?? 0;
  if (leftOutCount > 0) parts.push(t('seeAll.leavingOut', { count: leftOutCount }));
  return parts;
}

/**
 * The short line beside the button: the status in use, the sort ("Ongoing and completed ·
 * Sorted by: Popular", board A05), then any rating cap, length or labels left out.
 *
 * @returns the line's text
 */
function useFilterSummary({ request, sortOrder }: Omit<StoryListFiltersProps, 'onChange'>) {
  const { t } = useDiscoveryTranslation();
  const choiceParts = useReaderChoiceParts(request);
  const parts: string[] = [];
  // Step 1: the status, unless the list is Completed already.
  if (request.kind !== 'completed') {
    parts.push(
      request.completion === null ? t('seeAll.bothStatuses') : t(`seeAll.${request.completion}`),
    );
  }
  // Step 2: the sort, always.
  parts.push(t('seeAll.sortedBy', { sort: t(`sort.${sortOrder}`) }));
  // Step 3: the rating cap, length and labels left out, when set.
  parts.push(...choiceParts);
  return parts.join(' · ');
}

/**
 * Renders the button, the line saying what is in use, and the panel.
 *
 * @returns the filter bar
 */
export function StoryListFilters({ request, sortOrder, onChange }: StoryListFiltersProps) {
  const { t } = useDiscoveryTranslation();
  const [isOpen, setIsOpen] = useState(false);
  const summary = useFilterSummary({ request, sortOrder });
  return (
    <div className="flex flex-wrap items-center gap-4">
      {/* Board A05 (NEWLOOK-4b): the quiet button with a funnel, 16 px from the line. */}
      <Button variant="secondary" aria-haspopup="dialog" onClick={() => setIsOpen(true)}>
        <ActionIcon name="filter" size={20} />
        {t('seeAll.filterAndSort')}
      </Button>
      <p className="m-0 type-meta text-ink-muted">{summary}</p>
      <Sheet isOpen={isOpen} onClose={() => setIsOpen(false)} title={t('seeAll.filterAndSort')}>
        <FilterFields
          request={request}
          sortOrder={sortOrder}
          onChange={onChange}
          isPanelOpen={isOpen}
        />
        <ButtonRow>
          <Button onClick={() => setIsOpen(false)}>{t('seeAll.done')}</Button>
        </ButtonRow>
      </Sheet>
    </div>
  );
}

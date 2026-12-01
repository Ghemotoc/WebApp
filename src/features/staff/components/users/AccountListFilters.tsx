/**
 * AccountListFilters: the Members list's one "Filter and sort" button and its panel, and the Per
 * page drop-down beside it, in Staff › Users (S1-E11-02 follow-up, Robert, 26 Nov 2026, 20:17 UTC;
 * on the staff list pattern since S1-E11-47: "Filter and sort: country, age group, status,
 * joined, last seen").
 *
 * The panel holds Status, Country, Age group, Joined, Last seen and Sort. Status lists every
 * account state account_state() knows, active, suspended and banned first; "Any status" (the
 * default) leaves deleted accounts out, and "Deleted" finds them, so nothing is lost. Joined and
 * Last seen offer the last 7, 30, 90 or 365 days. Age is the age group only, never a year of birth
 * (architecture 1.8.3, least privilege). Per page stays outside the panel: it changes how much is
 * shown, not which accounts. Each drop-down is only as wide as its longest option (DoD).
 * Who shows it: AccountList. It holds no state: it shows the choices it is given and passes
 * changes up to useAccountList, which keeps them in the page address.
 */
import { useTranslation } from 'react-i18next';

import { Select } from '@/components/ui/Select';
import { countryName } from '@/features/discovery/lib/countryNames';
import { Constants } from '@/lib/database.types';
import { countryCodes } from '@/lib/country-codes';

import {
  accountListDayRanges,
  accountListPageSizes,
  accountListSorts,
  accountStatusFilters,
  type AccountListPageSize,
} from '../../api/accountList';
import { useAccountWords } from '../../hooks/useAccountWords';
import { activeAccountFilterCount, type AccountListChoices } from '../../lib/accountListParams';
import { FilterPanel } from '../list/FilterPanel';

/** What the filters need. */
interface AccountListFiltersProps {
  choices: AccountListChoices;
  onChange: (changed: Partial<AccountListChoices>) => void;
  onPageSizeChange: (pageSize: AccountListPageSize) => void;
}

/** The drop-down value that stands for "no filter" (any status, every country, any time). */
const anyValue = '';

/**
 * The options of each drop-down, in the page's language.
 *
 * @returns status, country, age group, range and sort options
 */
function useFilterOptions() {
  const { t, i18n } = useTranslation('staff');
  const words = useAccountWords();
  // Step 1: countries sorted by their name in the page's language, so "România" is easy to find.
  const countries = countryCodes
    .map((code) => ({ value: code, label: countryName(code, i18n.language) }))
    .sort((first, second) => first.label.localeCompare(second.label, i18n.language));
  // Step 2: the day ranges, shared by Joined and Last seen.
  const ranges = accountListDayRanges.map((days) => ({
    value: String(days),
    label: t('users.list.withinDays', { count: days }),
  }));
  return {
    status: [
      { value: anyValue, label: t('users.list.anyStatus') },
      ...accountStatusFilters.map((offered) => ({ value: offered, label: words.status(offered) })),
    ],
    country: [{ value: anyValue, label: t('users.list.anyCountry') }, ...countries],
    ageBand: [
      { value: anyValue, label: t('users.list.anyAgeGroup') },
      ...Constants.public.Enums.age_band.map((band) => ({
        value: band,
        label: words.ageBand(band),
      })),
    ],
    range: [{ value: anyValue, label: t('users.list.anyTime') }, ...ranges],
    sort: accountListSorts.map((sort) => ({ value: sort, label: t(`users.list.sorts.${sort}`) })),
  };
}

/**
 * Finds a chosen value in a list of offered ones.
 *
 * @param offered - what the drop-down offers
 * @param value - what was picked
 * @returns the offered value, or null for "any"
 */
function pick<Value extends string | number>(offered: readonly Value[], value: string) {
  return offered.find((candidate) => String(candidate) === value) ?? null;
}

/**
 * The drop-downs inside the panel.
 *
 * @returns the six drop-downs
 */
function PanelFields({ choices, onChange }: Omit<AccountListFiltersProps, 'onPageSizeChange'>) {
  const { t } = useTranslation('staff');
  const options = useFilterOptions();
  const fieldProps = { isLabelVisible: true } as const;
  return (
    <>
      <Select
        id="users-list-status"
        label={t('users.list.statusLabel')}
        options={options.status}
        value={choices.status ?? anyValue}
        onChange={(value) => onChange({ status: pick(accountStatusFilters, value) })}
        {...fieldProps}
      />
      <Select
        id="users-list-country"
        label={t('users.list.columns.country')}
        options={options.country}
        value={choices.country ?? anyValue}
        onChange={(value) => onChange({ country: pick(countryCodes, value) })}
        {...fieldProps}
      />
      <Select
        id="users-list-age"
        label={t('users.list.columns.ageGroup')}
        options={options.ageBand}
        value={choices.ageBand ?? anyValue}
        onChange={(value) => onChange({ ageBand: pick(Constants.public.Enums.age_band, value) })}
        {...fieldProps}
      />
      <Select
        id="users-list-joined"
        label={t('users.list.columns.joined')}
        options={options.range}
        value={choices.joinedWithinDays === null ? anyValue : String(choices.joinedWithinDays)}
        onChange={(value) => onChange({ joinedWithinDays: pick(accountListDayRanges, value) })}
        {...fieldProps}
      />
      <Select
        id="users-list-seen"
        label={t('users.list.lastSeenLabel')}
        options={options.range}
        value={choices.seenWithinDays === null ? anyValue : String(choices.seenWithinDays)}
        onChange={(value) => onChange({ seenWithinDays: pick(accountListDayRanges, value) })}
        {...fieldProps}
      />
      <Select
        id="users-list-sort"
        label={t('users.list.sortLabel')}
        options={options.sort}
        value={choices.sort}
        onChange={(value) => onChange({ sort: pick(accountListSorts, value) ?? 'newest' })}
        {...fieldProps}
      />
    </>
  );
}

/**
 * Renders the Filter and sort button with its panel, and Per page.
 *
 * @returns the filter row
 */
export function AccountListFilters({
  choices,
  onChange,
  onPageSizeChange,
}: AccountListFiltersProps) {
  const { t } = useTranslation('staff');
  const pageSizeOptions = accountListPageSizes.map((size) => ({
    value: String(size),
    label: String(size),
  }));
  return (
    <div className="flex flex-col gap-3">
      {/* Step 1: one button, one panel; the button says how many filters are on. */}
      <FilterPanel
        label={t('users.list.filterButton')}
        activeCount={activeAccountFilterCount(choices)}
      >
        <PanelFields choices={choices} onChange={onChange} />
      </FilterPanel>
      {/* Step 2: a page size only from the list on offer. */}
      <div>
        <Select
          id="users-list-per-page"
          label={t('users.list.perPageLabel')}
          isLabelVisible
          options={pageSizeOptions}
          value={String(choices.pageSize)}
          onChange={(value) =>
            onPageSizeChange(pick(accountListPageSizes, value) ?? accountListPageSizes[0])
          }
        />
      </div>
    </div>
  );
}

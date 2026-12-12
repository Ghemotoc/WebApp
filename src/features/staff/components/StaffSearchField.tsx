/**
 * StaffSearchField: Find anything's search field with its hidden label and its hint (story
 * S1-E11-43, criteria 1 and 3).
 *
 * Who uses it: StaffSearchDialog, which puts the focus here when it opens.
 * How it works: a search form; pressing Enter submits it, and the dialog opens an exact code
 * straight away (onSubmit). The hint says what can be searched, linked with aria-describedby.
 * What it calls: nothing but its two callbacks.
 */
import type { FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

/** What the field needs. */
interface StaffSearchFieldProps {
  query: string;
  onChange: (query: string) => void;
  onSubmit: () => void;
}

/**
 * Renders the field.
 *
 * @param props.query - the words in the field
 * @param props.onChange - called with the new words on every key
 * @param props.onSubmit - called on Enter
 * @returns the search form
 */
export function StaffSearchField({ query, onChange, onSubmit }: StaffSearchFieldProps) {
  const { t } = useTranslation('staff');

  /** Enter: the dialog decides what opens; the page never reloads. */
  function submit(event: FormEvent) {
    event.preventDefault();
    onSubmit();
  }

  return (
    <form role="search" onSubmit={submit}>
      <label htmlFor="staff-search-field" className="sr-only">
        {t('search.label')}
      </label>
      <input
        id="staff-search-field"
        type="search"
        value={query}
        onChange={(event) => onChange(event.target.value)}
        aria-describedby="staff-search-hint"
        autoComplete="off"
        className="h-11 w-full rounded-field border border-(--control-border) bg-(--field) px-3 type-subheading text-ink"
      />
      <p id="staff-search-hint" className="m-0 mt-2 type-meta text-ink-muted">
        {t('search.hint')}
      </p>
    </form>
  );
}

/**
 * StaffSearchDialog: Find anything, one search box for every kind of staff record (story
 * S1-E11-43, STAFF-1; staff redesign approved by Robert, 27 Nov 2026; the staff canvas Search
 * board).
 *
 * Who uses it: StaffSearchButton, which opens it from the top bar or with Ctrl K (Cmd K on a Mac).
 * How it works:
 *   - A native modal dialog with the focus in the search field; Escape closes it and the focus
 *     goes back where it was (criterion 1).
 *   - From 2 characters the results come in groups, at most 5 each, only for areas the person's
 *     role can open: the server decides (criterion 2). Empty, it lists Recent (S1-E11-42).
 *   - Enter opens an exact code straight away (R-2318, a user ID, a ticket number; criterion 3).
 *   - A status line tells screen readers how many results came, or that nothing matched.
 * What it calls: useStaffSearch, staffSearchGroups.ts, StaffSearchField, StaffSearchResults.
 */
import { useCallback, useEffect, useRef, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { useNavigate } from 'react-router';

import { Button } from '@/components/ui/Button';

import { staffRecordHref } from '../api/staffSearch';
import {
  FEWEST_SEARCH_CHARACTERS,
  useStaffSearch,
  type StaffSearchState,
} from '../hooks/useStaffSearch';
import {
  exactMatchHref,
  groupStaffSearchResults,
  type NamedStaffPage,
  type StaffSearchItem,
} from '../lib/staffSearchGroups';

import { StaffSearchField } from './StaffSearchField';
import { StaffSearchResults } from './StaffSearchResults';

/** What the dialog needs. */
interface StaffSearchDialogProps {
  isOpen: boolean;
  onClose: () => void;
  /** The menu's pages the person may open, named, for the Pages group. */
  pages: NamedStaffPage[];
}

/**
 * The recent records as lines, leaving out any kind this screen can't open.
 *
 * @param search - the search state, holding the recent records
 * @returns the lines, newest first
 */
function recentItems(search: StaffSearchState): StaffSearchItem[] {
  return search.recent.flatMap((record) => {
    const href = staffRecordHref(record.kind, record.record_id);
    if (href === null) return [];
    const key = `${record.kind}:${record.record_id}`;
    return [{ key, href, label: record.label, detail: record.detail, isExact: false }];
  });
}

/**
 * The status line's words: searching, how many came, nothing found, or the failure.
 *
 * @param search - the search state
 * @param count - how many lines show
 * @param t - the "staff" translator
 * @returns the words, or '' while the box holds too little to search
 */
function statusWords(
  search: StaffSearchState,
  count: number,
  t: (key: string, options?: Record<string, unknown>) => string,
): string {
  if (search.hasFailed) return t('search.failed');
  if (search.searchedFor.length < FEWEST_SEARCH_CHARACTERS) return '';
  if (search.isSearching) return t('search.searching');
  if (count === 0) return t('search.nothing', { query: search.searchedFor });
  return t('search.found', { count });
}

/**
 * Opens and closes a native modal dialog with isOpen, calling onOpening just before it shows and
 * putting the focus in its field.
 *
 * @param isOpen - whether the dialog should show
 * @param onOpening - empties the field before it shows
 * @returns the ref to put on the <dialog>
 */
function useModalDialog(isOpen: boolean, onOpening: () => void) {
  const dialogRef = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (isOpen && !dialog.open) {
      onOpening();
      dialog.showModal();
      dialog.querySelector('input')?.focus();
    }
    if (!isOpen && dialog.open) dialog.close();
  }, [isOpen, onOpening]);
  return dialogRef;
}

/**
 * The groups to show: Recent while the field is empty, else the grouped results.
 *
 * @param isEmpty - whether the field is empty
 * @param search - the search state
 * @param pages - the menu's pages the person may open, named
 * @returns the groups with lines
 */
function shownGroups(isEmpty: boolean, search: StaffSearchState, pages: NamedStaffPage[]) {
  if (!isEmpty) return groupStaffSearchResults(pages, search.searchedFor, search.records);
  const recent = recentItems(search);
  return recent.length === 0 ? [] : [{ name: 'recent' as const, items: recent }];
}

/**
 * Renders the dialog.
 *
 * @returns the dialog element (closed unless isOpen)
 */
export function StaffSearchDialog({ isOpen, onClose, pages }: StaffSearchDialogProps) {
  const { t } = useTranslation('staff');
  const navigate = useNavigate();
  const [query, setQuery] = useState('');
  const search = useStaffSearch(query, isOpen);
  // Step 1: the native dialog follows isOpen, the field empty and focused each time.
  const emptyField = useCallback(() => setQuery(''), []);
  const dialogRef = useModalDialog(isOpen, emptyField);
  // Step 2: the lines to show and how many.
  const isEmpty = query.trim() === '';
  const shown = shownGroups(isEmpty, search, pages);
  const count = shown.reduce((total, group) => total + group.items.length, 0);

  /** Enter opens an exact code straight away (criterion 3); otherwise nothing happens. */
  function openExactCode() {
    const href = exactMatchHref(groupStaffSearchResults(pages, search.searchedFor, search.records));
    if (href === null) return;
    onClose();
    void navigate(href);
  }

  return (
    <dialog
      ref={dialogRef}
      aria-labelledby="staff-search-title"
      onCancel={onClose}
      onClose={(event) => {
        // The browser sends "close" a moment after Escape. When Ctrl K has opened the dialog again
        // by then, that late message is about the time before, so it must not close it.
        if (!event.currentTarget.open) onClose();
      }}
      className="m-auto mt-24 w-[min(760px,calc(100vw-32px))] overflow-hidden rounded-dialog border border-(--line-dialog) bg-(--surface-dialog) p-0 text-ink shadow-dialog backdrop:bg-ink/35"
    >
      {/* Board S08 (NEWLOOK-14): no visible title; the field fills the top row, then the results,
          then a footer with the keys and what the search shows. */}
      <h2 id="staff-search-title" className="sr-only">
        {t('search.title')}
      </h2>
      <div className="flex items-start gap-3 border-b border-border px-5 py-3">
        <div className="min-w-0 flex-1">
          <StaffSearchField query={query} onChange={setQuery} onSubmit={openExactCode} />
        </div>
        <Button variant="secondary" size="small" onClick={onClose}>
          {t('search.close')}
        </Button>
      </div>
      <div className="flex flex-col gap-2 px-3 pt-2 pb-3">
        {/* Step 3: the count or "nothing found", read out as it changes. */}
        <p role="status" className="m-0 px-3 pt-2 type-meta text-ink-muted empty:hidden">
          {statusWords(search, count, t)}
        </p>
        {isEmpty && count === 0 && (
          <p className="m-0 px-3 py-2 type-body text-ink-muted">{t('search.recentEmpty')}</p>
        )}
        <div className="max-h-[50vh] overflow-y-auto">
          <StaffSearchResults groups={shown} onOpen={onClose} />
        </div>
      </div>
      <p className="m-0 max-w-none border-t border-border bg-surface px-5 py-3 type-meta text-ink-muted">
        {t('search.footer')}
      </p>
    </dialog>
  );
}

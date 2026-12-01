/**
 * useOpenRecord: which row of a staff list is open in the side panel (story S1-E11-45, "Lists
 * open a row on the side").
 *
 * The open record's ID lives in the address (`?open=<id>`), next to the list's search and
 * filters, so a link to the list with a record open can be shared, and Back from the record's
 * full page returns to the same list with the same row open.
 * Who calls it: a staff list page (StaffStoriesPage first; every list moves onto it in
 * S1-E11-55). What it calls: React Router's useSearchParams.
 */
import { useSearchParams } from 'react-router';

/** The address key that holds the open record's ID. */
export const openRecordParam = 'open';

/**
 * The DOM id of a row's way in (its title link), so closing the side panel can put the focus
 * back on the row it came from.
 *
 * @param kind - the list's record kind, such as "story"
 * @param id - the record's ID
 * @returns the element id
 */
export function recordRowId(kind: string, id: string): string {
  return `staff-${kind}-row-${id}`;
}

/**
 * Puts the focus back on a row's way in once the panel has closed and the page has drawn again.
 *
 * @param kind - the list's record kind
 * @param id - the record that was open
 */
export function focusRecordRow(kind: string, id: string): void {
  window.requestAnimationFrame(() => document.getElementById(recordRowId(kind, id))?.focus());
}

/**
 * Follows the open record.
 *
 * @returns openId (null when the panel is closed), openRecord(id) and closeRecord()
 */
export function useOpenRecord() {
  const [searchParams, setSearchParams] = useSearchParams();

  /**
   * Changes only the open record, keeping every other part of the address (search, filters,
   * page). It replaces the history entry, so Back leaves the list instead of stepping through
   * every row that was opened.
   *
   * @param id - the record to open, or null to close the panel
   */
  function setOpenId(id: string | null) {
    setSearchParams(
      (current) => {
        const next = new URLSearchParams(current);
        if (id === null) next.delete(openRecordParam);
        else next.set(openRecordParam, id);
        return next;
      },
      { replace: true },
    );
  }

  return {
    openId: searchParams.get(openRecordParam),
    openRecord: (id: string) => setOpenId(id),
    closeRecord: () => setOpenId(null),
  };
}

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
 * The mark on a row's way in (its title link), so closing the side panel can put the focus back on
 * the row it came from. A mark and not an element id, because a list draws each row twice (the
 * wide table and the narrow cards, one of them hidden) and the same account can show both in the
 * search results and in the full list (S1-E11-47).
 *
 * @param kind - the list's record kind, such as "story" or "account"
 * @param id - the record's ID
 * @returns the props to spread on the row's link
 */
export function recordRowMark(kind: string, id: string): { 'data-record-row': string } {
  return { 'data-record-row': `${kind}:${id}` };
}

/**
 * Puts the focus back on a row's way in once the panel has closed and the page has drawn again:
 * the first marked link that is drawn on screen now.
 *
 * @param kind - the list's record kind
 * @param id - the record that was open
 */
export function focusRecordRow(kind: string, id: string): void {
  window.requestAnimationFrame(() => {
    const mark = recordRowMark(kind, id)['data-record-row'];
    const links = document.querySelectorAll<HTMLElement>(`[data-record-row="${CSS.escape(mark)}"]`);
    // A hidden copy (display: none) has no boxes on screen; the visible one has.
    const visibleLink = Array.from(links).find((link) => link.getClientRects().length > 0);
    visibleLink?.focus();
  });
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

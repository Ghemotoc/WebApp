/**
 * savedViews: the one rule that says which view tab is on (story S1-E11-54).
 *
 * Who calls it: components/list/SavedViewTabs.tsx. What it calls: nothing.
 */
import type { SavedView } from '../api/staffPreferences';

/**
 * Whether a view's filters are the list's choices now. A choice the view leaves out counts as
 * empty, so a view saved before a filter existed still matches.
 *
 * @param view - the saved or shared view
 * @param current - the list's choices now, as texts
 * @returns true when every key agrees
 */
export function viewMatches(view: SavedView, current: Record<string, string>): boolean {
  const keys = new Set([...Object.keys(view.filters), ...Object.keys(current)]);
  return [...keys].every((key) => (view.filters[key] ?? '') === (current[key] ?? ''));
}

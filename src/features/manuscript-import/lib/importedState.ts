/**
 * How the import tells the Chapters page how many chapters it saved, through the router's state
 * (story S1-E3-31).
 *
 * Who uses it: useManuscriptImport writes it, ImportDoneNotice reads it.
 */

/**
 * The state to open the Chapters page with.
 *
 * @param count - how many chapters were saved
 * @returns the router state
 */
export function importedState(count: number): { importedChapters: number } {
  return { importedChapters: count };
}

/**
 * Reads the number back.
 *
 * @param state - the router's state, which can hold anything
 * @returns the number of saved chapters; 0 when the writer didn't come from an import
 */
export function importedCountFrom(state: unknown): number {
  if (typeof state !== 'object' || state === null || !('importedChapters' in state)) return 0;
  return typeof state.importedChapters === 'number' ? state.importedChapters : 0;
}

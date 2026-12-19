/**
 * cookViewMemory: where a reader is in a recipe's cook view (COOK-4a, board K03), kept on this
 * device only. After a phone call, a locked screen or a reload the view reopens on the same step;
 * after 12 hours the memory is forgotten and the view starts again at step 1 (cookbooks skills
 * review, 18 Dec 2026). Nothing is sent anywhere. Exit cook view brings the reader back to the
 * step's place in the chapter through its id (recipeStepId).
 * Who calls it: RecipeChapter and RecipeSteps. What it calls: localStorage.
 */

/**
 * The id of a step's list item in the chapter, so Exit cook view can return to it.
 *
 * @param index - the step's place, 0 for the first
 * @returns "recipe-step-1" for the first step
 */
export function recipeStepId(index: number): string {
  return `recipe-step-${index + 1}`;
}

/** How long a cook view remembers its step: 12 hours (board K03). */
export const COOK_VIEW_MEMORY_MS = 12 * 60 * 60 * 1000;

/** What is kept: the step (0 is the first), whether the view was open, and when it was saved. */
export interface CookViewMemory {
  step: number;
  isOpen: boolean;
  savedAt: number;
}

/** The storage key for one chapter. */
function memoryKey(chapterId: string): string {
  return `cook-view:${chapterId}`;
}

/** True when a stored value has the right shape. */
function isMemory(value: unknown): value is CookViewMemory {
  if (typeof value !== 'object' || value === null) return false;
  const record = value as Record<string, unknown>;
  return (
    typeof record.step === 'number' &&
    Number.isInteger(record.step) &&
    record.step >= 0 &&
    typeof record.isOpen === 'boolean' &&
    typeof record.savedAt === 'number'
  );
}

/**
 * Reads the chapter's cook view memory, if it is younger than 12 hours.
 *
 * @param chapterId - the chapter's ID
 * @param now - the time to compare with (Date.now() by default; tests pass their own)
 * @returns the memory, or null when there is none, it is too old or storage is blocked
 */
export function readCookViewMemory(chapterId: string, now = Date.now()): CookViewMemory | null {
  try {
    const stored: unknown = JSON.parse(window.localStorage.getItem(memoryKey(chapterId)) ?? 'null');
    if (!isMemory(stored)) return null;
    // Older than 12 hours: start again at step 1 (board K03).
    if (now - stored.savedAt > COOK_VIEW_MEMORY_MS) return null;
    return stored;
  } catch {
    // Storage blocked (private browsing) or broken text: start fresh.
    return null;
  }
}

/**
 * Keeps the step and whether the view is open on this device.
 *
 * @param chapterId - the chapter's ID
 * @param step - the step on screen, 0 for the first
 * @param isOpen - true while the cook view is open
 */
export function saveCookViewMemory(chapterId: string, step: number, isOpen: boolean): void {
  try {
    const memory: CookViewMemory = { step, isOpen, savedAt: Date.now() };
    window.localStorage.setItem(memoryKey(chapterId), JSON.stringify(memory));
  } catch {
    // Storage blocked: the view still works, it just won't remember the step.
  }
}

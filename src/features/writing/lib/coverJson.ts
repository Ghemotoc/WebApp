/**
 * coverJson: the chosen cover in the shape the database stores (S1-E3-01).
 *
 * Who calls it: api/stories.ts. What it calls: nothing. It sits apart from src/schemas/story.ts,
 * because the story lists load api/stories.ts for the categories and need no form (S1-E1-29).
 */
import type { StoryCoverChoice } from '@/schemas/story';

/**
 * The cover as create_story() and update_my_story() read it: an upload's path travels as
 * tall_path (the database's name); the other kinds go as they are.
 *
 * @param cover - the form's choice
 * @returns the JSON for the database
 */
export function coverJsonFor(cover: StoryCoverChoice): Record<string, string> {
  if (cover.kind === 'upload') return { kind: 'upload', tall_path: cover.tallPath };
  return { ...cover };
}

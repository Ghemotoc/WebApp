/**
 * The items that are illegal to share, as the database answers them for the page and for staff
 * (S1-E13-10; banned_copy_left_out_json()). An item is named by its place, never by its words.
 * Who calls it: accountCopy.ts and staffAccountCopy.ts beside it, and lib/leftOutItemName.ts.
 */
import { z } from 'zod';

/** Why an item is left out. Breaking our own rules is never a reason (Laura, LEGAL, 23 Dec 2026). */
export const leftOutReasons = ['terrorism', 'child_sexual_content', 'authority_order'] as const;

/** The list as banned_copy_left_out_json() answers it, put in the screen's words. */
export const leftOutItemsSchema = z.array(
  z
    .object({
      item_type: z.string(),
      reason: z.enum(leftOutReasons),
      reference: z.string(),
      story_title: z.string().nullable(),
      chapter_position: z.number().nullable(),
    })
    .transform((row) => ({
      itemType: row.item_type,
      reason: row.reason,
      caseReference: row.reference,
      storyTitle: row.story_title,
      chapterPosition: row.chapter_position,
    })),
);

/** One item that was left out. */
export type LeftOutItem = z.infer<typeof leftOutItemsSchema>[number];

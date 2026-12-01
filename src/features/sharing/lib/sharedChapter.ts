/**
 * What the share dialog and the quote card need to know about a chapter (stories S1-E4-05 and
 * S1-E4-07). The reader screen fills it from get_chapter()'s answer; it never holds a user ID.
 * Who uses it: every component in src/features/sharing/components/.
 */
import type { ChapterKindPlace } from '@/lib/chapter-kinds';

import type { ChapterAddress } from '../api/sharing';

/** One chapter, as sharing shows it. */
export interface SharedChapter {
  address: ChapterAddress;
  storyTitle: string;
  chapterTitle: string;
  /** The chapter's kind and its number among chapters: "chapter 3" or "the prologue" (CHAPTER-KINDS). */
  place: ChapterKindPlace;
  /** The writer's pen name, or their handle when they have none. */
  writerName: string;
}

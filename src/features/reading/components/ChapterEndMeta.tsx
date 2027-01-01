/**
 * ChapterEndMeta: the meta line under the chapter's end row (boards B02, B05 and B06 of the
 * website new look, kit `.endmeta`; NEWLOOK-5b): "212 notes and 86 comments on this chapter ·
 * 1,240 readers reached the end".
 *
 * The numbers come from paragraph_comment_counts() (ParagraphCommentsContext): the notes are the
 * paragraph comments (the ones on an earlier version included), the comments the chapter's own,
 * and the readers the total of chapter_finishes, which the database leaves out under 5. A part
 * with nothing to count is left out ("48 comments on this chapter", as on B06); with comments off
 * and no readers to count there is no line.
 * Who uses it: ChapterEnd. What it reads: ParagraphCommentsContext.
 */
import type { TFunction } from 'i18next';
import { useContext } from 'react';
import { useTranslation } from 'react-i18next';

import { hasSome } from '@/lib/publicCounts';

import { ParagraphCommentsContext } from '../lib/paragraphCommentsContext';
import type { ParagraphCounts } from '../api/paragraphComments';

/**
 * The paragraph notes on the chapter, those on an earlier version included.
 *
 * @param counts - the chapter's counts
 * @returns the total
 */
function notesTotal(counts: ParagraphCounts): number {
  const onParagraphs = Object.values(counts.byParagraph).reduce((sum, count) => sum + count, 0);
  return onParagraphs + counts.earlier;
}

/**
 * The first part: notes and comments, either alone, or nothing.
 *
 * @param counts - the chapter's counts
 * @param t - the reading translations
 * @param language - the interface language, for the numbers
 * @returns the words, or null
 */
function talkWords(counts: ParagraphCounts, t: TFunction<'reading'>, language: string) {
  if (!counts.commentsEnabled) return null;
  const shown = new Intl.NumberFormat(language);
  const notes = notesTotal(counts);
  const comments = counts.chapterComments;
  // Step: each number in the reader's language ("1,240"), with its plural from the count.
  const notesWords = t('reader.endMeta.notes', { count: notes, shown: shown.format(notes) });
  const commentsWords = t('reader.endMeta.comments', {
    count: comments,
    shown: shown.format(comments),
  });
  if (notes > 0 && comments > 0) {
    return t('reader.endMeta.both', { notes: notesWords, comments: commentsWords });
  }
  if (notes > 0) return t('reader.endMeta.onChapter', { words: notesWords });
  if (comments > 0) return t('reader.endMeta.onChapter', { words: commentsWords });
  return null;
}

/**
 * Renders the line.
 *
 * @returns the meta line, or nothing
 */
export function ChapterEndMeta() {
  const { t, i18n } = useTranslation('reading');
  const comments = useContext(ParagraphCommentsContext);
  if (comments === null) return null;
  const parts: string[] = [];
  const talk = talkWords(comments.counts, t, i18n.language);
  if (talk !== null) parts.push(talk);
  const readers = comments.counts.readersReachedEnd;
  // From the first reader on (S1-E20-02).
  if (hasSome(readers)) {
    const shown = new Intl.NumberFormat(i18n.language).format(readers);
    parts.push(t('reader.endMeta.readers', { count: readers, shown }));
  }
  if (parts.length === 0) return null;
  return <p className="m-0 type-meta text-ink-muted">{parts.join(' · ')}</p>;
}

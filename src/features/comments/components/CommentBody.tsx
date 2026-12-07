/**
 * CommentBody: what sits in a comment's place under its name (story S1-E6-01; board 3.5).
 *
 * - live: the words; a spoiler first shows a crossed-out eye, "Marked as a spoiler." and an
 *   underlined "Show spoiler" text button (criterion 2; board B03-ReaderComments, NEWLOOK-5b),
 *   which reveals the words in place (aria-expanded says which).
 * - hidden: the author's own comment that staff hid: the words and a note that only they see it.
 * - removed: "[Removed by the moderation team]" (architecture 1.8.5's marker).
 * - deleted: "Comment deleted." Both markers show only while replies keep the place.
 * Who uses it: CommentItem. What it calls: CommentText.
 */
import { useId, useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';

import type { ChapterComment } from '../api/comments';
import { useCommentsTranslation } from '../registerCommentsTranslations';

import { CommentText } from './CommentText';

/**
 * The spoiler's cover and its button, then the words once shown.
 *
 * @returns the cover or the words
 */
function SpoilerBody({ text }: { text: string }) {
  const { t } = useCommentsTranslation();
  const [isShown, setIsShown] = useState(false);
  const wordsId = useId();
  if (isShown) {
    return (
      <div id={wordsId}>
        <CommentText text={text} />
      </div>
    );
  }
  // Board B03: inside the bubble, a crossed-out eye, "Marked as a spoiler." and Show spoiler.
  return (
    <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
      <ActionIcon name="eyeOff" size={18} />
      <p className="m-0 min-w-0 flex-1 type-body text-ink">{t('comment.spoilerNote')}</p>
      <button
        type="button"
        aria-expanded={false}
        aria-controls={wordsId}
        onClick={() => setIsShown(true)}
        className="hit-target cursor-pointer border-0 bg-transparent p-0 type-body font-semibold text-link underline underline-offset-2"
      >
        {t('comment.showSpoiler')}
      </button>
    </div>
  );
}

/**
 * Renders the place.
 *
 * @returns the words, the spoiler cover or a marker
 */
export function CommentBody({ comment }: { comment: ChapterComment }) {
  const { t } = useCommentsTranslation();
  if (comment.state === 'removed' || comment.state === 'deleted' || comment.body === null) {
    return (
      <p className="m-0 mt-2 type-body text-ink-muted italic">
        {t(comment.state === 'removed' ? 'comment.removed' : 'comment.deleted')}
      </p>
    );
  }
  return (
    <>
      {comment.isSpoiler ? (
        <SpoilerBody text={comment.body} />
      ) : (
        <CommentText text={comment.body} />
      )}
      {comment.state === 'hidden' && (
        <p className="m-0 mt-2 type-meta text-ink-muted">{t('comment.hiddenNote')}</p>
      )}
    </>
  );
}

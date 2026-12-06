/**
 * CommentItem: one comment, with its replies one level deep (story S1-E6-01; board
 * B03-ReaderComments, the kit's `.cmt`, NEWLOOK-5b).
 *
 * Board values: a 40 px face (32 px on a reply), then a bubble in the box colour with a small
 * lower-left corner. In the bubble: the author's name as a link to their profile ("· Writer"
 * after it on the story's writer's comments), a meta line with "On paragraph 3" on a comment about
 * one paragraph (S1-E6-06; a button that opens that paragraph's thread, CommentParagraphLink) and
 * the date ("2 h ago"), then the words. Under the bubble the reactions and "Reply · Downvote ·
 * Report" (CommentActions). A reply sits 12 px under its comment with a 32 px face; the writer's
 * own reply is a bubble in the main raspberry with white words, as the board draws it. Each part
 * is a real <article> with the author named, so a screen reader can move from comment to comment.
 * While the writer has paused new comments, Reply is hidden; reactions and Report stay (bundle
 * CALM-8; the design handover's Step 4, point 7).
 * Who uses it: CommentsSection (and itself, for replies). What it calls: CommentBody,
 * CommentActions (with CommentReactions at the start of its row, S1-E6-02), CommentComposer (the
 * reply box).
 */
import { useState, type ReactNode } from 'react';
import { Link } from 'react-router';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import type { ChapterAddress } from '@/features/reading/api/likes';
import { commentElementId } from '@/lib/comment-link';
import { cn } from '@/lib/utils';

import type { ChapterComment } from '../api/comments';
import { timeAgo } from '../lib/timeAgo';
import { useCommentsTranslation } from '../registerCommentsTranslations';

import { CommentActions } from './CommentActions';
import { CommentBody } from './CommentBody';
import { CommentComposer } from './CommentComposer';
import { CommentParagraphLink } from './CommentParagraphLink';
import { CommentQuoteLine } from './CommentQuoteLine';
import { CommentReactions } from './CommentReactions';

/** What one comment needs. */
export interface CommentItemProps {
  address: ChapterAddress;
  comment: ChapterComment;
  isReply?: boolean;
  /** True inside a paragraph's thread (S1-E6-06), where replies have the shorter limit. */
  isInParagraphThread?: boolean;
  /** True while the writer has paused new comments (CALM-8): no Reply and no reply box. */
  isPaused?: boolean;
  /**
   * False inside a part's group in a stanza's panel, whose heading already shows the words
   * (READER-SELECT, board B13); everywhere else a comment on chosen words shows them above its text.
   */
  isQuoteShown?: boolean;
}

/**
 * Whether a comment's bubble is the main raspberry with white words (board B03): the writer's
 * reply under the chapter, and every live note of the writer's in a paragraph's notes.
 *
 * @param comment - the comment
 * @param isReply - true for a reply
 * @param isNote - true inside a paragraph's notes
 * @returns true for a raspberry bubble
 */
function isOnRaspberryBubble(comment: ChapterComment, isReply: boolean, isNote: boolean): boolean {
  if (!comment.isWriter || comment.state !== 'live') return false;
  return isNote || isReply;
}

/**
 * The bubble's colour and its small corner (board B03): raspberry for the writer, white in the
 * notes' box, the box colour under the chapter; the writer's note sits on the right, so its small
 * corner is lower right.
 *
 * @returns the classes
 */
function bubbleClassName(isOnRaspberry: boolean, isNote: boolean): string {
  if (isOnRaspberry) {
    const corner = isNote ? 'rounded-br-cover' : 'rounded-bl-cover';
    return `tmc-comment-on-raspberry bg-plum-to text-on-plum ${corner}`;
  }
  // tmc-note-bubble lets the open group of chosen words turn its notes the box colour (B13).
  return isNote ? 'tmc-note-bubble bg-paper rounded-bl-cover' : 'bg-surface rounded-bl-cover';
}

/**
 * The top of the bubble: the name ("· Writer" after it on the writer's comments), then a meta
 * line with "On paragraph 3" on a top-level comment about one paragraph and the date (board B03).
 *
 * @param props.comment - the comment
 * @param props.isParagraphShown - false on a reply and on a note, which never name a paragraph
 * @param props.isOnRaspberry - true in the writer's raspberry reply, where every word is white
 * @returns the comment's header line
 */
function CommentHeader(props: {
  comment: ChapterComment;
  isOnRaspberry: boolean;
  isParagraphShown: boolean;
}) {
  const { comment, isOnRaspberry } = props;
  const { t, i18n } = useCommentsTranslation();
  const nameColour = isOnRaspberry ? 'text-on-plum' : 'text-ink';
  return (
    <div className="flex flex-wrap items-baseline gap-x-1">
      <Link
        to={`/u/${comment.author.handle}`}
        className={cn(
          'hit-target type-label font-semibold no-underline hover:underline',
          nameColour,
        )}
      >
        {comment.author.displayName}
      </Link>
      {comment.isWriter && (
        <span className={cn('type-label font-semibold', nameColour)}>· {t('comment.writer')}</span>
      )}
      <ul className={cn('meta-line items-baseline', isOnRaspberry && 'text-on-plum')}>
        {props.isParagraphShown && comment.paragraph !== null && (
          <li>
            <CommentParagraphLink place={comment.paragraph} />
          </li>
        )}
        <li>
          <time dateTime={comment.createdAt}>{timeAgo(comment.createdAt, i18n.language)}</time>
        </li>
      </ul>
    </div>
  );
}

/** What the part under a top-level comment needs: its reply box and its replies. */
interface CommentRepliesProps {
  address: ChapterAddress;
  comment: ChapterComment;
  /** True while the reader writes a reply (Reply was pressed, and comments aren't paused). */
  isReplying: boolean;
  /** Closes the reply box, after a post or on Cancel. */
  onReplyDone: () => void;
  isInParagraphThread: boolean;
}

/**
 * The reply box, while the reader writes a reply, and the replies one level deep.
 *
 * @returns the box and the group of replies; nothing when there is neither
 */
function CommentReplies(props: CommentRepliesProps) {
  const { address, comment } = props;
  const { t } = useCommentsTranslation();
  const name = comment.author.displayName;
  return (
    <>
      {props.isReplying && (
        <div className="mt-3">
          <CommentComposer
            address={address}
            replyTo={{ commentId: comment.id, authorName: name }}
            onDone={props.onReplyDone}
            isOnParagraph={props.isInParagraphThread || comment.paragraph !== null}
          />
        </div>
      )}
      {comment.replies.length > 0 && (
        <div role="group" aria-label={t('comment.replies', { name })}>
          {comment.replies.map((reply) => (
            <CommentItem
              key={reply.id}
              address={address}
              comment={reply}
              isReply
              isInParagraphThread={props.isInParagraphThread}
            />
          ))}
        </div>
      )}
    </>
  );
}

/**
 * The chosen words to show above a comment: a top-level comment's, unless its group's heading
 * already shows them (READER-SELECT, board B13).
 *
 * @param comment - the comment
 * @param isReply - replies never show words
 * @param isQuoteShown - false inside a part's group
 * @returns the words, or null
 */
function shownQuote(comment: ChapterComment, isReply: boolean, isQuoteShown: boolean) {
  if (isReply || !isQuoteShown) return null;
  return comment.quote;
}

/**
 * What makes a comment under the chapter a link target (E11): its element ID and a focus it can
 * take from a script.
 *
 * @param comment - the comment
 * @param isInParagraphThread - true inside a paragraph's thread, which carries neither
 * @returns the props for its <article>
 */
function linkTargetProps(comment: ChapterComment, isInParagraphThread: boolean) {
  if (isInParagraphThread) return {};
  return { id: commentElementId(comment.id), tabIndex: -1 };
}

/**
 * The bubble: the header, the chosen words and the comment's words; in a paragraph's notes the
 * line "Reply · 31 likes · Report" too (board B03).
 *
 * @returns the bubble
 */
function CommentBubble(props: {
  comment: ChapterComment;
  isReply: boolean;
  isQuoteShown: boolean;
  isNote: boolean;
  actions: ReactNode;
}) {
  const { comment, isReply, isNote } = props;
  const isOnRaspberry = isOnRaspberryBubble(comment, isReply, isNote);
  return (
    <div className={cn('min-w-0 rounded-card px-4 py-3', bubbleClassName(isOnRaspberry, isNote))}>
      <CommentHeader
        comment={comment}
        isOnRaspberry={isOnRaspberry}
        isParagraphShown={!isReply && !isNote}
      />
      <CommentQuoteLine quote={shownQuote(comment, isReply, props.isQuoteShown)} />
      <CommentBody comment={comment} />
      {isNote && props.actions}
    </div>
  );
}

/**
 * The face's size (board B03): 32 px on a reply and on a note, 40 px on a comment under the
 * chapter.
 *
 * @param isSmall - a reply or a note
 * @returns the PersonAvatar size
 */
function avatarSize(isSmall: boolean): 'small' | 'about' {
  return isSmall ? 'small' : 'about';
}

/**
 * The row's classes: the face beside the bubble, 12 px apart; in the notes the writer's note sits
 * on the right with the face after it (board B03's `.msg.me`).
 *
 * @returns the classes
 */
function articleClassName(comment: ChapterComment, isReply: boolean, isNote: boolean): string {
  const isWritersNote = isNote && isOnRaspberryBubble(comment, isReply, isNote);
  return cn(
    'flex items-start gap-3 rounded-field',
    isReply && 'mt-3',
    isWritersNote && 'flex-row-reverse',
  );
}

/**
 * Renders the comment and, for a top-level one, its replies and the reply box.
 *
 * @returns the comment
 */
export function CommentItem({
  address,
  comment,
  isReply = false,
  isInParagraphThread = false,
  isPaused = false,
  isQuoteShown = true,
}: CommentItemProps) {
  const [isReplying, setIsReplying] = useState(false);
  const name = comment.author.displayName;
  // Replies are one level deep, and nobody replies during a pause (CALM-8): a box left open when
  // the pause began closes too, as the database would refuse what it sends.
  const canReply = !isReply && !isPaused;
  const isNote = isInParagraphThread;
  const actions = (
    <CommentActions
      address={address}
      comment={comment}
      onReply={canReply ? () => setIsReplying(true) : null}
      before={<CommentReactions address={address} comment={comment} />}
      isNote={isNote}
    />
  );
  return (
    <article
      // E11: a link such as "#comment-<id>" brings this comment into view and focuses it. Only the
      // comments under the chapter carry it: the same comment in an open paragraph thread doesn't,
      // so an ID is never on the page twice.
      {...linkTargetProps(comment, isInParagraphThread)}
      aria-label={name}
      className={articleClassName(comment, isReply, isNote)}
    >
      {/* Board B03: 40 px on a comment under the chapter, 32 px on a reply and on a note. */}
      <PersonAvatar
        name={name}
        handle={comment.author.handle}
        size={avatarSize(isReply || isNote)}
      />
      <div className="min-w-0 flex-1">
        <CommentBubble
          comment={comment}
          isReply={isReply}
          isQuoteShown={isQuoteShown}
          isNote={isNote}
          actions={actions}
        />
        {!isNote && actions}
        <CommentReplies
          address={address}
          comment={comment}
          isReplying={canReply && isReplying}
          onReplyDone={() => setIsReplying(false)}
          isInParagraphThread={isInParagraphThread}
        />
      </div>
    </article>
  );
}

/**
 * HomeCommentCard: one real reader comment beside the landing's passage (bundle GAPS-13; story
 * S1-E5-13; since NEWLOOK-3b the board A02 note at the passage panel's bottom left).
 *
 * Shows who wrote it, the paragraph it was left on, the comment and the story and chapter. It
 * is a comment staff picked and whose reader agreed to show it here; the database decides which
 * one (home_comment_card(): adults only, public stories rated All ages or 13+, never a spoiler)
 * and the card stays away when there is none or the read fails.
 * Who shows it: LandingPassagePanel. What it calls: useHomeComment,
 * PersonAvatar and HomeCommentWords (the comment's words, sanitised, never with a link).
 */
import { useTranslation } from 'react-i18next';

import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';

import { useHomeComment } from '../hooks/useHomeComment';

import { HomeCommentWords } from './HomeCommentWords';

/**
 * Renders the card.
 *
 * It sits under the passage in the panel's flow; from 1024 px it hangs 24 px out of the panel's
 * bottom left corner, as the board's note does, without covering the passage's words.
 *
 * @returns the card, or nothing without a comment to show
 */
export function HomeCommentCard() {
  const { t } = useTranslation();
  const { comment } = useHomeComment();
  if (comment === null) return null;
  // "on paragraph 4" while the paragraph is still there; otherwise only that they commented.
  const where =
    comment.paragraphNumber === null
      ? t('website.homeComment.commented')
      : t('website.homeComment.onParagraph', { number: comment.paragraphNumber });
  return (
    <aside
      aria-label={t('website.homeComment.label')}
      className="z-10 flex max-w-[320px] flex-col gap-2 rounded-card border border-hairline bg-paper p-4 shadow-popover lg:-mb-16 lg:-ml-16"
    >
      <div className="flex min-w-0 items-center gap-3">
        <PersonAvatar name={comment.displayName} handle={comment.handle} size="small" />
        <p className="m-0 min-w-0 type-meta wrap-anywhere text-ink-muted">
          <b className="text-ink-heading">{comment.displayName}</b> {where}
        </p>
      </div>
      <HomeCommentWords
        text={comment.body}
        className="m-0 type-body leading-[1.45] wrap-anywhere text-ink-heading"
      />
      <p className="m-0 type-meta wrap-anywhere text-ink-muted">
        {t('website.homeComment.place', {
          story: comment.storyTitle,
          position: comment.chapterPosition,
        })}
      </p>
    </aside>
  );
}

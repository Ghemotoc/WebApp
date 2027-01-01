/**
 * LikeButton: "Like · 639" / "Liked · 640" with the public count, the first button of the
 * chapter's end row (story S1-E6-03; boards B02, B05 and B06 of the website new look, NEWLOOK-5b).
 *
 * Look: the new look's quiet 44 px button with words only, as drawn; liked, the pressed quiet
 * button (Revolver with white words, button-glass) and the word turns to "Liked". It is a toggle:
 * aria-pressed says whether the reader likes it, so the state never rests on colour alone, and
 * the count is part of the name. Board B02 (user story 2.2) shows it short, "Like · 64"; the name stays "Like this chapter
 * 64 likes", which starts with the visible word, so speech input matches (WCAG 2.5.3): "this
 * chapter" and "likes" are said but not shown, and the middot and the bare number are shown but
 * not said. Signed out, it is a "Log in to like" link with the count. A read-only account is told why it can't like. Nothing shows while the state loads.
 * Who uses it: ChapterEnd. What it calls: useChapterLike → like_chapter().
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';
import { hasSome } from '@/lib/publicCounts';

import type { ChapterAddress } from '../api/likes';
import { useChapterLike } from '../hooks/useChapterLike';

/** The new look's quiet button (44 px, the 12 px field corner, the control edge). */
const quietButton = buttonClassName({ variant: 'secondary' });

/**
 * The visitor's button has more words. On a narrow phone they take two lines, so the button grows
 * with them and keeps 12 px above and under the words (S1-E4-17; DESIGN, 1 January 2027).
 */
const visitorButton = cn(quietButton, 'h-auto min-h-11 py-3');

/**
 * "Like · 64" on screen, "Like this chapter 64 likes" to a screen reader (board B02); once liked,
 * "Liked · 65" and "Liked 65 likes".
 *
 * @param count - the public like total
 * @param isLiked - true once the reader likes the chapter
 * @returns the words inside the button
 */
function LikeWords({ count, isLiked }: { count: number; isLiked: boolean }) {
  const { t, i18n } = useTranslation('reading');
  const shownCount = new Intl.NumberFormat(i18n.language).format(count);
  // One span, so the button's gap (between the heart and the words) doesn't open up "Like  · 64"
  // (board B05: "Like · 64").
  return (
    <span>
      {isLiked ? t('likes.liked') : t('likes.likeWord')}
      {!isLiked && <span className="sr-only"> {t('likes.likeRest')}</span>}
      {/* The number shows from the first like on (S1-E20-02). */}
      {hasSome(count) && (
        <>
          <span aria-hidden="true" className="font-normal">
            {' · '}
            {shownCount}
          </span>
          <span className="sr-only"> {t('likes.count', { count })}</span>
        </>
      )}
    </span>
  );
}

/**
 * Renders the button, the log-in link or nothing.
 *
 * @returns the control and, after a failed toggle, why it failed
 */
export function LikeButton({ address }: { address: ChapterAddress }) {
  const { t } = useTranslation('reading');
  const like = useChapterLike(address);
  if (!like.isSessionKnown || like.state === null) return null;
  const count = like.state.likeCount;
  if (!like.isSignedIn) {
    return (
      <Link to="/sign-in" className={visitorButton}>
        {t('likes.logIn')}
        {hasSome(count) && (
          <span className="font-normal whitespace-nowrap">{t('likes.count', { count })}</span>
        )}
      </Link>
    );
  }
  const isLiked = like.state.liked;
  return (
    <span className="inline-flex flex-col items-start gap-2">
      <button
        type="button"
        aria-pressed={isLiked}
        disabled={like.isSaving}
        onClick={like.toggle}
        className={cn(quietButton, 'cursor-pointer disabled:cursor-wait')}
      >
        <LikeWords count={count} isLiked={isLiked} />
      </button>
      {like.failure !== null && (
        <span role="alert" className="type-body text-destructive">
          {t(like.failure === 'read_only' ? 'likes.readOnly' : 'likes.failed')}
        </span>
      )}
    </span>
  );
}

/**
 * StoryLikeButton: "Like" / "Liked" for the whole story, in the story page's hero buttons under
 * Add to library (bundle 2; NEWLOOK-5a keeps it there until NEWLOOK-5b moves it into the reader,
 * board B02).
 *
 * Look: a quiet 44 px button with a heart and the word, no count (the count is the Likes row of
 * the story numbers); liked, the pressed fill with the heart filled in. It is a toggle:
 * aria-pressed says whether the reader likes it, so the state never rests on colour alone. Only a
 * member who isn't the writer sees it (StoryHeroActions decides). A read-only account is told why it can't like. Nothing
 * shows while the state loads.
 * Who uses it: StoryHeroActions. What it calls: useStoryLike → like_story().
 */
import { useTranslation } from 'react-i18next';

import { buttonClassName } from '@/components/ui/buttonStyles';

import { useStoryLike } from '../hooks/useStoryLike';

import { HeartIcon } from './ReaderIcons';

/**
 * Renders the button, or nothing while it loads.
 *
 * @param props.storySlug - the story's address
 * @returns the button and, after a failed toggle, why it failed
 */
export function StoryLikeButton({ storySlug }: { storySlug: string }) {
  const { t } = useTranslation('reading');
  const like = useStoryLike(storySlug);
  if (like.state === null) return null;
  const isLiked = like.state.liked;
  return (
    <span className="inline-flex flex-col items-stretch gap-2">
      <button
        type="button"
        aria-pressed={isLiked}
        disabled={like.isSaving}
        onClick={like.toggle}
        // The quiet button of the new look; liked, it takes the pressed fill and the heart fills
        // in, so the state never rests on colour alone.
        className={buttonClassName(
          { variant: 'secondary', size: 'md' },
          'gap-2 disabled:cursor-wait',
        )}
      >
        <HeartIcon isFilled={isLiked} />
        {t(isLiked ? 'storyLikes.liked' : 'storyLikes.like')}
      </button>
      {like.failure !== null && (
        <span role="alert" className="type-body text-destructive">
          {t(like.failure === 'read_only' ? 'storyLikes.readOnly' : 'likes.failed')}
        </span>
      )}
    </span>
  );
}

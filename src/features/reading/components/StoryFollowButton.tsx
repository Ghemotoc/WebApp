/**
 * StoryFollowButton: "Follow story" in the story page's hero column (NEWLOOK-5a; board B01,
 * canvas Version 35, drawn on Robert's go of 6 Dec 2026, 07:49 UTC).
 *
 * The board's values: a 44 px quiet button the full width of the column, under Add to library, with
 * no icon; pressed it reads "Following" (aria-pressed, the pressed quiet look). It brings an alert
 * for each new chapter of this one story, apart from following the writer; a reader who follows
 * both still gets one alert per chapter (new_chapter_audience() joins them with `union`). The
 * hero shows it only while the story is Ongoing (StoryHeroActions), never on a classic.
 * Who shows it: StoryHeroActions, for a signed-in reader. What it calls: useFollow (follow_story()
 * and unfollow_story() through the people feature).
 */
import { Button } from '@/components/ui/Button';
import { useFollow } from '@/features/people/hooks/useFollow';
import { usePeopleTranslation } from '@/features/people/registerPeopleTranslations';

/** What the button needs. */
export interface StoryFollowButtonProps {
  storySlug: string;
  /** The story's title, for screen readers ("Follow story The Winter Kiosk"). */
  storyTitle: string;
}

/**
 * Renders the button, and why the last press failed.
 *
 * @returns the button, or nothing for a visitor or while the follow state loads
 */
export function StoryFollowButton({ storySlug, storyTitle }: StoryFollowButtonProps) {
  const { t } = usePeopleTranslation();
  const follow = useFollow({ kind: 'story', slug: storySlug });
  if (!follow.isSessionKnown || !follow.isSignedIn || follow.state === null) return null;
  const isFollowing = follow.state.following;
  return (
    <>
      <Button
        variant="secondary"
        className="w-full"
        aria-pressed={isFollowing}
        disabled={follow.isSaving}
        onClick={follow.toggle}
      >
        {t(isFollowing ? 'follow.following' : 'follow.followStory')}
        {/* The name says which story and starts with the visible words (WCAG 2.5.3). */}
        <span className="sr-only"> {storyTitle}</span>
      </Button>
      {follow.failure !== null && (
        <p role="alert" className="m-0 type-body text-destructive">
          {t(follow.failure === 'read_only' ? 'follow.readOnly' : 'follow.failed')}
        </p>
      )}
    </>
  );
}

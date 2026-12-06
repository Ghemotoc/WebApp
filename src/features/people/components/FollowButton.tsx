/**
 * FollowButton: "Follow" / "Following" for a writer, "Follow story" / "Following story" for a
 * story (story S1-E6-05; boards 6.1 Profile and 3.4 Story), "Follow Fantasy" for a genre (board
 * A06), "Follow this tag" for a tag (board A09; BOOKS-A06 and BOOKS-A09) and "Follow the series"
 * on a series page (PREMIUM-2d).
 *
 * A toggle button: aria-pressed says whether the reader follows, and "Following" carries a tick
 * so the state never rests on colour alone (DoD pills and chips). It is always the quiet button;
 * pressed, it shows the filled look (CALM-1b, canvas v38). Its accessible name names what
 * is followed ("Follow Ana Pop": the visible words, then the name for screen readers). Signed out, it is a "Get in to follow" link instead. A
 * read-only account (for example under 18 during the invited test) is told why it can't follow.
 * Nothing shows while the target can't be seen (a block, a hidden story).
 * Unfollowing happens at once and offers "Undo" for 8 seconds in the shared undo note instead of
 * asking first (design books item 14).
 * Who uses it: ProfileBandActions, ProfileStoryRow (small, NEWLOOK-6), the story page's writer card, StoryHero (the writer) and StoryHeroActions (the
 * story), and PublicSeriesPage.
 * What it calls: useFollow → follow_writer() / follow_story() / follow_series(), and useUndo for
 * the note.
 */
import { usePeopleTranslation } from '../registerPeopleTranslations';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { CheckIcon } from '@/components/icons/CheckIcon';
import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useUndo } from '@/lib/undo/useUndo';

import type { FollowTarget } from '../api/follows';
import { useFollow } from '../hooks/useFollow';

/** What the button needs. */
export interface FollowButtonProps {
  target: FollowTarget;
  /** The writer's name or the story's title, for the accessible name. */
  targetLabel: string;
  /** The button's height: 44 px by default, 36 px for a small one in a card (board A03). */
  size?: 'md' | 'small';
  /**
   * Draws a plus before "Follow" while not following (NEWLOOK-4: boards A04, A06, A07, A09, C04
   * and C05 draw "+ Follow"; the Writers' hub board A03 doesn't, so it is off by default).
   */
  showPlus?: boolean;
  /**
   * The page's one main button (board C04: the profile's band draws Follow and "✓ Following" in
   * raspberry); a quiet button everywhere else.
   */
  isMain?: boolean;
  /**
   * A story's button shows only "Follow" (board C05's rows); the rest of its name ("story <title>")
   * stays for screen readers, so the name still starts with the visible word (WCAG 2.5.3).
   */
  isShortLabel?: boolean;
}

/**
 * The words on the button for this kind of target and state.
 *
 * @param target - the writer, story, genre or tag
 * @param isFollowing - whether the reader follows
 * @returns the translation key
 */
function buttonTextKey(target: FollowTarget, isFollowing: boolean): string {
  if (target.kind === 'story') return isFollowing ? 'follow.followingStory' : 'follow.followStory';
  if (target.kind === 'series')
    return isFollowing ? 'follow.followingSeries' : 'follow.followSeries';
  // Board A06 names the genre on the button itself: "Follow Fantasy".
  if (target.kind === 'genre') return isFollowing ? 'follow.followingNamed' : 'follow.followNamed';
  if (target.kind === 'tag') return isFollowing ? 'follow.followingTag' : 'follow.followTag';
  return isFollowing ? 'follow.following' : 'follow.follow';
}

/**
 * The visible words and the words only screen readers hear after them.
 *
 * @param props - the target, its label, the state and whether a story's words are short
 * @returns the two strings; hidden is '' for a genre, whose name is already in the words
 */
function useButtonWords(props: {
  target: FollowTarget;
  targetLabel: string;
  isFollowing: boolean;
  isShortLabel: boolean;
}) {
  const { t } = usePeopleTranslation();
  const { target, targetLabel, isFollowing } = props;
  if (props.isShortLabel && target.kind === 'story') {
    const visible = t(isFollowing ? 'follow.following' : 'follow.follow');
    return { visible, hidden: `${t('follow.storyWord')} ${targetLabel}` };
  }
  const visible = t(buttonTextKey(target, isFollowing), { name: targetLabel });
  return { visible, hidden: target.kind === 'genre' ? '' : targetLabel };
}

/**
 * The icon before the words: a tick while following, a plus before "Follow" where the board
 * draws one, else none.
 *
 * @param props.isFollowing - whether the reader follows
 * @param props.showPlus - whether "Follow" gets its plus
 * @returns the icon or null
 */
function FollowIcon({ isFollowing, showPlus }: { isFollowing: boolean; showPlus: boolean }) {
  if (isFollowing) return <CheckIcon />;
  if (showPlus) return <ActionIcon name="plus" size={18} />;
  return null;
}

/**
 * Why the last toggle failed, or nothing.
 *
 * @param props.failure - the failure from useFollow, null when the last toggle worked
 * @returns the alert or null
 */
function FollowFailure({ failure }: { failure: ReturnType<typeof useFollow>['failure'] }) {
  const { t } = usePeopleTranslation();
  if (failure === null) return null;
  return (
    <p role="alert" className="m-0 type-body text-destructive">
      {t(failure === 'read_only' ? 'follow.readOnly' : 'follow.failed')}
    </p>
  );
}

/**
 * Renders the button, the log-in link or nothing.
 *
 * @returns the control and, after a failed toggle, why it failed
 */
export function FollowButton({
  target,
  targetLabel,
  size = 'md',
  showPlus = false,
  isMain = false,
  isShortLabel = false,
}: FollowButtonProps) {
  const { t } = usePeopleTranslation();
  const follow = useFollow(target);
  const { offerUndo } = useUndo();
  if (!follow.isSessionKnown || follow.state === null) return null;
  if (!follow.isSignedIn) {
    return (
      // The new look's quiet button, the same size as the Follow button it stands in for.
      <Link to="/sign-in" className={buttonClassName({ variant: 'secondary', size })}>
        {t('follow.logIn')}
      </Link>
    );
  }
  const isFollowing = follow.state.following;
  return (
    <FollowToggle
      follow={follow}
      words={{ target, targetLabel, isFollowing, isShortLabel }}
      size={size}
      showPlus={showPlus}
      isMain={isMain}
      onUnfollowed={() =>
        offerUndo({
          message: t('follow.unfollowed', { name: targetLabel }),
          undo: () => follow.setFollowing(true),
        })
      }
    />
  );
}

/** What the toggle needs: the follow state, the words and the look. */
interface FollowToggleProps {
  follow: ReturnType<typeof useFollow>;
  words: Parameters<typeof useButtonWords>[0];
  size: 'md' | 'small';
  showPlus: boolean;
  isMain: boolean;
  /** Called once an unfollow has saved, to offer Undo. */
  onUnfollowed: () => void;
}

/**
 * The pressable button for a signed-in reader, and why the last press failed.
 *
 * @returns the button with its failure note
 */
function FollowToggle({ follow, words, size, showPlus, isMain, onUnfollowed }: FollowToggleProps) {
  const { visible, hidden } = useButtonWords(words);
  const isFollowing = words.isFollowing;

  /** Follows, or stops following and offers Undo once the database agreed. */
  async function press() {
    if (!isFollowing) {
      follow.toggle();
      return;
    }
    try {
      await follow.setFollowing(false);
    } catch {
      // The failure note below already says what went wrong; nothing to undo.
      return;
    }
    onUnfollowed();
  }
  return (
    <div className="flex flex-col items-start gap-2">
      {/* The quiet button unless it is the page's main one: pressed (Following) reverses it to
          the filled look in index.css, so Follow stays quiet beside a page's one main button
          (canvas v38; CALM-1b). */}
      <Button
        variant={isMain ? 'primary' : 'secondary'}
        size={size}
        aria-pressed={isFollowing}
        disabled={follow.isSaving}
        onClick={() => void press()}
      >
        <FollowIcon isFollowing={isFollowing} showPlus={showPlus} />
        {visible}
        {/* The name says what is followed and starts with the visible words (WCAG 2.5.3). */}
        {hidden !== '' && <span className="sr-only"> {hidden}</span>}
      </Button>
      <FollowFailure failure={follow.failure} />
    </div>
  );
}

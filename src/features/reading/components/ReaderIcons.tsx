/**
 * The reader's icons at the sizes of its bars (board 3.5, story S1-E4-01a; from Phosphor since
 * S1-E16-63). Each is hidden from screen readers; the link or button around it carries the name.
 * Who uses it: the chapter bar, the panels beside a chapter, StoryLikeButton and the writing page's
 * EditorBar. What it calls: StoryIcon and CrossIcon.
 */
import { CrossIcon } from '@/components/icons/CrossIcon';
import { StoryIcon } from '@/components/icons/StoryIcon';

/** A full arrow pointing back: the chapter bar's Back (CALM-5, design system FocusBar). */
export function BackArrowIcon() {
  return <StoryIcon name="arrowLeft" size={18} />;
}

/** A heart: the Like button (S1-E6-03). Filled once the reader likes the chapter. */
export function HeartIcon({ isFilled }: { isFilled: boolean }) {
  return <StoryIcon name="heart" size={18} isFilled={isFilled} />;
}

/** A cross: "Close reading settings". */
export function CloseIcon() {
  return <CrossIcon size={18} />;
}

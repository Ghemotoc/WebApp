/**
 * SharePrivacyNote: the privacy line with its shield under a share link ("The link doesn't
 * include your name or any tracking code…"; story S1-E4-05, board 3.6 Share). Moved to its own
 * file in IDEAS-1c so the chapter and the whole-story dialogs share it.
 * Who uses it: ShareDialog and StoryShareDialog. What it calls: nothing.
 */
import { StoryIcon } from '@/components/icons/StoryIcon';

/** The small shield before the line (a plain status icon). */
function ShieldIcon() {
  return <StoryIcon name="shield" size={16} className="mt-1 flex-none text-(--success-text)" />;
}

/**
 * Renders the line.
 *
 * @param props.text - the words, already translated
 * @returns the line
 */
export function SharePrivacyNote({ text }: { text: string }) {
  return (
    <p className="m-0 flex gap-2 type-body text-ink-muted">
      <ShieldIcon />
      <span>{text}</span>
    </p>
  );
}

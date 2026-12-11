/**
 * JoinState: the state box inside a joining page's card (NEWLOOK-12b; boards J18-AccountClosing
 * and H16b, kit `.hjstate`): a 48 px round with a line icon at the left, then a bold line and a
 * sentence under it, in an Isabelline box with the 12 px corner.
 *
 * Who uses it: ClosingAccountPage. What it calls: ActionIcon.
 */
import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';

/** What the box needs. */
export interface JoinStateProps {
  icon: ActionIconName;
  /** The bold line ("Deleted for good on 18 December"). */
  title: string;
  /** The sentence under it. */
  text: string;
}

/**
 * Renders the box.
 *
 * @param props - see JoinStateProps
 * @returns the state box
 */
export function JoinState({ icon, title, text }: JoinStateProps) {
  return (
    <div className="grid grid-cols-[48px_minmax(0,1fr)] items-start gap-4 rounded-field border border-border bg-surface p-4">
      <span className="inline-flex size-12 items-center justify-center rounded-full border border-border bg-page text-ink-heading">
        <ActionIcon name={icon} size={22} aria-hidden="true" />
      </span>
      <div>
        <p className="m-0 type-long font-semibold text-ink-heading">{title}</p>
        <p className="m-0 mt-1 type-body text-ink">{text}</p>
      </div>
    </div>
  );
}

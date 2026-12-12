/**
 * OtherWayWords: one line of "Other ways" on Contact us (board J10, NEWLOOK-12b, kit `.hjdocs a`):
 * a line icon, then the words, in the link colour.
 *
 * Who uses it: ContactOtherWays and ContactBugRow, so the bug row looks like the links.
 * What it calls: ActionIcon.
 */
import type { ReactNode } from 'react';

import { ActionIcon, type ActionIconName } from '@/components/icons/ActionIcon';

/** Each link's look (kit `.hjdocs a`): the icon, then the words in the link colour, semibold. */
export const otherWayClassName =
  'inline-flex min-h-11 items-center gap-3 type-label font-semibold text-link underline-offset-2 hover:underline';

/**
 * One line's icon and words.
 *
 * @param props.icon - the line icon
 * @param props.children - the words
 * @returns the icon and words
 */
export function OtherWayWords({ icon, children }: { icon: ActionIconName; children: ReactNode }) {
  return (
    <>
      <ActionIcon name={icon} size={20} className="shrink-0" />
      <span className="break-words">{children}</span>
    </>
  );
}

/**
 * LandingMoreLink: the underlined link with an arrow under a part's or a card's words on the home
 * page (S1-E11-85). One look for all of them, in the card's own word color.
 * Who uses it: LandingStoryParts and LandingStay. What it calls: nothing.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';

/**
 * Renders the link.
 *
 * @param props.to - the address
 * @param props.words - the link's words, from the CMS
 * @returns the link
 */
export function LandingMoreLink({ to, words }: { to: string; words: string }) {
  return (
    <Link
      to={to}
      className="inline-flex min-h-6 items-center gap-2 self-start font-semibold text-on-card underline underline-offset-4"
    >
      {words}
      <ActionIcon name="arrowRight" size={20} className="shrink-0" />
    </Link>
  );
}

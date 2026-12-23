/**
 * LandingJoinButton: a landing page's one main button, as board A10 of the website new look
 * draws it in the hero and again under the three steps (NEWLOOK-3d; BOOKS-A10, user story 1.10).
 *
 * A visitor sees the visitor's words ("Join free"), which open Sign up with the hero's link
 * remembered (/sign-up?next=/hub), so the new member lands there after setup; a signed-in member
 * sees the member's words ("Join writing month"), which open the link. Once the page has ended the
 * button goes to Read. Both copies read the hero's own words, so staff write them once.
 * A hero with button_direct (LANDING-CTA) opens its link for visitors too: "Start reading" opens
 * Discover and "Write to us" opens Contact us, where Sign up first would only get in the way.
 * Who shows it: LandingHero (under the title) and LandingPageView (under the steps, through
 * LandingBlockView). What it calls: useSession, wordsOf and safeLandingLink.
 */
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';
import { safeLandingLink } from '@/schemas/landingPages';

import { wordsOf } from '../lib/blocks';

/** Where the button goes once a page has ended: Read (story 1.10). */
const readPath = '/discover';

/** What the button needs. */
export interface LandingJoinButtonProps {
  /** The page's hero block, which holds the button's words and link. */
  hero: LandingBlock | undefined;
  language: LandingLanguage;
  /** True from the take-down date. */
  hasEnded: boolean;
}

/**
 * Renders the main button, or nothing when the hero has no button words.
 *
 * @returns the link styled as the hero-sized main button, or null
 */
export function LandingJoinButton({ hero, language, hasEnded }: LandingJoinButtonProps) {
  const { userId } = useSession();
  const linkTo = useWebsiteLink();
  if (hero === undefined) return null;
  // Step 1: the words for who is looking; a member falls back to the visitor's words.
  const visitorLabel = wordsOf(hero, language, 'button_label');
  const memberLabel = wordsOf(hero, language, 'member_button_label');
  const isMember = userId !== null;
  const label = isMember && memberLabel !== '' ? memberLabel : visitorLabel;
  if (label === '') return null;
  // Step 2: where it goes: Read once ended, the link for a member or for a direct button,
  // Sign up for a visitor. On the Romanian page it is the Romanian copy (S1-E11-86).
  const link = linkTo(safeLandingLink(hero.link));
  const opensLink = isMember || hero.button_direct === true;
  let href = opensLink ? link : `/sign-up?next=${encodeURIComponent(link)}`;
  if (hasEnded) href = linkTo(readPath);
  return (
    <a href={href} className={buttonClassName({ variant: 'primary', size: 'hero' })}>
      {label}
    </a>
  );
}

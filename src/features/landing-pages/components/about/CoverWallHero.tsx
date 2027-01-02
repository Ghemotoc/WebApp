/**
 * CoverWallHero: the About us page's hero (ABOUT-3, board v5.8): the lilac band with the title
 * ("Every story starts tangled."; Robert, 22 Dec 2026, 20:43 UTC), the introduction and a quiet "Follow the thread", and the
 * wall of real story covers filling the band's other half edge to edge (on phones and tablets,
 * under the words). Picked by the hero's "cover_wall" picture (lib/heroLook.ts).
 *
 * "Follow the thread" is a link to the page's journey; with JavaScript it scrolls so the first
 * stop's dot (age 14) sits on the thread's tip and puts the keyboard focus on that stop's button,
 * as the board does (v5.6; Robert, 19 Dec 2026, 16:33 UTC).
 * Loaded lazily (LandingHero), so its code and the wall's covers load only on this page.
 * Who shows it: LandingHero. What it calls: HeroTitle, CoverWall and AboutMotionStyles.
 */
import type { MouseEvent } from 'react';

import { AboutIcon } from '@/components/icons/AboutIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { hasWordOf } from '@/lib/long-words';

import { landingBlockAnchor } from '../../lib/anchors';
import { wordsOf } from '../../lib/blocks';
import { journeyTipShare } from '../../lib/journeyGlide';
import type { HeroLookProps } from '../HeroLooks';
import { HeroTitle } from '../HeroText';

import { AboutMotionStyles } from './AboutMotionStyles';
import { CoverWall } from './CoverWall';

/**
 * Scrolls so the journey's first dot sits on the thread's tip (60% down the screen), which keeps
 * the age-14 stop open, and focuses that stop's button; gently unless less motion is asked for.
 * Without JavaScript the link's own jump still lands on the journey.
 *
 * @param event - the click on "Follow the thread"
 * @param anchor - the journey section's id
 */
function followTheThread(event: MouseEvent<HTMLAnchorElement>, anchor: string): void {
  const journey = document.getElementById(anchor);
  const firstStop = journey?.querySelector('button');
  const firstDot = journey?.querySelector('[data-journey-dot]');
  if (firstStop == null || firstDot == null) return;
  event.preventDefault();
  // Step 1: where the dot's middle is on the page, and where it must go to sit on the tip.
  const dotBox = firstDot.getBoundingClientRect();
  const dotMiddle = window.scrollY + dotBox.top + dotBox.height / 2;
  const top = Math.max(0, dotMiddle - window.innerHeight * journeyTipShare + 1);
  // Step 2: scroll there, then hand the keyboard to the first stop.
  const wantsLessMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  window.scrollTo({ top, behavior: wantsLessMotion ? 'auto' : 'smooth' });
  firstStop.focus({ preventScroll: true });
}

/**
 * The quiet "Follow the thread" link, when the hero has its words and the page has a journey.
 *
 * @returns the link, or null
 */
function FollowTheThread({ hero, content, language }: HeroLookProps) {
  const label = hero === undefined ? '' : wordsOf(hero, language, 'button_label');
  const journey = content.blocks.find((block) => block.kind === 'journey');
  if (label === '' || journey === undefined) return null;
  const anchor = landingBlockAnchor(journey);
  return (
    <a
      href={`#${anchor}`}
      onClick={(event) => followTheThread(event, anchor)}
      className={buttonClassName({ variant: 'secondary', size: 'hero' }, 'w-fit')}
    >
      {label}
      <AboutIcon name="chevron" size={20} />
    </a>
  );
}

/**
 * Picks the title's size on computers: 72 px, or smaller steps while the window is narrow when a
 * long word ("fortellinger", "ingarbugliata") would be cut in two beside the covers. The raspberry
 * words are italic and wider, so they count as long sooner.
 *
 * @param hero - the hero block
 * @param language - the language it is read in
 * @returns the size classes
 */
function titleSizeFor({ hero, language }: HeroLookProps): string {
  if (hero === undefined) return 'lg:type-display-1';
  const isLong =
    hasWordOf(wordsOf(hero, language, 'title'), 12) ||
    hasWordOf(wordsOf(hero, language, 'title_accent'), 10);
  return isLong ? 'lg:type-display min-[1360px]:type-display-1' : 'lg:type-display-1';
}

/**
 * Renders the hero.
 *
 * @returns the header
 */
export default function CoverWallHero(props: HeroLookProps) {
  const { hero, language } = props;
  const intro = hero === undefined ? '' : wordsOf(hero, language, 'intro');
  const wallLabel = hero === undefined ? '' : wordsOf(hero, language, 'showcase_alt');
  return (
    <header className="relative grid overflow-hidden rounded-card bg-card-lilac p-6 text-on-card sm:p-12 lg:grid-cols-[minmax(0,1.1fr)_minmax(0,1fr)] lg:items-center lg:gap-12 lg:p-16">
      <AboutMotionStyles />
      <div className="flex min-w-0 flex-col gap-6">
        <HeroTitle hero={hero} language={language} titleSize={titleSizeFor(props)} />
        {intro !== '' && <p className="m-0 type-lead text-ink">{intro}</p>}
        <FollowTheThread {...props} />
      </div>
      <CoverWall label={wallLabel} isPreview={props.isPreview} />
    </header>
  );
}

/**
 * CoverWallHero: the About us page's hero (ABOUT-3, board v5.8): the lilac band with the title
 * ("Every story starts as a tangle."), the introduction and a quiet "Follow the thread", and the
 * wall of real story covers filling the band's other half edge to edge (on phones and tablets,
 * under the words). Picked by the hero's "cover_wall" picture (lib/heroLook.ts).
 *
 * "Follow the thread" is a link to the page's journey; with JavaScript it brings the journey's
 * first stop to the middle of the screen and puts the keyboard focus on it, as the board does.
 * Loaded lazily (LandingHero), so its code and the wall's covers load only on this page.
 * Who shows it: LandingHero. What it calls: HeroTitle, CoverWall and AboutMotionStyles.
 */
import type { MouseEvent } from 'react';

import { AboutIcon } from '@/components/icons/AboutIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { landingBlockAnchor } from '../../lib/anchors';
import { wordsOf } from '../../lib/blocks';
import type { HeroLookProps } from '../HeroLooks';
import { HeroTitle } from '../HeroText';

import { AboutMotionStyles } from './AboutMotionStyles';
import { CoverWall } from './CoverWall';

/**
 * Brings the journey's first stop into view and focuses it, gently unless less motion is asked
 * for. The link's own jump does the same without JavaScript.
 *
 * @param event - the click on "Follow the thread"
 * @param anchor - the journey section's id
 */
function followTheThread(event: MouseEvent<HTMLAnchorElement>, anchor: string): void {
  const firstStop = document.getElementById(anchor)?.querySelector('button');
  if (firstStop === null || firstStop === undefined) return;
  event.preventDefault();
  const wantsLessMotion = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  firstStop.scrollIntoView({ block: 'center', behavior: wantsLessMotion ? 'auto' : 'smooth' });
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
        <HeroTitle hero={hero} language={language} titleSize="lg:type-display-1" />
        {intro !== '' && <p className="m-0 type-lead text-ink">{intro}</p>}
        <FollowTheThread {...props} />
      </div>
      <CoverWall label={wallLabel} isPreview={props.isPreview} />
    </header>
  );
}

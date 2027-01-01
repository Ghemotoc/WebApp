/**
 * ClosingBand: the last band of a public page, a tinted box with a heading, a line, one or two
 * buttons and a picture (S1-E11-85; made a part of its own in S1-E11-92, so the home page and the
 * product pages share it). On the home page a ball of yarn unravels along the bottom; on a product
 * page the picture lies beside the words from 640 px and under them on phones, and staff pick
 * which one it is (S1-E11-93). The words always stay in front of the picture. It loads only near
 * the end of the page.
 * Who shows it: LandingClosing (the home page) and ClosingBlock (a landing page). What it calls:
 * nothing.
 */
import { useId, type ReactNode } from 'react';

import { cn } from '@/lib/utils';
import type { LandingClosingPicture } from '@/schemas/landingPages';

/** Where the picture lies: along the bottom, or beside the words. */
type PicturePlace = 'below' | 'beside';

/** What the band needs. */
interface ClosingBandProps {
  heading: string;
  /** The line under the heading. */
  line: ReactNode;
  /** The band's buttons, the main one first. */
  buttons: ReactNode;
  /** Where the picture lies; beside the words when left out. */
  place?: PicturePlace;
  /** Which picture; the unravelling yarn when left out, none for null (S1-E20-16). */
  picture?: LandingClosingPicture | null;
  /** The band's tint, one of the card tints ("bg-card-pink"). */
  tintClass?: string;
}

/** Each picture's file and its size in pixels, so the page keeps its room before it loads. */
const pictures: Record<LandingClosingPicture, { src: string; width: number; height: number }> = {
  unravel: { src: '/about/unravel.webp', width: 1100, height: 283 },
  paper: { src: '/landing/paper.webp', width: 420, height: 398 },
  yarn: { src: '/landing/yarn.webp', width: 400, height: 400 },
  fluff: { src: '/landing/fluff.webp', width: 400, height: 400 },
};

/** The picture's box in each place. */
const pictureBoxes: Record<PicturePlace, string> = {
  below:
    'absolute right-3 bottom-6 h-auto w-[calc(100%-24px)] max-w-none sm:right-12 sm:bottom-12 sm:w-[calc(100%-96px)]',
  beside: 'mx-auto h-auto w-[180px] sm:w-full',
};

/** The band's own box for each place of the picture. */
const bandBoxes: Record<PicturePlace, string> = {
  below: 'relative overflow-hidden px-5 pt-8 pb-18 sm:p-16',
  beside:
    'grid items-center gap-8 px-5 py-8 sm:grid-cols-[minmax(0,1fr)_200px] sm:gap-12 sm:p-10 lg:grid-cols-[minmax(0,1fr)_300px] lg:p-16',
};

/** The band's box without a picture: the words take its whole width. */
const plainBand = 'px-5 py-8 sm:p-10 lg:p-16';

/**
 * Renders the band.
 *
 * @returns the section
 */
export function ClosingBand({
  heading,
  line,
  buttons,
  place = 'beside',
  picture = 'unravel',
  tintClass = 'bg-card-pink',
}: ClosingBandProps) {
  const headingId = useId();
  const isBelow = place === 'below';
  return (
    <section
      aria-labelledby={headingId}
      className={cn('rounded-card', tintClass, picture === null ? plainBand : bandBoxes[place])}
    >
      <div className={cn('flex min-w-0 flex-col', isBelow ? 'relative z-10 gap-8' : 'gap-6')}>
        <h2
          id={headingId}
          className={cn(
            'm-0 type-title text-on-card',
            isBelow ? 'lg:max-w-[720px] lg:type-display-2' : 'lg:type-display',
          )}
        >
          {heading}
        </h2>
        {line}
        <div className="flex flex-wrap gap-3">{buttons}</div>
        {/* Room for the end of the yarn under the buttons. */}
        {isBelow && <span aria-hidden="true" className="hidden h-7 sm:block lg:h-12" />}
      </div>
      {picture !== null && (
        <img
          {...pictures[picture]}
          alt=""
          loading="lazy"
          decoding="async"
          className={pictureBoxes[place]}
        />
      )}
    </section>
  );
}

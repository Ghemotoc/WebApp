/**
 * MoodIcon: the line icon of each of the twelve moods (MOODS-1; Robert, 17 Dec 2026: "line icons"
 * for the moods; drawn by DESIGN, 18 Dec 2026, folder 05_design/board-refresh/2026-12-18_mood-icons).
 *
 * Same drawing rules as NavIcon and ActionIcon: a 24 px grid, a 1.8 px round stroke in the current
 * text colour, hidden from screen readers because the mood's name always sits beside it. Sizes:
 * 14 px in a chip, 20 px in the picker, 24 px beside a mood page's heading.
 * Who uses it: MoodPickerField (the writer's twelve chips), StoryFactChips (a story's moods) and
 * StoryListHeader (a mood page). The apps draw the same icons: scripts/contracts/app-icons.ts
 * reads `drawings` below (npm run apps:theme). A mood added later without a drawing shows none.
 */
import type { ReactNode, SVGProps } from 'react';

/** Each mood's drawing, named by its slug in camel case after "mood" (sad → moodSad). */
const drawings = {
  // Feel-good.
  moodFeelGood: (
    <>
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2.5v2.2M12 19.3v2.2M2.5 12h2.2M19.3 12h2.2M5.3 5.3l1.5 1.5M17.2 17.2l1.5 1.5M5.3 18.7l1.5-1.5M17.2 6.8l1.5-1.5" />
    </>
  ),
  // Sad.
  moodSad: (
    <>
      <path d="M7 15.5a4 4 0 0 1-.6-8 5.5 5.5 0 0 1 10.6 1.4A3.3 3.3 0 0 1 17 15.5z" />
      <path d="M8.5 18.5l-.8 2M12.5 18.5l-.8 2M16.5 18.5l-.8 2" />
    </>
  ),
  // Scary.
  moodScary: (
    <>
      <path d="M5 21V10a7 7 0 0 1 14 0v11l-2.3-1.8L14.3 21 12 19.2 9.7 21l-2.4-1.8z" />
      <path d="M10.8 14.5h2.4" />
      <g fill="currentColor" stroke="none">
        <circle cx="9.5" cy="10.5" r=".9" />
        <circle cx="14.5" cy="10.5" r=".9" />
      </g>
    </>
  ),
  // Raw.
  moodRaw: (
    <>
      <path d="M13.5 2.5 5 13.5h6l-1.5 8 8.5-11h-6z" />
    </>
  ),
  // Twisty.
  moodTwisty: (
    <>
      <path d="M3 18c4 0 5-3 6.5-6.5S12.5 5 16 5c2.5 0 4 1.8 4 4s-1.7 4-4 4c-3 0-4-2.5-5.5-5" />
      <path d="M3 6c2.5 0 3.8 1.3 5 3.2" />
      <path d="M13 15.5c1.2 1.6 2.6 2.5 5 2.5h3" />
      <path d="m18.5 15.5 2.5 2.5-2.5 2.5" />
    </>
  ),
  // Dark.
  moodDark: (
    <>
      <path d="M20.5 14.5A8.5 8.5 0 1 1 9.5 3.5a7 7 0 0 0 11 11z" />
    </>
  ),
  // Hopeful.
  moodHopeful: (
    <>
      <path d="M12 21v-9" />
      <path d="M12 12c0-3.5-2.5-6-7-6 0 3.5 2.5 6 7 6z" />
      <path d="M12 14.5c0-3.5 2.3-6 6.5-6 0 3.5-2.3 6-6.5 6z" />
      <path d="M7.5 21h9" />
    </>
  ),
  // Cosy.
  moodCosy: (
    <>
      <path d="M4.5 10.5h12v5a5 5 0 0 1-5 5h-2a5 5 0 0 1-5-5z" />
      <path d="M16.5 12h1.3a2.5 2.5 0 0 1 0 5h-1.8" />
      <path d="M8.5 3.5c-.8 1 .8 2-.1 3M12.5 3.5c-.8 1 .8 2-.1 3" />
    </>
  ),
  // Funny.
  moodFunny: (
    <>
      <circle cx="12" cy="12" r="9" />
      <path d="m7.8 9.6 1.5-1.1 1.5 1.1M13.2 9.6l1.5-1.1 1.5 1.1" />
      <path d="M7.5 13.5h9a4.5 4.5 0 0 1-9 0z" />
    </>
  ),
  // Romantic.
  moodRomantic: (
    <>
      <path d="M12 20.5s-8-4.7-8-10.6A4.4 4.4 0 0 1 12 7.3a4.4 4.4 0 0 1 8 2.6c0 5.9-8 10.6-8 10.6z" />
    </>
  ),
  // Tense.
  moodTense: (
    <>
      <path d="M3.5 17a8.5 8.5 0 1 1 17 0" />
      <path d="M12 17l5.5-4.5" />
      <circle cx="12" cy="17" r="1.2" />
      <path d="M6.2 11.2l1.1.9M12 8.5v1.4" />
      <path d="M3.5 20.5h17" />
    </>
  ),
  // Nostalgic.
  moodNostalgic: (
    <>
      <path d="M3.5 12A8.5 8.5 0 1 0 6 6" />
      <path d="M3 3.5V8h4.5" />
      <path d="M12 7.5V12l3 2" />
    </>
  ),
} as const;

/** The mood slugs that have a drawing, mapped to their drawing's name. */
const drawingNames: Readonly<Record<string, keyof typeof drawings>> = {
  feel_good: 'moodFeelGood',
  sad: 'moodSad',
  scary: 'moodScary',
  raw: 'moodRaw',
  twisty: 'moodTwisty',
  dark: 'moodDark',
  hopeful: 'moodHopeful',
  cosy: 'moodCosy',
  funny: 'moodFunny',
  romantic: 'moodRomantic',
  tense: 'moodTense',
  nostalgic: 'moodNostalgic',
};

/** What the icon needs. */
interface MoodIconProps extends Omit<SVGProps<SVGSVGElement>, 'children'> {
  /** The mood's slug (moods.slug). */
  moodSlug: string;
  /** The icon's width and height in px: 14 in a chip, 20 in the picker, 24 beside a heading. */
  size?: number;
}

/**
 * Renders one mood's line icon, or nothing for a mood with no drawing yet.
 *
 * @returns the SVG, hidden from screen readers, or null
 */
export function MoodIcon({ moodSlug, size = 24, ...svgProps }: MoodIconProps) {
  const name = drawingNames[moodSlug];
  if (name === undefined) return null;
  const drawing: ReactNode = drawings[name];
  return (
    <svg
      xmlns="http://www.w3.org/2000/svg"
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={1.8}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
      {...svgProps}
    >
      {drawing}
    </svg>
  );
}

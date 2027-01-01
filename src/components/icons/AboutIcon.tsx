/**
 * AboutIcon: the icons of the About us page (bundle ABOUT-3; board v5.8, approved by Robert, 19 Dec
 * 2026), at 20, 24 or 32 px. They are Phosphor's since S1-E16-63 (Robert, 1 Jan 2027).
 *
 * One is not: "No AI" is the older crossed-out robot, copied from Lucide (https://lucide.dev, ISC
 * license), because Phosphor has no icon that means the same. DESIGN decides if it changes.
 * Only the About page loads this set. The apps don't draw it.
 * Hidden from screen readers: the words beside it carry the meaning.
 * Who uses it: src/features/landing-pages/components/about/. What it calls: PhosphorIcon.
 */
import type { AboutLineIcon } from '@/features/landing-pages/lib/aboutLines';

import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { aboutDrawings } from './phosphor/aboutDrawings';

/**
 * The About page's icons: the ones staff name in a line, plus the page's own controls and the
 * icons of its live numbers (members, authors), which staff don't place, and three of the icon
 * cards' (S1-E20-22: an eye, a price tag, lines of text).
 */
export type AboutIconName =
  | AboutLineIcon
  | 'pause'
  | 'play'
  | 'chevron'
  | 'link'
  | 'members'
  | 'feather'
  | 'eye'
  | 'tag'
  | 'text_lines'
  | 'megaphone';

/** The three sizes Robert allows (19 Dec 2026, 16:18 UTC). */
export type AboutIconSize = 20 | 24 | 32;

/**
 * Draws the crossed-out robot of "No AI", as lines on a grid of 24.
 *
 * @returns the SVG element
 */
function NoAiIcon({ size, ...svgProps }: Omit<IconProps, 'isFilled'>) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      // As thick as Phosphor's lines: 16 on a grid of 256 is 1.5 on a grid of 24.
      strokeWidth={1.5}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
      {...svgProps}
    >
      <path d="M13.67 8H18a2 2 0 0 1 2 2v4.33" />
      <path d="M2 14h2" />
      <path d="M20 14h2" />
      <path d="M22 22 2 2" />
      <path d="M8 8H6a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h12a2 2 0 0 0 1.414-.586" />
      <path d="M9 13v2" />
      <path d="M9.67 4H12v2.33" />
    </svg>
  );
}

/**
 * Draws one About icon in the current text color.
 *
 * @param props.name - which icon
 * @param props.size - 20 (in buttons), 24 (the default) or 32 (feature tiles)
 * @returns the SVG element
 */
export function AboutIcon({
  name,
  size = 24,
  ...iconProps
}: Omit<IconProps, 'size' | 'isFilled'> & { name: AboutIconName; size?: AboutIconSize }) {
  if (name === 'no_ai') return <NoAiIcon size={size} {...iconProps} />;
  return <PhosphorIcon drawing={aboutDrawings[name]} size={size} {...iconProps} />;
}

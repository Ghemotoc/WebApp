/**
 * StoryIcon: the icons of the story page and the chapter reader (S1-E16-63). A set of its own, because
 * the reader's first download has a limit (npm run bundle:check).
 * Who uses it: ReaderIcons, the bookshelf button, ReportButton, the comments beside a paragraph and the
 * notices about copying. What it calls: PhosphorIcon.
 * Decorative: hidden from screen readers. The control around an icon has the name.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { storyDrawings } from './phosphor/storyDrawings';

/** The names of the icons StoryIcon can draw. */
export type StoryIconName = keyof typeof storyDrawings;

/**
 * Draws one icon at the size given (default 18 px) in the current text color.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @param props.isFilled - true when the icon shows that something is on
 * @returns the SVG element
 */
export function StoryIcon({ name, size = 18, ...iconProps }: IconProps & { name: StoryIconName }) {
  return <PhosphorIcon drawing={storyDrawings[name]} size={size} {...iconProps} />;
}

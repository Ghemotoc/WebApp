/**
 * NavIcon: the icons of the top bar and the phone tab bar (bundle G4 SHELL), and the sun, moon and globe
 * of the top bar's switches. Every page loads this set, the chapter reader included, so it stays short:
 * an icon that another page needs goes to ActionIcon, and one of the story page to StoryIcon.
 *
 * Each icon has a written label or an accessible name beside it. Decorative: hidden from screen readers.
 * The open tab takes the filled drawing (isFilled).
 * Who uses it: TabBar, PhoneHeader, NightModeButton, the language switch and the back links.
 * What it calls: PhosphorIcon, with the drawings that npm run icons:draw writes.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { navDrawings } from './phosphor/navDrawings';

/** The names of the icons NavIcon can draw. */
export type NavIconName = keyof typeof navDrawings;

/**
 * Draws one icon at the size given (default 22 px) in the current text color.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @param props.isFilled - true when the icon shows that something is on
 * @returns the SVG element
 */
export function NavIcon({ name, size = 22, ...iconProps }: IconProps & { name: NavIconName }) {
  return <PhosphorIcon drawing={navDrawings[name]} size={size} {...iconProps} />;
}

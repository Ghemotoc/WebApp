/**
 * ActionIcon: the icons of buttons, rows and cards on the pages behind the first download: the Creator
 * Hub, the writing page, the story page's menus, the bookshelves, messages and the public pages.
 *
 * The top bar and the reader never load this set, because it is the biggest one: they have NavIcon and
 * StoryIcon. To add an icon, put it in phosphor/icon-sets.json, with only the weights it is shown in
 * (bold under 20 px), and run npm run icons:draw.
 * Decorative: hidden from screen readers. The control around an icon has the name.
 * What it calls: PhosphorIcon.
 */
import { PhosphorIcon, type IconProps } from './PhosphorIcon';
import { actionDrawings } from './phosphor/actionDrawings';

/** The names of the icons ActionIcon can draw. */
export type ActionIconName = keyof typeof actionDrawings;

/**
 * Draws one icon at the size given (default 16 px) in the current text color.
 *
 * @param props.name - which icon
 * @param props.size - width and height in pixels
 * @param props.isFilled - true when the icon shows that something is on
 * @returns the SVG element
 */
export function ActionIcon({
  name,
  size = 16,
  ...iconProps
}: IconProps & { name: ActionIconName }) {
  return <PhosphorIcon drawing={actionDrawings[name]} size={size} {...iconProps} />;
}

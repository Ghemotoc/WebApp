/**
 * DeviceIcon: a phone, a tablet and a laptop (S1-E11-93), for the public pages' "on every device"
 * card. A set of its own, because only those pages draw them.
 * Hidden from screen readers, because words stand beside it.
 * Who uses it: PictureCardNote. What it calls: PhosphorIcon.
 */
import { PhosphorIcon } from './PhosphorIcon';
import { deviceDrawings } from './phosphor/deviceDrawings';

/** The devices this file draws. */
export type DeviceName = keyof typeof deviceDrawings;

/**
 * Draws one device at 20 px.
 *
 * @param props.name - phone, tablet or laptop
 * @returns the SVG, hidden from screen readers
 */
export function DeviceIcon({ name }: { name: DeviceName }) {
  return <PhosphorIcon drawing={deviceDrawings[name]} size={20} className="shrink-0" />;
}

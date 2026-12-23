/**
 * DeviceIcon: a phone, a tablet and a laptop as line icons (S1-E11-93), for the public pages'
 * "on every device" card. In a file of its own, because only those pages draw them and ActionIcon
 * travels with almost every page.
 * Same drawing rules as ActionIcon: a 24 px grid, a 1.8 px stroke in the current text colour,
 * hidden from screen readers because words stand beside it.
 * Who uses it: PictureCardNote. What it calls: nothing.
 */

/** Each device's drawing, in a 24 by 24 box. */
const drawings = {
  phone: (
    <>
      <rect x="7" y="2.5" width="10" height="19" rx="2" />
      <path d="M11 18.5h2" />
    </>
  ),
  tablet: (
    <>
      <rect x="4.5" y="2.5" width="15" height="19" rx="2" />
      <path d="M11 18.5h2" />
    </>
  ),
  laptop: (
    <>
      <rect x="4.5" y="5" width="15" height="11" rx="1.5" />
      <path d="M2.5 19.5h19" />
    </>
  ),
};

/** The devices this file draws. */
export type DeviceName = keyof typeof drawings;

/**
 * Draws one device at 20 px.
 *
 * @param props.name - phone, tablet or laptop
 * @returns the SVG, hidden from screen readers
 */
export function DeviceIcon({ name }: { name: DeviceName }) {
  return (
    <svg
      width={20}
      height={20}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth={1.8}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
      focusable="false"
      className="shrink-0"
    >
      {drawings[name]}
    </svg>
  );
}

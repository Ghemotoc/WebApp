/**
 * aboutTints: the card tints the About us page gives its items in turn (ABOUT-3, board v5.8):
 * sky, pink, yellow and lilac, the new look's card tints (never a cover colour; Robert, 12 Dec
 * 2026, V84).
 * Who calls it: the About sections that colour each item (numbers, name tiles, promise tiles,
 * section headings). What it calls: nothing.
 */

/** The card tints of the new look, in the board's order. */
export const aboutTints = ['bg-card-sky', 'bg-card-pink', 'bg-card-yellow', 'bg-card-lilac'];

/**
 * The tint of the item in a given place, starting again after the fourth.
 *
 * @param position - the item's place, from 0
 * @returns the class of its tint
 */
export function aboutTintOf(position: number): string {
  return aboutTints[position % aboutTints.length] ?? 'bg-card-sky';
}

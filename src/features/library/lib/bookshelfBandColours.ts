/**
 * The colours a bookshelf band takes in turn: lilac, sky and yellow (boards C01 and C06, kit
 * `.sh-lilac`, `.sh-sky`, `.sh-yellow`; Robert, 4 Dec 2026, 13:37 UTC: these colours; NEWLOOK-6).
 * A bookshelf keeps no colour of its own yet, so the band's place on the page picks it.
 * Who uses it: the Library's BookshelfBand and the profile's PublicBookshelfBand.
 */
export const bookshelfBandColours = ['bg-card-lilac', 'bg-card-sky', 'bg-card-yellow'] as const;

/**
 * The colour for the band at one place on the page.
 *
 * @param index - the band's place, from 0
 * @returns the background class
 */
export function bookshelfBandColour(index: number): string {
  return bookshelfBandColours[index % bookshelfBandColours.length] ?? bookshelfBandColours[0];
}

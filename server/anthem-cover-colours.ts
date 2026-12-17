/**
 * The cover colour of each official national anthem, from its flag (story ANTHEM-FLAGS-1).
 *
 * Kept in server/ with no imports, like link-preview-palette.ts, so the same map serves the site
 * (src/lib/anthemFlags.ts, anthemCoverColour()) and the link-preview pictures drawn by the
 * link-cards Edge Function (supabase/functions/link-cards/cards.ts, coverColourFor()), where the
 * app's "@" paths don't exist. One map means a card and the cover it shows never differ.
 * Who calls it: src/lib/anthemFlags.ts and supabase/functions/link-cards/cards.ts.
 */

/**
 * An official national anthem's cover takes the one of the twelve cover colours nearest its
 * flag's main colour (the largest area that isn't white), instead of the colour from its ID
 * (Robert, 16 Dec 2026, 20:15 to 20:16 UTC, relayed by DESIGN with boards B24, B24b and B24c,
 * canvas V1797452805-d7a9). Nearest is measured in Lab with hue weighted most, then chroma, then
 * lightness: a navy field reads as blue, a crimson one as raspberry. The map is DESIGN's,
 * 05_design/board-refresh/2026-12-16_anthem-flags/anthem-cover-colours.json (pick-anthem-colour.py
 * beside it), Afghanistan's Republic flag included (green).
 * Each colour lists its countries' two-letter codes run together, which keeps the first load
 * small (a lookup object of 204 keys would cost about a kilobyte more).
 */
export const anthemColourCodes: Readonly<Record<string, string>> = {
  ink: 'AOBEDEEGFRKEKRLYPAPGSD',
  violet: '',
  raspberry: 'JPLRLVNPPLQATHUS',
  coral:
    'AGALAMATBHBYCACHCLCNCZDKDOERESFOGBGDGEGIGLGNHRIDIQKGKIKPLALBLILUMAMCMDMEMGMKMNMTMUMVMWMXMYNENLNOOMPEPYRSSCSGSISKSXTLTNTOTRTTTWVNWSYE',
  orange: 'CICY',
  yellow: 'ADBNBOBTCFCMCOECGWLKLTMMMZNUTDUAUGVAVCVE',
  green:
    'AEAFBDBFBGBIBJBRCGDJDMDZETGAGHGMGQGYHUIEINIRITJMJOKMKNKWLSMLMRNANGPKPSSASBSLSNSRSSSTSYTGTJTMTZUZVUZAZMZW',
  turquoise: '',
  sky: 'ARAWAZBSBWEEFJFMGTKZLCPWRWSESMSOTV',
  blue: 'AUBABBBZCDCKCRCUCVCWFIGRHNHTILKHMHNINRNZPHRORUSVSZUYXK',
  lilac: 'IS',
  pink: '',
};

/**
 * The cover colour of an official national anthem, from its flag's main colour.
 *
 * @param countryCode - an ISO 3166 code, any case
 * @returns the name of one of the twelve, or null for a country with no flag file (its cover keeps the colour
 *   from its ID)
 */
export function anthemCoverColourName(countryCode: string): string | null {
  const code = countryCode.toUpperCase();
  // Step 1: each list holds whole two-letter codes, so only an even place counts as a match.
  for (const [colour, codes] of Object.entries(anthemColourCodes)) {
    for (let place = 0; place < codes.length; place += 2) {
      if (codes.slice(place, place + 2) === code) return colour;
    }
  }
  // Step 2: not in the map: the ordinary colour stays.
  return null;
}

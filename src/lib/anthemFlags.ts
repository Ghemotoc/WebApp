/**
 * The flags an official national anthem shows on its cover and story page (story ANTHEM-FLAGS-1;
 * Robert, 16 Dec 2026, 19:39 UTC: "the flag of the country on them, but only for the official
 * national anthems"; boards B24 and B24b, canvas V1797450191-ce44).
 *
 * The files are our own copies in public/flags/<code>.svg, never hotlinked from Wikimedia Commons;
 * each file's Commons page and licence are in public/flags/credits.json. A country is here only
 * when its file is: a country without one draws the ordinary cover, never a guessed flag.
 * Afghanistan shows the Islamic Republic's flag (2013 to 2021), never the Taliban's: Robert, 16 Dec
 * 2026, 19:42 UTC, chose the Republic's anthem, Milli Surood ("I want this political stance").
 * Who calls it: coverLookOf() (src/components/covers/automaticCover.ts) for the cover, and the
 * story page (StoryHero, the About this edition rows) for the line under the author.
 */
import type { NewLookColourKey } from '@/components/covers/coverDesigns';

/**
 * Each flag's own shape, width divided by height, read from its Commons file, so the cover keeps
 * the flag's real proportions (Nepal 0.82, Switzerland 1, most 1.5 or 2).
 */
export const anthemFlagRatios: Readonly<Record<string, number>> = {
  AD: 1.429,
  AE: 2.0,
  AF: 1.5,
  AG: 1.5,
  AL: 1.4,
  AM: 2.0,
  AO: 1.5,
  AR: 1.6,
  AT: 1.5,
  AU: 2.0,
  AW: 1.5,
  AZ: 2.0,
  BA: 2.0,
  BB: 1.5,
  BD: 1.668,
  BE: 1.154,
  BF: 1.5,
  BG: 1.667,
  BH: 1.667,
  BI: 1.667,
  BJ: 1.5,
  BN: 2.0,
  BO: 1.467,
  BR: 1.429,
  BS: 2.0,
  BT: 1.5,
  BW: 1.5,
  BY: 2.0,
  BZ: 1.667,
  CA: 2.0,
  CD: 1.333,
  CF: 1.5,
  CG: 1.5,
  CH: 1.0,
  CI: 1.501,
  CK: 2.0,
  CL: 1.5,
  CM: 1.5,
  CN: 1.5,
  CO: 1.5,
  CR: 1.667,
  CU: 2.0,
  CV: 1.7,
  CW: 1.5,
  CY: 1.5,
  CZ: 1.5,
  DE: 1.667,
  DJ: 1.5,
  DK: 1.323,
  DM: 2.0,
  DO: 1.5,
  DZ: 1.5,
  EC: 1.5,
  EE: 1.571,
  EG: 1.5,
  ER: 2.0,
  ES: 1.5,
  ET: 2.0,
  FI: 1.636,
  FJ: 2.0,
  FM: 1.9,
  FO: 1.375,
  FR: 1.5,
  GA: 1.333,
  GB: 1.667,
  GD: 1.667,
  GE: 1.5,
  GH: 1.5,
  GI: 2.0,
  GL: 1.5,
  GM: 1.5,
  GN: 1.5,
  GQ: 1.5,
  GR: 1.5,
  GT: 1.6,
  GW: 2.0,
  GY: 1.667,
  HN: 2.0,
  HR: 2.0,
  HT: 1.667,
  HU: 2.0,
  ID: 1.5,
  IE: 2.0,
  IL: 1.375,
  IN: 1.5,
  IQ: 1.5,
  IR: 1.75,
  IS: 1.389,
  IT: 1.5,
  JM: 2.0,
  JO: 2.0,
  JP: 1.5,
  KE: 1.5,
  KG: 1.667,
  KH: 1.562,
  KI: 2.0,
  KM: 1.667,
  KN: 1.5,
  KP: 1.65,
  KR: 1.5,
  KW: 2.0,
  KZ: 2.0,
  LA: 1.5,
  LB: 1.5,
  LC: 2.0,
  LI: 1.667,
  LK: 2.0,
  LR: 1.9,
  LS: 1.5,
  LT: 1.667,
  LU: 1.668,
  LV: 2.0,
  LY: 2.0,
  MA: 1.5,
  MC: 1.25,
  MD: 2.0,
  ME: 2.0,
  MG: 1.5,
  MH: 1.9,
  MK: 2.0,
  ML: 1.5,
  MM: 1.5,
  MN: 2.0,
  MR: 1.5,
  MT: 1.5,
  MU: 1.5,
  MV: 1.5,
  MW: 1.5,
  MX: 1.75,
  MY: 2.0,
  MZ: 1.5,
  NA: 1.5,
  NE: 1.167,
  NG: 2.0,
  NI: 1.667,
  NL: 1.5,
  NO: 1.376,
  NP: 0.82,
  NR: 2.0,
  NU: 2.0,
  NZ: 2.0,
  OM: 1.75,
  PA: 1.5,
  PE: 1.5,
  PG: 1.333,
  PH: 2.0,
  PK: 1.5,
  PL: 1.6,
  PS: 2.0,
  PW: 1.6,
  PY: 1.818,
  QA: 2.545,
  RO: 1.5,
  RS: 1.5,
  RU: 1.5,
  RW: 1.5,
  SA: 1.5,
  SB: 2.0,
  SC: 2.0,
  SD: 2.0,
  SE: 1.6,
  SG: 1.5,
  SI: 2.0,
  SK: 1.5,
  SL: 1.5,
  SM: 1.333,
  SN: 1.5,
  SO: 1.5,
  SR: 1.5,
  SS: 2.0,
  ST: 2.0,
  SV: 1.772,
  SX: 1.5,
  SY: 1.5,
  SZ: 1.5,
  TD: 1.5,
  TG: 1.5,
  TH: 1.5,
  TJ: 2.0,
  TL: 2.0,
  TM: 1.5,
  TN: 1.5,
  TO: 2.0,
  TR: 1.5,
  TT: 1.667,
  TV: 2.0,
  TW: 1.5,
  TZ: 1.5,
  UA: 1.5,
  UG: 1.5,
  US: 1.9,
  UY: 1.501,
  UZ: 2.0,
  VA: 1.0,
  VC: 1.5,
  VE: 1.5,
  VN: 1.5,
  VU: 1.667,
  WS: 2.0,
  XK: 1.4,
  YE: 1.5,
  ZA: 1.5,
  ZM: 1.5,
  ZW: 2.0,
};

/**
 * Whether a country has a flag file.
 *
 * @param countryCode - the ISO 3166 code, any case; null or undefined for a work with none
 * @returns true when public/flags holds its flag
 */
export function hasAnthemFlag(countryCode: string | null | undefined): countryCode is string {
  if (countryCode === null || countryCode === undefined) return false;
  return Object.prototype.hasOwnProperty.call(anthemFlagRatios, countryCode.toUpperCase());
}

/**
 * The address of a country's flag file, on this site (never Commons).
 *
 * @param countryCode - an ISO 3166 code that hasAnthemFlag() accepted
 * @returns the path, such as /flags/ro.svg
 */
export function anthemFlagAddress(countryCode: string): string {
  return `/flags/${countryCode.toLowerCase()}.svg`;
}

/**
 * A flag's width divided by its height.
 *
 * @param countryCode - an ISO 3166 code that hasAnthemFlag() accepted
 * @returns the ratio, 1.5 when unknown (the commonest shape)
 */
export function anthemFlagRatio(countryCode: string): number {
  return anthemFlagRatios[countryCode.toUpperCase()] ?? 1.5;
}

/**
 * An official national anthem's cover takes the one of the twelve cover colours nearest its
 * flag's main colour (the largest area that isn't white), instead of the colour from its ID
 * (Robert, 16 Dec 2026, 20:15 to 20:16 UTC, relayed by DESIGN with boards B24, B24b and B24c,
 * canvas V1797452805-d7a9). Nearest is measured in Lab with hue weighted most, then chroma, then
 * lightness: a navy field reads as blue, a crimson one as raspberry. The map is DESIGN's,
 * 05_design/board-refresh/2026-12-16_anthem-flags/anthem-cover-colours.json (pick-anthem-colour.py
 * beside it); Afghanistan's Republic flag was added here with the same script (ink).
 * Each colour lists its countries' two-letter codes run together, which keeps the first load
 * small (a lookup object of 204 keys would cost about a kilobyte more).
 */
const anthemColourCodes: Readonly<Record<NewLookColourKey, string>> = {
  ink: 'AFAOBEDEEGFRKEKRLYPAPGSD',
  violet: '',
  raspberry: 'JPLRLVNPPLQATHUS',
  coral:
    'AGALAMATBHBYCACHCLCNCZDKDOERESFOGBGDGEGIGLGNHRIDIQKGKIKPLALBLILUMAMCMDMEMGMKMNMTMUMVMWMXMYNENLNOOMPEPYRSSCSGSISKSXTLTNTOTRTTTWVNWSYE',
  orange: 'CICY',
  yellow: 'ADBNBOBTCFCMCOECGWLKLTMMMZNUTDUAUGVAVCVE',
  green:
    'AEBDBFBGBIBJBRCGDJDMDZETGAGHGMGQGYHUIEINIRITJMJOKMKNKWLSMLMRNANGPKPSSASBSLSNSRSSSTSYTGTJTMTZUZVUZAZMZW',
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
 * @returns one of the twelve, or null for a country with no flag file (its cover keeps the colour
 *   from its ID)
 */
export function anthemCoverColour(countryCode: string): NewLookColourKey | null {
  const code = countryCode.toUpperCase();
  // Step 1: each list holds whole two-letter codes, so only an even place counts as a match.
  for (const [colour, codes] of Object.entries(anthemColourCodes)) {
    for (let place = 0; place < codes.length; place += 2) {
      if (codes.slice(place, place + 2) === code) return colour as NewLookColourKey;
    }
  }
  // Step 2: not in the map: the ordinary colour stays.
  return null;
}

/**
 * The drawn cover designs: the twelve cover colours of the website new look, the patterns, and the
 * older colours kept only so a cover saved before the move still draws (story S1-E3-01; bundle
 * NEWLOOK-1b).
 *
 * The twelve (Robert, canvas comments 4 Dec 2026, 19:00 UTC: "vibrant, never muted or dusty";
 * "yes" to sending them to the Builder at 19:39 UTC; handover doc, Rules › Cover colours, board
 * Q01-Covers): Ink, Violet, Raspberry, Coral, Orange, Yellow, Green, Turquoise, Sky, Blue, Lilac
 * and Pink, in the picker's order. Five are dark and take white words, seven are light and take
 * Revolver #2A0E33 words, every pair at 5:1 or more. Writers pick from all twelve, and a classic
 * takes one of the twelve from its story ID (the colour map, approved 4 Dec 2026, 21:13 UTC).
 *
 * The older colours (the 9 a writer picked and the 6 only classics used, 26 Nov 2026) move to the
 * twelve by the approved map (legacyColourMap below) in migration …_newlook_1b_cover_map.sql.
 * Until that migration runs, a story saved with one of them still draws in its old colour, so the
 * keys whose names are not reused (plum, gold, blush, sage, paper and the six classic ones) stay
 * in coverPalette with their old values. Ink, Violet, Sky and Lilac keep their names with the new
 * values. Nobody can pick an old colour any more: the picker, the form's schema and the
 * database's check offer only the twelve.
 *
 * The three painted classic backdrops (Luceafărul, The Raven, Goblin Market) are gone: Robert,
 * 4 Dec 2026, 21:13 UTC, those classics take one of the twelve from their ID like every other.
 * Their keys stay readable here only as plain covers until the migration moves them.
 *
 * Where the values come from: design/boards/newlook/Q01-Covers.dc.html and the handover's Rules
 * tab, copied, not guessed. The pattern artwork is drawn on a 100 × 160 (5:8) canvas, sliced to the
 * 2:3 cover (CALM-4), so tiles, previews and cards match exactly.
 * Who uses it: DrawnCover (the drawing), DrawnCoverPicker and CoverColourSwatches (the choices,
 * src/features/writing/), the zod schema (src/schemas/story.ts), link previews
 * (server/link-preview-palette.ts, kept equal by linkPreviewPalette.test.ts) and the database
 * constraints, which list the same keys.
 * What it calls: src/lib/contrast.ts to pick dark or light title text. The pattern shapes live in
 * coverArtwork.ts, so screens that only read keys and colours (the chapter reader) don't load them.
 */
import { contrastRatio } from '@/lib/contrast';

/**
 * The twelve new-look cover colours, in the picker's order (Rules › Cover colours). Ink draws
 * #3A1547 at night through the --cover-ink token, so it stands off the black page (board Q01n);
 * every other colour is the same by day and at night.
 */
export const newLookCoverPalette = {
  ink: '#2A0E33',
  violet: '#8E1AE7',
  raspberry: '#CA064B',
  coral: '#FF6B4A',
  orange: '#FF8A1F',
  yellow: '#F5C700',
  green: '#00804F',
  turquoise: '#11D8C6',
  sky: '#B4E8FF',
  blue: '#1C51FF',
  lilac: '#C8A6FF',
  pink: '#FFD3F0',
} as const;

/**
 * The palette before the new look: the writer's 9, then the 6 classic colours (S1-E3-01,
 * 16 Oct 2026; classic covers, 26 Nov 2026). Covers no longer use it for new choices; the avatar
 * beads and the quote card colour field still read their own colours from it, because those are
 * not covers and keep their look until their own bundle.
 */
export const legacyCoverPalette = {
  plum: '#481C5F',
  ink: '#26142E',
  violet: '#672786',
  gold: '#E6C24C',
  lilac: '#E9DDF0',
  blush: '#F6D3DC',
  sky: '#D7E6F2',
  sage: '#C9D8BF',
  paper: '#FAF8F5',
  crimson: '#9F1239',
  seaglass: '#0F766E',
  peach: '#C2412D',
  pistachio: '#4D7C0F',
  candy: '#C0266D',
  linkblue: '#3D4290',
} as const;

/** The older colour keys whose names the new look does not reuse. */
type RetiredColourKey = Exclude<keyof typeof legacyCoverPalette, keyof typeof newLookCoverPalette>;

/**
 * Every colour a cover can draw: the twelve, then the retired keys with their old values, so a
 * cover saved before the move draws as it did until the migration renames it.
 */
export const coverPalette: Record<keyof typeof newLookCoverPalette | RetiredColourKey, string> = {
  ...newLookCoverPalette,
  plum: legacyCoverPalette.plum,
  gold: legacyCoverPalette.gold,
  blush: legacyCoverPalette.blush,
  sage: legacyCoverPalette.sage,
  paper: legacyCoverPalette.paper,
  crimson: legacyCoverPalette.crimson,
  seaglass: legacyCoverPalette.seaglass,
  peach: legacyCoverPalette.peach,
  pistachio: legacyCoverPalette.pistachio,
  candy: legacyCoverPalette.candy,
  linkblue: legacyCoverPalette.linkblue,
};

/** One of the palette keys: a new-look colour or a retired one. */
export type CoverColourKey = keyof typeof coverPalette;

/** One of the twelve new-look colours. */
export type NewLookColourKey = keyof typeof newLookCoverPalette;

/** Every palette key, the twelve first; used to check a colour the database sends. */
export const coverColourKeys = Object.keys(coverPalette) as CoverColourKey[];

/** The twelve colours a writer can pick, in the order the swatches show them (Rules tab). */
export const writerColourKeys = Object.keys(newLookCoverPalette) as NewLookColourKey[];

/**
 * The colours a classic's cover takes: the twelve without the strong blue, which stood out in a
 * row of covers (S1-E20-06). The database picks one from the story's ID (classic_cover_colour()).
 * Writers can still pick blue for their own story.
 */
export const classicCoverColourKeys: readonly NewLookColourKey[] = writerColourKeys.filter(
  (key) => key !== 'blue',
);

/**
 * The approved map from each older colour to its new-look colour (handover Rules tab, "How each
 * live colour moves", nearest by CIEDE2000; approved 4 Dec 2026, 21:13 UTC). The migration applies
 * the same map in SQL; the writer's form uses it so a story saved before the move opens with the
 * colour it will become.
 */
export const legacyColourMap: Record<keyof typeof legacyCoverPalette, NewLookColourKey> = {
  plum: 'ink',
  ink: 'ink',
  violet: 'violet',
  gold: 'yellow',
  lilac: 'pink',
  blush: 'pink',
  sky: 'sky',
  sage: 'sky',
  paper: 'sky',
  crimson: 'raspberry',
  seaglass: 'green',
  peach: 'coral',
  pistachio: 'green',
  candy: 'raspberry',
  linkblue: 'blue',
};

/**
 * The colour a writer's picker shows for a stored key: a new-look key as it is, a retired key by
 * the approved map. Ink, Violet, Sky and Lilac are already new-look keys, so they stay.
 *
 * @param key - the stored palette key
 * @returns one of the twelve
 */
export function pickableColourFor(key: CoverColourKey): NewLookColourKey {
  if (key in newLookCoverPalette) return key as NewLookColourKey;
  return legacyColourMap[key as RetiredColourKey];
}

/**
 * The design keys. The twelve plain colours first, then the patterns (the first 7, G9c's three
 * and the brand page's three), then the retired plain designs, kept only so a story saved before
 * the move still draws until the migration renames it.
 */
export const coverDesignKeys = [
  'ink',
  'violet',
  'raspberry',
  'coral',
  'orange',
  'yellow',
  'green',
  'turquoise',
  'sky',
  'blue',
  'lilac',
  'pink',
  'stripes',
  'dots',
  'grid',
  'waves',
  'starry',
  'sparkles',
  'twotone',
  'arches',
  'rings',
  'forestwaves',
  'blushdots',
  'skylines',
  'goldgrid',
  'plum',
  'gold',
  'blush',
  'sage',
  'paper',
  'crimson',
  'seaglass',
  'peach',
  'pistachio',
  'candy',
  'linkblue',
  'classic_luceafarul',
  'classic_the_raven',
  'classic_goblin_market',
] as const;

/** One of the design keys. */
export type CoverDesignKey = (typeof coverDesignKeys)[number];

/** How a design is drawn: a plain colour, or one of the pattern kinds. */
export type CoverDesignKind =
  | 'plain'
  | 'stripes'
  | 'dots'
  | 'grid'
  | 'waves'
  | 'starry'
  | 'sparkles'
  | 'twotone'
  | 'arches'
  | 'rings'
  | 'forestwaves'
  | 'blushdots'
  | 'skylines'
  | 'goldgrid';

/** What the app knows about one design. */
export interface CoverDesign {
  key: CoverDesignKey;
  kind: CoverDesignKind;
  /** The default background and accent: the board's, moved to the twelve by the approved map. */
  background: CoverColourKey;
  accent: CoverColourKey;
  /**
   * True for the designs added after the first 16 (G9c's three and the brand page's three), so the
   * picker can say so; automatic covers never pick them, so existing covers keep their look.
   */
  isNew?: boolean;
  /**
   * True for the designs from before the new look: never offered, never picked automatically,
   * drawn only for a story saved before the migration renames it.
   */
  isRetired?: boolean;
}

/**
 * A plain design in one colour, with Revolver ink as its accent rule (the accent is only the short
 * rule under a Big title on a plain cover).
 *
 * @param key - the colour key, which is also the design key
 * @param isRetired - true for a colour from before the new look
 * @returns the design
 */
function plainDesign(key: CoverColourKey & CoverDesignKey, isRetired = false): CoverDesign {
  const accent: CoverColourKey = key === 'ink' ? 'yellow' : 'ink';
  return isRetired
    ? { key, kind: 'plain', background: key, accent, isRetired }
    : { key, kind: 'plain', background: key, accent };
}

/**
 * The designs with their default colours. The patterns keep the colours the board gave them,
 * moved to the twelve by the approved map (plum and ink to Ink, gold to Yellow, lilac and blush to
 * Pink, sage and paper to Sky).
 */
export const coverDesigns: readonly CoverDesign[] = [
  ...writerColourKeys.map((key) => plainDesign(key)),
  { key: 'stripes', kind: 'stripes', background: 'ink', accent: 'yellow' },
  { key: 'dots', kind: 'dots', background: 'pink', accent: 'violet' },
  { key: 'grid', kind: 'grid', background: 'sky', accent: 'pink' },
  { key: 'waves', kind: 'waves', background: 'sky', accent: 'violet' },
  { key: 'starry', kind: 'starry', background: 'ink', accent: 'yellow' },
  { key: 'sparkles', kind: 'sparkles', background: 'sky', accent: 'violet' },
  { key: 'twotone', kind: 'twotone', background: 'pink', accent: 'ink' },
  { key: 'arches', kind: 'arches', background: 'ink', accent: 'violet', isNew: true },
  { key: 'rings', kind: 'rings', background: 'violet', accent: 'pink', isNew: true },
  { key: 'forestwaves', kind: 'forestwaves', background: 'sky', accent: 'ink', isNew: true },
  { key: 'blushdots', kind: 'blushdots', background: 'pink', accent: 'ink', isNew: true },
  { key: 'skylines', kind: 'skylines', background: 'sky', accent: 'violet', isNew: true },
  { key: 'goldgrid', kind: 'goldgrid', background: 'yellow', accent: 'sky', isNew: true },
  // Retired plain colours: drawn in their old colour until the migration renames them.
  ...(['plum', 'gold', 'blush', 'sage', 'paper'] as const).map((key) => plainDesign(key, true)),
  ...(['crimson', 'seaglass', 'peach', 'pistachio', 'candy', 'linkblue'] as const).map((key) =>
    plainDesign(key, true),
  ),
  // The three painted classics: their backdrops are gone (Robert, 4 Dec 2026, 21:13 UTC); until
  // the migration gives them a colour from their ID, they draw as plain plum, the colour that
  // was under each backdrop.
  ...(['classic_luceafarul', 'classic_the_raven', 'classic_goblin_market'] as const).map(
    (key): CoverDesign => ({
      key,
      kind: 'plain',
      background: 'plum',
      accent: 'ink',
      isRetired: true,
    }),
  ),
];

/** The 25 designs a writer can pick: the twelve colours and the 13 patterns. */
export const writerCoverDesigns: readonly CoverDesign[] = coverDesigns.filter(
  (design) => design.isRetired !== true,
);

/** The writer's 25 design keys, for the story form's schema. */
export const writerCoverDesignKeys = writerCoverDesigns.map((design) => design.key) as [
  CoverDesignKey,
  ...CoverDesignKey[],
];

/**
 * The design a writer's picker shows for a stored design key: a writer design as it is, a retired
 * plain colour by the approved map, and a painted classic's backdrop as Ink.
 *
 * @param key - the stored design key
 * @returns a key the writer can pick
 */
export function pickableDesignFor(key: CoverDesignKey): CoverDesignKey {
  if (writerCoverDesignKeys.includes(key)) return key;
  if (key in legacyColourMap) return legacyColourMap[key as keyof typeof legacyColourMap];
  return 'ink';
}

/**
 * The three looks a drawn cover can have (bundle CALM-4, the simplified design's cover kinds):
 * Label (the pattern with a paper label near the top), Big title (the title large on a plain
 * colour) and Initial (one big letter in the accent, cropped by the edge). The two other kinds,
 * Picture and Custom, are uploads, drawn by StoryCoverArt. The database column is
 * stories.cover_style (migration …_calm4_cover_styles.sql).
 */
export type DrawnCoverStyle = 'label' | 'big_title' | 'initial';

/**
 * The fonts a writer can pick for the title on a cover (CALM-4): Literata (reading, the default),
 * Funnel Display (display), Inter (sans) or Playwrite Cuba (hand). stories.cover_title_font.
 */
export type CoverTitleFont = 'reading' | 'display' | 'sans' | 'hand';

/** A writer's drawn cover choice, as stored on the story. */
export interface DrawnCoverChoice {
  design: CoverDesignKey;
  background: CoverColourKey;
  accent: CoverColourKey;
  /** The look (CALM-4); Label when left out, which is how every cover looked before. */
  style?: DrawnCoverStyle;
  /** The title's font (CALM-4); Literata when left out. */
  titleFont?: CoverTitleFont;
  /**
   * An official national anthem's country (ISO 3166, capitals), whose flag the cover draws under
   * the words (ANTHEM-FLAGS-1, board B24); left out on every other cover.
   */
  flag?: string;
}

/**
 * Finds a design by key.
 *
 * @param key - one of the 31 keys
 * @returns the design
 * Errors: throws when the key is unknown, which only a bug can cause (the schema and the database
 *   both check the key).
 */
export function coverDesignByKey(key: CoverDesignKey): CoverDesign {
  const design = coverDesigns.find((candidate) => candidate.key === key);
  if (design === undefined) throw new Error(`Unknown cover design "${key}".`);
  return design;
}

/**
 * The board default colours for a design, as a complete choice.
 *
 * @param key - the design key
 * @returns the design with its default background and accent
 */
export function defaultChoiceFor(key: CoverDesignKey): DrawnCoverChoice {
  const design = coverDesignByKey(key);
  return { design: key, background: design.background, accent: design.accent };
}

/**
 * The two title colours; whichever contrasts more with the surface is used: Revolver #2A0E33 on
 * the seven light colours and white on the five dark ones (Rules › Cover colours, board Q01;
 * NEWLOOK-1b, replacing the cream #FBF7EC of 23 Nov 2026).
 */
const darkText = '#2A0E33';
const lightText = '#FFFFFF';

/** The paper behind the title on the busiest patterns, the label's paper (board Q01). */
const paperFill = '#FFFDF8';

/**
 * Picks dark or light title text for a surface colour, so the title always reads at 4.5:1
 * (S1-E3-01 acceptance criterion; every one of the twelve clears 5:1 with one of the two).
 *
 * @param surfaceHex - the colour the title sits on
 * @returns '#2A0E33' or '#FFFFFF'
 */
export function titleColourOn(surfaceHex: string): string {
  return contrastRatio(surfaceHex, darkText) >= contrastRatio(surfaceHex, lightText)
    ? darkText
    : lightText;
}

/**
 * Says whether a cover's words are white, so the Initial's big letter can take its board
 * strength (NEWLOOK-1b, board Q01: 32% in white, 14% in dark ink).
 *
 * @param surfaceHex - the cover's background
 * @returns true when the words drawn on it are white
 */
export function coverWordsAreLight(surfaceHex: string): boolean {
  return titleColourOn(surfaceHex) === lightText;
}

/** What the accent colours on a design: the line under the title, the bottom band or the pattern. */
export type CoverAccentPart = 'line' | 'band' | 'pattern';

/**
 * Says what the accent colour paints on a design, so the form can explain it.
 *
 * @param kind - the design kind
 * @returns 'line' for plain designs, 'band' for two-tone, 'pattern' for the rest
 */
export function coverAccentPart(kind: CoverDesignKind): CoverAccentPart {
  if (kind === 'plain') return 'line';
  if (kind === 'twotone') return 'band';
  return 'pattern';
}

/**
 * Where the title sits on a design: on the background itself (plain designs only), or on a solid
 * box that hides the pattern behind the words. Busy patterns (dots and waves) use a paper box, as
 * the board draws them; two-tone uses its accent band's colour; the other patterns (stripes,
 * grid, starry, sparkles, G9c's arches, rings and forest waves, and the brand page's blush dots,
 * sky lines and gold grid) use the background colour.
 * Why every pattern has a box (bundle FIXES-1b; Robert, 5 Nov 2026): on the grid design the lines
 * ran straight through the title, and when they were the title's colour the title couldn't be
 * read; on two-tone a long title grew above the band onto a background it wasn't coloured for.
 * With a solid box, the title is always read against one colour, at 4.5:1 or more.
 *
 * @param choice - the design and colours
 * @returns the title box fill (null when the title sits straight on a plain background) and the
 *   colour the title is read against
 */
export function titleSurfaceFor(choice: DrawnCoverChoice): {
  boxFill: string | null;
  surface: string;
} {
  const { kind } = coverDesignByKey(choice.design);
  const background = coverPalette[choice.background];
  const accent = coverPalette[choice.accent];
  if (kind === 'plain') return { boxFill: null, surface: background };
  if (kind === 'dots' || kind === 'waves') return { boxFill: paperFill, surface: paperFill };
  if (kind === 'twotone') return { boxFill: accent, surface: accent };
  return { boxFill: background, surface: background };
}

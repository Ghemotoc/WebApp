/**
 * Every foreground and background token pair the interface uses, with the contrast it must
 * reach (story S1-E1-03; WCAG 2.2 AA).
 *
 * Who reads it: scripts/token-contrast.test.ts checks each pair by day and at night, for members
 * and for the staff area, and the
 * /design page shows each pair with its ratio. When a component starts using a new pair of
 * tokens, add it here so CI checks it.
 * Minimums: 4.5 for text (WCAG 1.4.3), 3 for interface parts such as field borders, chip borders
 * and the focus ring (WCAG 1.4.11).
 */

/** One pair of tokens (CSS variable names without the leading "--"). */
export interface ContrastPair {
  foreground: string;
  background: string;
  minimumRatio: 4.5 | 3;
  /** Where the pair appears, so a failure is easy to trace. */
  usedFor: string;
}

/** Text on the page and on cards. */
const textPairs: ContrastPair[] = [
  { foreground: 'ink', background: 'paper', minimumRatio: 4.5, usedFor: 'body text' },
  { foreground: 'ink', background: 'surface', minimumRatio: 4.5, usedFor: 'text on cards' },
  { foreground: 'ink', background: 'tint', minimumRatio: 4.5, usedFor: 'chip hover' },
  { foreground: 'ink', background: 'panel', minimumRatio: 4.5, usedFor: 'text on warm panels' },
  { foreground: 'heading', background: 'paper', minimumRatio: 4.5, usedFor: 'headings' },
  { foreground: 'heading', background: 'surface', minimumRatio: 4.5, usedFor: 'card headings' },
  { foreground: 'heading', background: 'tint', minimumRatio: 4.5, usedFor: 'chip text on hover' },
  { foreground: 'body', background: 'paper', minimumRatio: 4.5, usedFor: 'secondary text' },
  { foreground: 'body', background: 'surface', minimumRatio: 4.5, usedFor: 'card blurbs' },
  { foreground: 'meta', background: 'paper', minimumRatio: 4.5, usedFor: 'dates and captions' },
  { foreground: 'meta', background: 'surface', minimumRatio: 4.5, usedFor: 'card meta lines' },
  { foreground: 'meta', background: 'panel', minimumRatio: 4.5, usedFor: 'ad slot text' },
  { foreground: 'eyebrow', background: 'paper', minimumRatio: 4.5, usedFor: 'eyebrow labels' },
  { foreground: 'eyebrow', background: 'surface', minimumRatio: 4.5, usedFor: 'eyebrows on cards' },
  { foreground: 'link', background: 'paper', minimumRatio: 4.5, usedFor: 'links' },
  { foreground: 'ink', background: 'hero', minimumRatio: 4.5, usedFor: 'a band (S1-E20-01)' },
  { foreground: 'link', background: 'hero', minimumRatio: 4.5, usedFor: 'links on a band' },
  {
    foreground: 'on-card',
    background: 'card-sky',
    minimumRatio: 4.5,
    usedFor: 'words on Home’s New chapter block',
  },
  {
    foreground: 'on-card',
    background: 'card-yellow',
    minimumRatio: 4.5,
    usedFor: 'words on Home’s Writing card',
  },
  {
    foreground: 'on-card',
    background: 'card-pink',
    minimumRatio: 4.5,
    usedFor: 'words on the landing’s Together band',
  },
  {
    foreground: 'on-card',
    background: 'card-lilac',
    minimumRatio: 4.5,
    usedFor: 'words on a lilac Tint card (S1-E20-08a)',
  },
  {
    foreground: 'on-card',
    background: 'card-green',
    minimumRatio: 4.5,
    usedFor: 'words on About us’s vision card',
  },
  {
    foreground: 'accent',
    background: 'card-pink',
    minimumRatio: 4.5,
    usedFor: '“See more” in a box of writing prompts',
  },
  {
    foreground: 'accent',
    background: 'card-green',
    minimumRatio: 4.5,
    usedFor: '“See more” in a box of writing prompts',
  },
  {
    foreground: 'accent',
    background: 'card-sky',
    minimumRatio: 4.5,
    usedFor: '“See more” in a box of writing prompts',
  },
  {
    foreground: 'on-footer',
    background: 'value-fade-raspberry-deep',
    minimumRatio: 4.5,
    usedFor: 'words on About us’s first value photo',
  },
  {
    foreground: 'on-footer',
    background: 'value-fade-violet-deep',
    minimumRatio: 4.5,
    usedFor: 'words on About us’s second value photo',
  },
  {
    foreground: 'on-footer',
    background: 'value-fade-blue-deep',
    minimumRatio: 4.5,
    usedFor: 'words on About us’s third value photo',
  },
  // The UN goals' cards. Goal 5 is left out: white on its official colour is 3.8:1, and Robert
  // chose that flat colour for the one card (22 Dec 2026, 20:33 UTC).
  { foreground: 'on-footer', background: 'sdg-4', minimumRatio: 4.5, usedFor: 'UN goal 4’s card' },
  { foreground: 'on-footer', background: 'sdg-8', minimumRatio: 4.5, usedFor: 'UN goal 8’s card' },
  {
    foreground: 'on-footer',
    background: 'sdg-10',
    minimumRatio: 4.5,
    usedFor: 'UN goal 10’s card',
  },
  {
    foreground: 'on-footer',
    background: 'sdg-16',
    minimumRatio: 4.5,
    usedFor: 'UN goal 16’s card',
  },
  {
    foreground: 'on-footer',
    background: 'footer-band',
    minimumRatio: 4.5,
    usedFor: 'footer words and links',
  },
  {
    foreground: 'story-ink',
    background: 'guide-paper',
    minimumRatio: 4.5,
    usedFor: 'the scene on a writing guide’s card (S1-E11-126)',
  },
  {
    foreground: 'meta',
    background: 'guide-paper',
    minimumRatio: 4.5,
    usedFor: 'the small words on a writing guide’s scene card (S1-E11-126)',
  },
  {
    foreground: 'on-card',
    background: 'guide-mark',
    minimumRatio: 4.5,
    usedFor: 'a marked phrase in a writing guide’s scene (S1-E11-126)',
  },
  {
    foreground: 'on-footer',
    background: 'guide-number',
    minimumRatio: 4.5,
    usedFor: 'the number of a note in a writing guide (S1-E11-126)',
  },
  {
    foreground: 'guide-band-point',
    background: 'footer-band',
    minimumRatio: 4.5,
    usedFor: 'the point that stands out in a guide’s exercise (S1-E11-126)',
  },
  {
    foreground: 'bug-tab-ink',
    background: 'paper',
    minimumRatio: 4.5,
    usedFor: 'the Report a bug tab',
  },
  {
    foreground: 'on-plum',
    background: 'plum-from',
    minimumRatio: 4.5,
    usedFor: 'main button text, top',
  },
  {
    foreground: 'on-plum',
    background: 'plum-to',
    minimumRatio: 4.5,
    usedFor: 'main button text, bottom',
  },
  {
    foreground: 'on-plum',
    background: 'plum-hover-from',
    minimumRatio: 4.5,
    usedFor: 'main button text on hover and press (GLASS-2)',
  },
  { foreground: 'link', background: 'surface', minimumRatio: 4.5, usedFor: 'links on cards' },
  // The wordmark beside the logo and the headline's second line (LOGO-2).
  { foreground: 'logo', background: 'paper', minimumRatio: 4.5, usedFor: 'the wordmark' },
  {
    foreground: 'accent',
    background: 'paper',
    minimumRatio: 4.5,
    usedFor: 'second line of the home headline (LOGO-2)',
  },
  { foreground: 'link-hover', background: 'paper', minimumRatio: 4.5, usedFor: 'links on hover' },
  { foreground: 'destructive', background: 'paper', minimumRatio: 4.5, usedFor: 'delete actions' },
  {
    foreground: 'destructive',
    background: 'surface',
    minimumRatio: 4.5,
    usedFor: 'delete buttons',
  },
  {
    foreground: 'on-primary',
    background: 'primary',
    minimumRatio: 4.5,
    usedFor: 'primary buttons',
  },
  {
    foreground: 'chip-on-text',
    background: 'chip-on',
    minimumRatio: 4.5,
    usedFor: 'selected chips',
  },
  // Story text on its paper, in the reader and the editor (bundle G1).
  {
    foreground: 'story-ink',
    background: 'story-paper',
    minimumRatio: 4.5,
    usedFor: 'story text',
  },
  // V82 (Robert, 12 Dec 2026): the chosen paper colours the whole reading area, so the text,
  // meta lines and links under the chapter (its end, comments, About this story) sit on it too.
  ...['story-paper', 'reading-paper-white', 'reading-paper-grey'].flatMap(
    (paper): ContrastPair[] => [
      { foreground: 'ink', background: paper, minimumRatio: 4.5, usedFor: 'text on the paper' },
      {
        foreground: 'heading',
        background: paper,
        minimumRatio: 4.5,
        usedFor: 'headings on the paper',
      },
      {
        foreground: 'meta',
        background: paper,
        minimumRatio: 4.5,
        usedFor: 'meta lines on the paper',
      },
      { foreground: 'link', background: paper, minimumRatio: 4.5, usedFor: 'links on the paper' },
      { foreground: 'story-ink', background: paper, minimumRatio: 4.5, usedFor: 'story text' },
    ],
  ),
  { foreground: 'on-gold', background: 'gold', minimumRatio: 4.5, usedFor: 'count badges' },
  {
    foreground: 'on-note',
    background: 'note-paper',
    minimumRatio: 4.5,
    usedFor: 'home page rights note',
  },
];

/** Text inside notices and information pills: each hue's text on its own tint. */
const tintedPairs: ContrastPair[] = [
  'success',
  'info',
  'warning',
  'error',
  'pill-plum',
  'pill-sage',
  'pill-gold',
  'pill-sky',
  'pill-neutral',
  'pill-blush',
].map((hue) => ({
  foreground: `${hue}-text`,
  background: `${hue}-bg`,
  minimumRatio: 4.5,
  usedFor: `${hue} notice or pill`,
}));

/** White text on each genre band (G7c), at both ends of its gradient. */
const bandPairs: ContrastPair[] = ['plum', 'sage', 'gold', 'sky', 'neutral', 'blush'].flatMap(
  (hue) =>
    ['from', 'to'].map((end) => ({
      foreground: 'band-text',
      background: `band-${hue}-${end}`,
      minimumRatio: 4.5,
      usedFor: `text on the ${hue} genre band`,
    })),
);

/** Interface parts that must stand out from what's around them. */
const interfacePairs: ContrastPair[] = [
  { foreground: 'control-border', background: 'paper', minimumRatio: 3, usedFor: 'field borders' },
  { foreground: 'control-border', background: 'surface', minimumRatio: 3, usedFor: 'chip borders' },
  { foreground: 'focus-ring', background: 'paper', minimumRatio: 3, usedFor: 'focus ring' },
  {
    foreground: 'focus-ring',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'focus ring on cards',
  },
  { foreground: 'primary', background: 'paper', minimumRatio: 3, usedFor: 'primary button shape' },
  // The thread: the 2px line for progress, the current tab, the unread row and the current
  // chapter dot (the simplified design, Robert, 20 Nov 2026; CALM-1).
  { foreground: 'thread', background: 'paper', minimumRatio: 3, usedFor: 'the thread' },
  // Story Atlas relationship lines and dots on the map's card (S1-E17-15): the writer picks each
  // category's colour (CALM-9, board E25) from eight swatches, each 3:1 on the card by itself
  // (Robert, 23 Nov 2026: darker shades by day).
  {
    foreground: 'atlas-swatch-blue',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'relationship lines and dots in blue',
  },
  {
    foreground: 'atlas-swatch-pink',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'relationship lines and dots in pink',
  },
  {
    foreground: 'atlas-swatch-yellow',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'relationship lines and dots in yellow',
  },
  {
    foreground: 'atlas-swatch-aqua',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'relationship lines and dots in aqua',
  },
  {
    foreground: 'atlas-swatch-orange',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'relationship lines and dots in orange',
  },
  {
    foreground: 'atlas-swatch-violet',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'relationship lines and dots in violet',
  },
  {
    foreground: 'atlas-swatch-green',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'relationship lines and dots in green',
  },
  {
    foreground: 'atlas-swatch-red',
    background: 'surface',
    minimumRatio: 3,
    usedFor: 'relationship lines and dots in red',
  },
];

/**
 * The new look's own pairs (NEWLOOK-1a, Rules › Colours and Components): the quiet button and
 * fields on their white fill (#141416 at night), the matte top bar, the pressed states, links on
 * a box and text on the card inside a box.
 */
const newLookPairs: ContrastPair[] = [
  { foreground: 'heading', background: 'field', minimumRatio: 4.5, usedFor: 'quiet button words' },
  { foreground: 'ink', background: 'field', minimumRatio: 4.5, usedFor: 'text typed in a field' },
  {
    foreground: 'control-border',
    background: 'field',
    minimumRatio: 3,
    usedFor: 'quiet button and field edge on its own fill',
  },
  { foreground: 'heading', background: 'nav-glass', minimumRatio: 4.5, usedFor: 'top bar links' },
  {
    foreground: 'on-plum',
    background: 'plum-hover-to',
    minimumRatio: 4.5,
    usedFor: 'main button words when pressed',
  },
  {
    foreground: 'quiet-pressed-text',
    background: 'quiet-pressed-bg',
    minimumRatio: 4.5,
    usedFor: 'pressed quiet button and selected chip',
  },
  { foreground: 'link', background: 'surface-box', minimumRatio: 4.5, usedFor: 'links in a box' },
  {
    foreground: 'ink',
    background: 'surface-box-inner',
    minimumRatio: 4.5,
    usedFor: 'text on a card inside a box',
  },
  {
    foreground: 'body',
    background: 'surface-box-inner',
    minimumRatio: 4.5,
    usedFor: 'meta text on a card inside a box',
  },
];

/** All pairs, checked in both themes. */
export const contrastPairs: ContrastPair[] = [
  ...textPairs,
  ...tintedPairs,
  ...bandPairs,
  ...interfacePairs,
  ...newLookPairs,
];

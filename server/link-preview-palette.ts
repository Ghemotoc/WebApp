/**
 * The colours of the link preview pictures: one plain square per cover colour (story S1-E4-04).
 *
 * These are the cover palette's colours (src/components/covers/coverDesigns.ts, S1-E3-01), kept
 * here as well because this folder runs on Cloudflare and inside vite.config.ts, where the app's
 * "@" paths don't exist. src/components/covers/linkPreviewPalette.test.ts fails if the two ever
 * differ, so a palette change can't be forgotten here.
 * Who uses it: server/link-preview.ts (which picture a story gets) and
 * scripts/make-link-preview-images.ts (which writes public/link-previews/<colour>.png).
 */
export const linkPreviewPalette = {
  // The twelve new-look cover colours (NEWLOOK-1b, board Q01).
  ink: '#2A0E33',
  violet: '#8C2BD6',
  raspberry: '#BA1650',
  coral: '#FF6B4A',
  orange: '#FF8A1F',
  yellow: '#F5C700',
  green: '#00804F',
  turquoise: '#22C7B8',
  sky: '#B7E7FC',
  blue: '#2B59F0',
  lilac: '#C8A6FF',
  pink: '#FFD3F0',
  // The colours from before the new look whose names are not reused, kept until the migration
  // moves every stored cover to the twelve (plum is still the picture of an automatic cover).
  plum: '#481C5F',
  gold: '#E6C24C',
  blush: '#F6D3DC',
  sage: '#C9D8BF',
  paper: '#FAF8F5',
  crimson: '#9F1239',
  seaglass: '#0F766E',
  peach: '#C2412D',
  pistachio: '#4D7C0F',
  candy: '#C0266D',
  linkblue: '#3D4290',
} as const;

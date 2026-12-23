/**
 * sketchTools: which tools the home page's try-it editor shows, by layout and screen width (Robert,
 * 12 and 13 Dec 2026; board A02's toolbar). Plain lists only.
 *
 * Why a file of its own (SPEED-2): the bar draws with the page, and these lists used to sit beside
 * the TipTap code in sketchEditor.ts, so every visitor to the home page downloaded the whole text
 * editor (about 120 KB) to draw nine buttons.
 * Who uses it: LandingSketchToolbar and LandingWriteSketch (the bar), LandingSketchEditor and
 * sketchEditor.ts (the pressed tools). What it calls: nothing.
 */
import type { SketchLayout } from '@/lib/keptSketch';

/** Every tool the bar can show; each layout shows its own set (sketchToolsByLayout). */
export const sketchTools = [
  'bold',
  'italic',
  'heading',
  'quote',
  'list',
  'sceneBreak',
  'poemTitle',
  'stanzaBreak',
  'centre',
  'act',
  'scene',
  'character',
  'direction',
  'link',
  'undo',
] as const;
export type SketchTool = (typeof sketchTools)[number];

/**
 * The bar for each layout, as the chapter editor's bar changes with it (Robert, 13 Dec 2026):
 * prose keeps board A02's tools; a poem has Poem title, Stanza break and Centre (board D15); a
 * play has Act, Scene, Character and Direction (board D14), drawn as words like the chapter
 * editor's play buttons. Recipe and How-to are filled in box by box, so they have none.
 */
export const sketchToolsByLayout: Record<SketchLayout, readonly SketchTool[]> = {
  prose: ['bold', 'italic', 'heading', 'quote', 'list', 'sceneBreak', 'link', 'undo'],
  poem: ['bold', 'italic', 'poemTitle', 'stanzaBreak', 'centre', 'link', 'undo'],
  play: ['bold', 'italic', 'act', 'scene', 'character', 'direction', 'undo'],
};

/** The play's tools, which show as words rather than icons. */
export const wordSketchTools: readonly SketchTool[] = ['act', 'scene', 'character', 'direction'];

/** The tools a phone keeps in the bar; the rest wait behind More (board A02 at 390 px). */
export const phoneSketchTools: readonly SketchTool[] = [
  'bold',
  'italic',
  'heading',
  'poemTitle',
  'stanzaBreak',
  'character',
  'undo',
];

/** The tools that show as pressed while the caret sits in their formatting. */
export const pressableSketchTools: readonly SketchTool[] = [
  'bold',
  'italic',
  'heading',
  'quote',
  'list',
  'poemTitle',
  'centre',
  'act',
  'scene',
  'link',
];

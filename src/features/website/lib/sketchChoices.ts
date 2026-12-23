/**
 * sketchChoices: the layouts and text sizes of the home page's try-it editor (NEWLOOK-3b and the
 * BUGS fix of 12 Dec 2026: the layouts are a real choice; Aa steps the text size). Recipe and
 * How-to joined in S1-E11-85 (the drawing Robert approved on 23 Dec 2026).
 * Who uses it: LandingWriteSketch and LandingSketchToolbar. What it calls: nothing.
 */
import type { CSSProperties } from 'react';

import type { SketchLayout } from '@/lib/keptSketch';

/** The five layouts, in the chapter editor's order (board D05, then Recipe and How-to). */
export const sketchKinds = ['prose', 'poem', 'play', 'recipe', 'howTo'] as const;
export type SketchKind = (typeof sketchKinds)[number];

/** The layouts written in one text field, which the kept draft stores as they are. */
export type SketchTextKind = SketchLayout;

/** The layouts filled in box by box (sketchFields.ts). */
export type SketchFieldKind = Exclude<SketchKind, SketchTextKind>;

/**
 * Whether a layout is filled in box by box.
 *
 * @param kind - the layout picked
 * @returns true for Recipe and How-to
 */
export function isFieldKind(kind: SketchKind): kind is SketchFieldKind {
  return kind === 'recipe' || kind === 'howTo';
}

/** The three text sizes the Aa button steps through. */
export type SketchSize = 'small' | 'medium' | 'large';

/** The size each press of Aa moves to: Medium, then Large, then Small, then Medium again. */
export const nextSketchSize: Record<SketchSize, SketchSize> = {
  medium: 'large',
  large: 'small',
  small: 'medium',
};

/**
 * The story field's text size for each pick. Medium is left to the chapter text's own size, so
 * it matches the real editor; Small and Large step one size down and up from it.
 */
export const sketchSizeStyles: Record<SketchSize, CSSProperties | undefined> = {
  small: { fontSize: '17px', lineHeight: '28px' },
  medium: undefined,
  large: { fontSize: '24px', lineHeight: '38px' },
};

/** The story field's prompt for each layout: a poem starts line by line, a play with a name. */
export const sketchPlaceholderKeys: Record<SketchTextKind, string> = {
  prose: 'textPlaceholder',
  poem: 'poemPlaceholder',
  play: 'playPlaceholder',
};

/** The title's prompt for each layout (Robert, 13 Dec 2026: the switch changes the heading too). */
export const sketchTitlePlaceholderKeys: Record<SketchKind, string> = {
  prose: 'titlePlaceholder',
  poem: 'poemTitlePlaceholder',
  play: 'playTitlePlaceholder',
  recipe: 'recipeTitlePlaceholder',
  howTo: 'howToTitlePlaceholder',
};

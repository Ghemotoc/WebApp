/**
 * sketchFields: the boxes of the home page's Recipe and How-to layouts, and how they become the
 * kept draft's text (S1-E11-85; the drawing Robert approved on 23 Dec 2026).
 *
 * The kept draft has three stored layouts (kept_sketches.layout: prose, poem or play), so a recipe
 * or a how-to is kept as prose: each filled box becomes a heading with its words under it, the
 * same shape the chapter editor writes a recipe in (recipeMarkdown.ts). Every word stays, and the
 * writer picks the Recipe or How-to layout in the chapter editor afterwards.
 * Who uses it: LandingWriteSketch and LandingSketchFields. What it calls: escapeMarkdown().
 */
import { escapeMarkdown } from '@/lib/keptSketch';

import type { SketchFieldKind } from './sketchChoices';
import { countSketchWords } from './sketchWords';

/** How a box's lines are written out: words, a list with dots or a numbered list. */
type FieldShape = 'words' | 'list' | 'numbers';

/** One box of a layout. */
export interface SketchFieldSpec {
  /** Its name in the sketch texts (`fields.<name>`) and in the typed answers. */
  name: 'serves' | 'ingredients' | 'materials' | 'tools' | 'steps';
  shape: FieldShape;
}

/** The boxes of each layout, in the order the drawing shows them. */
export const sketchFieldSpecs: Record<SketchFieldKind, readonly SketchFieldSpec[]> = {
  recipe: [
    { name: 'serves', shape: 'words' },
    { name: 'ingredients', shape: 'list' },
    { name: 'steps', shape: 'numbers' },
  ],
  howTo: [
    { name: 'materials', shape: 'list' },
    { name: 'tools', shape: 'list' },
    { name: 'steps', shape: 'numbers' },
  ],
};

/** What the visitor typed, box by box. */
export type SketchFieldValues = Partial<Record<SketchFieldSpec['name'], string>>;

/** One box as Markdown: its heading, then its lines; nothing for an empty box. */
function fieldBlock(spec: SketchFieldSpec, text: string, heading: string): string[] {
  const lines = text
    .split(/\r?\n/)
    .map((line) => escapeMarkdown(line.trim()))
    .filter((line) => line !== '');
  if (lines.length === 0) return [];
  const marks: Record<FieldShape, (line: string, place: number) => string> = {
    words: (line) => line,
    list: (line) => `- ${line}`,
    numbers: (line, place) => `${place + 1}. ${line}`,
  };
  const separator = spec.shape === 'words' ? '\n\n' : '\n';
  return [`## ${escapeMarkdown(heading)}`, lines.map(marks[spec.shape]).join(separator)];
}

/**
 * The boxes as chapter text (the Markdown subset of CLAUDE.md rule 8).
 *
 * @param kind - recipe or howTo
 * @param values - what the visitor typed
 * @param headingFor - a box's name in the visitor's language
 * @returns the text; empty when nothing is typed
 */
export function sketchFieldsMarkdown(
  kind: SketchFieldKind,
  values: SketchFieldValues,
  headingFor: (name: SketchFieldSpec['name']) => string,
): string {
  return sketchFieldSpecs[kind]
    .flatMap((spec) => fieldBlock(spec, values[spec.name] ?? '', headingFor(spec.name)))
    .join('\n\n');
}

/**
 * The words typed into a layout's boxes.
 *
 * @param kind - recipe or howTo
 * @param values - what the visitor typed
 * @returns how many words the boxes hold together
 */
export function countSketchFieldWords(kind: SketchFieldKind, values: SketchFieldValues): number {
  return sketchFieldSpecs[kind].reduce(
    (total, spec) => total + countSketchWords(values[spec.name] ?? ''),
    0,
  );
}

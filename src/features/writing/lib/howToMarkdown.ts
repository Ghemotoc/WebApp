/**
 * howToMarkdown: a How-to chapter's fields written out as the chapter's Markdown text (COOK-3a,
 * board K02).
 *
 * Same reason as recipeMarkdown.ts: the chapter keeps a Markdown text beside its fields (COOK-1),
 * so publishing (publish_chapter() refuses an empty text), the word count, search, the teaser,
 * Download my data and the Word export keep working without knowing about guides. Switching a
 * guide back to Prose loads this text into the editor, so every word stays.
 * The order follows board K02: facts, Materials, Tools, Safety notes (always before the steps),
 * Steps with their check lines, then the story behind it.
 * Who calls it: useHowToFields (the editor's state) and its tests.
 * What it calls: escapeMarkdownText() (chapterMarkdown.ts), so the writer's words stay words
 * (rule 8), and formatQuantity() for amounts in the interface language.
 */
import { formatQuantity } from '@/lib/recipe-amounts';
import type { HowToFields } from '@/schemas/layoutFields';

import { escapeMarkdownText } from './chapterMarkdown';
import { numberedStepBlocks, pictureBlock } from './layoutPictureMarkdown';

/** The words the text needs, in the writer's interface language (editor.json, howTo.*). */
export interface HowToTextLabels {
  difficulty: string;
  time: string;
  makes: string;
  materials: string;
  tools: string;
  safetyNotes: string;
  steps: string;
  storyBehind: string;
  /** "Some practice" for a difficulty key. */
  level: (difficulty: NonNullable<HowToFields['difficulty']>) => string;
  /** "2 h 30 min" for a number of minutes. */
  duration: (minutes: number) => string;
  /** "Check: the seam lies flat" for a step's check line. */
  check: (check: string) => string;
  /** The interface language, for numbers ("0,5" in Romanian). */
  locale: string;
}

/** One line of text with new lines joined into spaces (a list item can't hold a new line). */
function oneLine(text: string): string {
  return escapeMarkdownText(text.replace(/\s+/g, ' ').trim());
}

/** Paragraphs of a longer text, each on one line, blank ones dropped. */
function paragraphsOf(text: string): string[] {
  return text
    .split(/\n\s*\n/)
    .map((paragraph) => oneLine(paragraph))
    .filter((paragraph) => paragraph !== '');
}

/** "Difficulty Some practice · Time 2 h · Makes 4 legs". */
function factsLine(fields: HowToFields, labels: HowToTextLabels): string[] {
  const parts: string[] = [];
  if (fields.difficulty !== undefined) {
    parts.push(`${labels.difficulty} ${labels.level(fields.difficulty)}`);
  }
  if (fields.total_minutes !== undefined) {
    parts.push(`${labels.time} ${labels.duration(fields.total_minutes)}`);
  }
  if (fields.makes !== undefined) parts.push(`${labels.makes} ${fields.makes}`);
  return parts.length === 0 ? [] : [oneLine(parts.join(' · '))];
}

/** One material row: "1 sheet sandpaper, grit 120 (cut in four)". */
function materialLine(row: HowToFields['materials'][number], locale: string): string {
  const words: string[] = [];
  if (row.quantity !== undefined) words.push(formatQuantity(row.quantity, locale));
  if (row.unit !== undefined) words.push(row.unit);
  if (row.item !== undefined) words.push(row.item);
  if (row.note !== undefined) words.push(`(${row.note})`);
  return `- ${oneLine(words.join(' '))}`;
}

/** A heading and a bulleted list, or nothing for an empty list. */
function listBlock(heading: string, lines: string[]): string[] {
  return lines.length === 0 ? [] : [`## ${oneLine(heading)}`, lines.join('\n')];
}

/** The steps as a numbered list, each check line after its step, then its picture. */
function stepBlock(fields: HowToFields, labels: HowToTextLabels): string[] {
  if (fields.steps.length === 0) return [];
  const steps = fields.steps.map((step) => {
    const words = [step.text];
    if (step.check !== undefined) words.push(`(${labels.check(step.check)})`);
    return { words: oneLine(words.join(' ')), picture: step.picture };
  });
  return [`## ${oneLine(labels.steps)}`, ...numberedStepBlocks(steps)];
}

/** A heading and the paragraphs of a longer text, or nothing when it is empty. */
function textBlock(heading: string, text: string | undefined): string[] {
  if (text === undefined) return [];
  const paragraphs = paragraphsOf(text);
  return paragraphs.length === 0 ? [] : [`## ${oneLine(heading)}`, ...paragraphs];
}

/**
 * The guide as Markdown, in the order readers meet it (board K02), the photo of the finished piece
 * first (S1-E3-14).
 *
 * @param fields - the tidied fields (howToFieldsFrom())
 * @param labels - the words, in the writer's interface language
 * @returns the Markdown; empty when nothing is filled in
 */
export function howToToMarkdown(fields: HowToFields, labels: HowToTextLabels): string {
  const materials = fields.materials.map((row) => materialLine(row, labels.locale));
  const tools = fields.tools.map((tool) => `- ${oneLine(tool)}`);
  const blocks = [
    ...pictureBlock(fields.picture),
    ...factsLine(fields, labels),
    ...listBlock(labels.materials, materials),
    ...listBlock(labels.tools, tools),
    // Safety notes come before the steps, never after them (board K02).
    ...textBlock(labels.safetyNotes, fields.safety_notes),
    ...stepBlock(fields, labels),
    ...textBlock(labels.storyBehind, fields.story_behind),
  ];
  return blocks.join('\n\n');
}

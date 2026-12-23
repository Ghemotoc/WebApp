/**
 * fieldLayoutSwitching: what happens to the words when a writer switches a chapter between a
 * written layout (Prose, Poem, Play) and a field layout (Recipe, How-to), or between the two field
 * layouts (COOK-2a, board K04: "Switching Recipe back to Prose keeps every word"; COOK-3a, K02).
 *
 * - Into a field layout: if its boxes are still empty, each paragraph of the text becomes a step,
 *   so nothing typed is lost (a note above the steps says so), and its pictures go with the steps
 *   they follow (S1-E3-14). Boxes already filled stay as they
 *   are.
 * - Out of a field layout: the text written from its boxes (headings, lists, numbered steps) goes
 *   into the editor, so the writer carries on from every word.
 * - Recipe to How-to (or back): both happen, so the recipe's words reach the guide's steps.
 * Once the database holds the new field layout, its fields are saved again, so they are never
 * refused for arriving before the layout did.
 * Who calls it: useFieldLayouts, passing the result to useChapterLayout.
 * What it calls: the field layouts' states (useRecipeFields, useHowToFields) and the chapter
 * editor (useChapterEditor).
 */
import type { Editor } from '@tiptap/react';

import type { Json } from '@/lib/database.types';
import type { FieldLayout } from '@/schemas/layoutFields';

import type { ChapterLayout } from '../api/chapters';
import type { ChapterLayoutOptions } from '../hooks/useChapterLayout';

import { chapterPictureMarkdown } from './chapterMarkdown';
import { CHAPTER_PICTURE_NODE } from './chapterPictureNode';

/** What every field layout's state gives the editor page and the switch. */
export interface FieldLayoutState {
  /** The fields to save, as save_chapter_layout_fields() takes them. */
  readFields: () => Json;
  /** The chapter's text written from the fields. */
  readMarkdown: () => string;
  /** True while nothing is filled in. */
  isEmpty: () => boolean;
  /** A written chapter's paragraphs become the steps; a picture is a paragraph in stored form. */
  startFromText: (text: string) => void;
  /** Shows fields the server already has, after the writer keeps the other device's version. */
  load: (serverFields: unknown) => void;
  /**
   * Checks the fields before publishing.
   *
   * @returns true when the chapter can go live; false after turning the problems on
   */
  checkBeforePublish: () => boolean;
}

/** The parts of the chapter editor a switch needs. */
export interface EditingForSwitch {
  editor: Editor | null;
  loadBody: (markdown: string) => void;
}

/** What the switch handlers need. */
export interface FieldLayoutSwitchParts {
  /** Each field layout's state. */
  fieldLayouts: Record<FieldLayout, FieldLayoutState>;
  /** Tells the autosave the draft changed. */
  markChanged: () => void;
  /** The chapter editor as it is now (read at the moment of the switch). */
  readEditing: () => EditingForSwitch;
  /** Called with the chapter's plain text after the words moved, for the word count. */
  onTextChanged: (plainText: string) => void;
}

/**
 * True for the layouts whose words live in boxes rather than in the editor.
 *
 * @param layout - a chapter layout
 * @returns true for recipe and how_to
 */
export function isFieldLayout(layout: ChapterLayout): layout is FieldLayout {
  return layout === 'recipe' || layout === 'how_to';
}

/**
 * The layout's handlers for switching to and from the field layouts.
 *
 * @param parts - the field layouts, the autosave's markChanged, the editor and the word count
 * @returns onSwitch and onSaved for useChapterLayout
 */
export function fieldLayoutSwitchHandlers(parts: FieldLayoutSwitchParts): ChapterLayoutOptions {
  /** Leaving a field layout: its text goes into the editor, so every word stays. */
  function leaveFieldLayout(before: ChapterLayout) {
    if (!isFieldLayout(before)) return;
    const editing = parts.readEditing();
    editing.loadBody(parts.fieldLayouts[before].readMarkdown());
    parts.onTextChanged(editing.editor?.getText() ?? '');
  }
  /** Entering a field layout: the paragraphs become steps while its boxes are empty. */
  function enterFieldLayout(next: ChapterLayout) {
    if (!isFieldLayout(next) || !parts.fieldLayouts[next].isEmpty()) return;
    const editor = parts.readEditing().editor;
    const text = editor?.getText({
      blockSeparator: '\n\n',
      // A picture has no words of its own, so it is written as the chapter's text stores it.
      textSerializers: {
        [CHAPTER_PICTURE_NODE]: ({ node }) =>
          chapterPictureMarkdown(String(node.attrs.pictureId), String(node.attrs.alt)) ?? '',
      },
    });
    parts.fieldLayouts[next].startFromText(text ?? '');
  }
  /** The writer switched: the words move to where the new layout shows them. */
  function onSwitch(next: ChapterLayout, before: ChapterLayout) {
    if (next === before) return;
    // Step 1: leave the old layout, then step 2: enter the new one.
    leaveFieldLayout(before);
    enterFieldLayout(next);
    if (isFieldLayout(before) || isFieldLayout(next)) parts.markChanged();
  }
  /** The database holds the new layout: a field layout's fields save now, if they hadn't yet. */
  function onSaved(saved: ChapterLayout) {
    if (isFieldLayout(saved)) parts.markChanged();
  }
  return { onSwitch, onSaved };
}

/**
 * The language a writer writes in, for every box on a page that holds a story's words (S1-E3-29).
 *
 * Why: the browser's spell-check follows a box's `lang`. Without it, a Romanian recipe typed on the
 * English site is marked wrong word by word, and Hebrew starts at the wrong side.
 * How: a page that edits a story wraps its boxes in
 * `<WritingLanguageContext value={story.languageCode}>`. The shared TextInput and Textarea, and the
 * few boxes drawn by hand, ask useWritingLanguage() for their attributes. Labels, hints and errors
 * keep the page's language. Outside such a page a box has no language, and dir="auto" lets the
 * letters typed in it decide the side they start at (S1-E18-45).
 * Who gives it: ChapterEditorPage, NewStoryPage, StorySettingsPage, ManageChaptersPage, AtlasFrame
 * and SeriesAtlasFrame. What it calls: languageAttributes() for lang and dir.
 */
import { createContext, useContext } from 'react';

import { languageAttributes, type LanguageAttributes } from './text-direction';

/** What a box carries: the story's language and direction, or "auto" when there is no story. */
export interface WritingAttributes {
  lang?: string | undefined;
  dir?: LanguageAttributes['dir'] | 'auto';
}

/** The story's language tag; null on a page without a story and until the story is known. */
export const WritingLanguageContext = createContext<string | null>(null);

/**
 * The attributes for a box that holds a writer's words: spread them on the field.
 *
 * @returns lang and, for a right-to-left language, dir; outside a story's pages only dir="auto"
 */
export function useWritingLanguage(): WritingAttributes {
  const language = useContext(WritingLanguageContext);
  return language === null ? { dir: 'auto' } : languageAttributes(language);
}

/** The parts of a field that say what is typed in it. */
interface TypedField {
  type?: string | undefined;
  inputMode?: string | undefined;
}

/**
 * The same for a one-line field, but only when words are typed in it: a number, a date or a web
 * address has no language and keeps its direction.
 *
 * @param field - the field's type and inputMode
 * @returns lang and dir, or neither
 */
export function useWritingLanguageOf({
  type = 'text',
  inputMode = 'text',
}: TypedField): WritingAttributes {
  const attributes = useWritingLanguage();
  return type === 'text' && inputMode === 'text' ? attributes : {};
}

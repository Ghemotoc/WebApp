/**
 * The kinds of chapter a story can have, and how each is named (bundle CHAPTER-KINDS; Robert,
 * 30 Nov 2026: prologue and epilogue as their own kinds of chapter, then acknowledgements and
 * references, then "Add them all and let people choose on the side what they want this to be").
 *
 * Only a chapter of the kind "chapter" has a number ("Chapter 3"); the others are named
 * ("Prologue", "Epilogue"), so chapter one stays chapter one after a prologue. The database keeps
 * the same list in public.chapter_kinds() and counts the numbers (chapter_kind_number_through());
 * chapter-kinds.test.ts fails when the two lists differ.
 * Who calls it: the reader's place line (src/features/reading/lib/chapterPlace.ts), the story
 * page's chapter list, the editor's Kind choice and Manage chapters. What it calls: the common
 * namespace's chapterKinds texts.
 */

/** Any namespace's translate function: the texts are read from common, by their full key. */
type Translate = (key: string, options?: Record<string, unknown>) => string;

/** Every kind, "chapter" first; the order is the one the editor's drop-down offers. */
export const chapterKinds = [
  'chapter',
  'prologue',
  'epilogue',
  'foreword',
  'preface',
  'introduction',
  'afterword',
  'authors_note',
  'appendix',
  'notes',
  'glossary',
  'acknowledgements',
  'references',
  'part',
  'interlude',
] as const;

/** One kind of chapter. */
export type ChapterKind = (typeof chapterKinds)[number];

/**
 * Reads a stored kind, treating anything unknown as a numbered chapter (the column's default).
 *
 * @param value - chapters.kind as the database answers it
 * @returns one of the kinds
 */
export function chapterKindOf(value: string | null | undefined): ChapterKind {
  return chapterKinds.find((kind) => kind === value) ?? 'chapter';
}

/** A chapter's kind and its number among chapters only (null for the unnumbered kinds). */
export interface ChapterKindPlace {
  kind: ChapterKind;
  kindNumber: number | null;
}

/**
 * The name of one kind, for a drop-down: "Chapter", "Prologue", "Author's note".
 *
 * @param t - any namespace's translate function (the texts are read from common)
 * @param kind - the kind
 * @returns the name in the interface language
 */
export function chapterKindName(t: Translate, kind: ChapterKind): string {
  return t(`common:chapterKinds.names.${kind}`);
}

/**
 * A chapter's heading: "Chapter 3" for a numbered chapter, its kind's name ("Prologue") for the
 * others. A chapter whose number isn't known yet is called by its kind's name, "Chapter".
 *
 * @param t - any namespace's translate function (the texts are read from common)
 * @param place - the chapter's kind and number among chapters
 * @returns the heading in the interface language
 */
export function chapterHeading(t: Translate, place: ChapterKindPlace): string {
  if (place.kind === 'chapter' && place.kindNumber !== null) {
    return t('common:chapterKinds.numbered', { number: place.kindNumber });
  }
  return chapterKindName(t, place.kind);
}

/** The two locale keys of a phrase that names a chapter mid-sentence ("Next: chapter 2"). */
export interface ChapterPhraseKeys {
  /** Used for a numbered chapter; it receives {{number}}. */
  numbered: string;
  /** Used for every other kind; it receives {{kind}}, the kind's name ("Next: Epilogue"). */
  named: string;
}

/**
 * Words a sentence around a chapter's place. A numbered chapter keeps its own wording, with
 * "chapter" in lower case where the language wants it mid-sentence; a prologue or an epilogue
 * uses the named wording with the kind's name (CHAPTER-KINDS).
 *
 * @param t - the translate function of the screen
 * @param place - the chapter's kind and its number among the numbered chapters
 * @param keys - the numbered and the named locale keys
 * @param extra - any other values the phrase needs ({{story}})
 * @returns the phrase in the reader's language
 */
export function chapterPhrase(
  t: Translate,
  place: ChapterKindPlace,
  keys: ChapterPhraseKeys,
  extra: Record<string, unknown> = {},
): string {
  // Step 1: a numbered chapter (or one with no number yet) keeps the numbered wording.
  if (place.kind === 'chapter' && place.kindNumber !== null) {
    return t(keys.numbered, { ...extra, number: place.kindNumber });
  }
  // Step 2: every other kind is named.
  return t(keys.named, { ...extra, kind: chapterKindName(t, place.kind) });
}

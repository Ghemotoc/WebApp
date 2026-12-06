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
 * @param unit - "poem" in a Poetry story: "Poem 3" (board B19); "chapter" when left out
 * @returns the heading in the interface language
 */
export function chapterHeading(
  t: Translate,
  place: ChapterKindPlace,
  unit: ChapterUnit = 'chapter',
): string {
  if (place.kind === 'chapter' && place.kindNumber !== null) {
    return t('common:chapterKinds.numbered', { number: place.kindNumber, ...unitContext(unit) });
  }
  return chapterKindName(t, place.kind);
}

/**
 * What a story's numbered parts are called: "poem" in a Poetry story (board B19: "Poems",
 * "8 poems", "Continue: poem 3"), "chapter" everywhere else (NEWLOOK-5b).
 */
export type ChapterUnit = 'chapter' | 'poem';

/**
 * The unit a story's category gives its parts.
 *
 * @param categorySlug - the story's category ("poetry", "fiction" and so on)
 * @returns "poem" for Poetry, else "chapter"
 */
export function chapterUnitOf(categorySlug: string): ChapterUnit {
  return categorySlug === 'poetry' ? 'poem' : 'chapter';
}

/**
 * The i18next context for a unit: a poem looks for the key's "_poem" form ("threadChapter_poem")
 * and falls back to the plain key where a phrase has none; a chapter uses the plain key.
 *
 * @param unit - the unit
 * @returns the options to spread into t() or chapterPhrase()'s extra values
 */
export function unitContext(unit: ChapterUnit): { context?: 'poem' } {
  return unit === 'poem' ? { context: 'poem' } : {};
}

/** The two locale keys of a phrase that names a chapter mid-sentence ("Next: chapter 2"). */
export interface ChapterPhraseKeys {
  /** Used for a numbered chapter; it receives {{number}}. */
  numbered: string;
  /**
   * Used for every other kind; it receives {{kind}}, the kind's name ("Next: Epilogue"), and
   * {{kindInSentence}}, the name inside a sentence ("Share the prologue").
   */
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
  // Step 2: every other kind is named: {{kind}} as a heading ("Prologue"), {{kindInSentence}}
  // inside a sentence ("the prologue", "prologul").
  return t(keys.named, {
    ...extra,
    kind: chapterKindName(t, place.kind),
    kindInSentence: t(`common:chapterKinds.inSentence.${place.kind}`),
  });
}

/** A chapter's kind and numbers, with the "of N" among chapters (null while no last is marked). */
export interface ChapterKindPlaceOf extends ChapterKindPlace {
  lastKindNumber: number | null;
}

/** The three locale keys of a place with "of N": "chapter 3 of 12", "chapter 3", "the prologue". */
export interface ChapterOfPhraseKeys extends ChapterPhraseKeys {
  /** Used for a numbered chapter once a last chapter is marked; it receives {{number}} and {{total}}. */
  numberedOf: string;
}

/**
 * Words a place with "of N" (CALM-6): "chapter 3 of 12" while the writer marked a last chapter,
 * "chapter 3" before, and the kind's name for a prologue or an epilogue (CHAPTER-KINDS).
 *
 * @param t - the translate function of the screen
 * @param place - the chapter's kind, its number among chapters and the last one's
 * @param keys - the numbered-of, numbered and named locale keys
 * @param extra - any other values the phrase needs
 * @returns the phrase in the reader's language
 */
export function chapterOfPhrase(
  t: Translate,
  place: ChapterKindPlaceOf,
  keys: ChapterOfPhraseKeys,
  extra: Record<string, unknown> = {},
): string {
  // Step 1: a numbered chapter out of a marked total says "of N".
  if (place.kind === 'chapter' && place.kindNumber !== null && place.lastKindNumber !== null) {
    return t(keys.numberedOf, { ...extra, number: place.kindNumber, total: place.lastKindNumber });
  }
  // Step 2: otherwise the number alone, or the kind's name.
  return chapterPhrase(t, place, keys, extra);
}

/**
 * Reads a saved place's kind fields from the database's JSON, for answers saved before
 * CHAPTER-KINDS too: those have no kind, so they count as chapters numbered by their place.
 *
 * @param row - the JSON's kind, kind_number and last_kind_number (any may be missing)
 * @param fallback - the place's own number and "of N" among every kind
 * @returns the kind and numbers
 */
export function kindPlaceFromRow(
  row: { kind?: string | null; kind_number?: number | null; last_kind_number?: number | null },
  fallback: { number: number; lastChapterNumber: number | null },
): ChapterKindPlaceOf {
  // Step 1: an answer without a kind is an old one: use the place's own numbers.
  if (row.kind === undefined || row.kind === null) {
    return {
      kind: 'chapter',
      kindNumber: fallback.number,
      lastKindNumber: fallback.lastChapterNumber,
    };
  }
  // Step 2: otherwise the kind and its numbers among chapters.
  return {
    kind: chapterKindOf(row.kind),
    kindNumber: row.kind_number ?? null,
    lastKindNumber: row.last_kind_number ?? null,
  };
}

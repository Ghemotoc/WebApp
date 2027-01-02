/**
 * The words that the chapter editor itself writes into a song or an audio drama (S1-E3-27 and
 * S1-E3-26): "Verse", "Chorus" and "Bridge" over a stanza, "Sound" and "Music" before a line.
 *
 * Why they are here and not in the locale files: these words become part of the writer's text, so
 * they follow the language of the STORY, not the language of the page, and the reader must know
 * them again in every language, whichever language the page is in. The buttons' names are
 * interface text and live in src/locales/ as always.
 * Who uses it: useChapterEditor (which words to write), songParts.ts and playSounds.ts in
 * src/features/writing/lib/, and src/lib/chapter-bracket-names.ts (to know them again).
 * Errors: none; a language without words here gets the next language asked for, at last English.
 */

/** The parts of a song that have a button. A writer may change the word to any other. */
export const songPartKinds = ['verse', 'chorus', 'bridge'] as const;
export type SongPartKind = (typeof songPartKinds)[number];

/** The two kinds of line that an audio drama has beside a play's. */
export const soundKinds = ['sound', 'music'] as const;
export type SoundKind = (typeof soundKinds)[number];

/** One word for each part and each kind of line, in one language. */
export type LayoutWords = Record<SongPartKind | SoundKind, string>;

/** English, which every other language falls back to. */
const english: LayoutWords = {
  verse: 'Verse',
  chorus: 'Chorus',
  bridge: 'Bridge',
  sound: 'Sound',
  music: 'Music',
};

/** The words by language code: the ten languages of the site. */
const wordsByLanguage: Record<string, LayoutWords> = {
  en: english,
  ro: { verse: 'Strofă', chorus: 'Refren', bridge: 'Punte', sound: 'Sunet', music: 'Muzică' },
  sv: { verse: 'Vers', chorus: 'Refräng', bridge: 'Stick', sound: 'Ljud', music: 'Musik' },
  nb: { verse: 'Vers', chorus: 'Refreng', bridge: 'Bro', sound: 'Lyd', music: 'Musikk' },
  da: { verse: 'Vers', chorus: 'Omkvæd', bridge: 'Bro', sound: 'Lyd', music: 'Musik' },
  de: { verse: 'Strophe', chorus: 'Refrain', bridge: 'Bridge', sound: 'Geräusch', music: 'Musik' },
  fr: { verse: 'Couplet', chorus: 'Refrain', bridge: 'Pont', sound: 'Son', music: 'Musique' },
  es: {
    verse: 'Estrofa',
    chorus: 'Estribillo',
    bridge: 'Puente',
    sound: 'Sonido',
    music: 'Música',
  },
  it: { verse: 'Strofa', chorus: 'Ritornello', bridge: 'Bridge', sound: 'Suono', music: 'Musica' },
  pt: { verse: 'Verso', chorus: 'Refrão', bridge: 'Ponte', sound: 'Som', music: 'Música' },
};

/** Short forms that scripts use beside the words above ("SFX" stands for sound effects). */
const otherSoundWords: Record<SoundKind, string[]> = {
  sound: ['sfx', 'fx', 'sound effect', 'sound effects'],
  music: [],
};

/**
 * The words to write, in the first of these languages that has them.
 *
 * @param languages - language codes, the story's first and then the page's
 * @returns one word for each part and each kind of line; English when none of them has any
 */
export function layoutWordsFor(...languages: string[]): LayoutWords {
  const known = languages.find((language) => wordsByLanguage[language] !== undefined);
  return known === undefined ? english : (wordsByLanguage[known] ?? english);
}

/** A word as it is compared: no spaces around it, small letters. */
function comparable(word: string): string {
  return word.trim().toLowerCase();
}

/**
 * Which part of a song a name says, in any language of the site.
 *
 * @param name - the name over a stanza, for example "Verse 2"
 * @returns verse, chorus or bridge, or null for another name ("Outro")
 */
export function songPartKindOf(name: string): SongPartKind | null {
  // A number at the end only counts the verses.
  const word = comparable(name.replace(/\s*\d+\s*$/, ''));
  const isWordOf = (kind: SongPartKind) =>
    Object.values(wordsByLanguage).some((words) => comparable(words[kind]) === word);
  return songPartKinds.find(isWordOf) ?? null;
}

/**
 * Which kind of line a word names, in any language of the site.
 *
 * @param word - the word, for example "Sound", "SFX" or "Muzică"
 * @returns sound or music, or null for any other word (a character's name)
 */
export function soundKindOf(word: string): SoundKind | null {
  const wanted = comparable(word);
  const isWordOf = (kind: SoundKind) =>
    otherSoundWords[kind].includes(wanted) ||
    Object.values(wordsByLanguage).some((words) => comparable(words[kind]) === wanted);
  return soundKinds.find(isWordOf) ?? null;
}

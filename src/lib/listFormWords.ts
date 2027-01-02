/**
 * The words people search with for a list page's form (SEARCHWORDS-1; Robert, 17 Dec 2026: "romance
 * novels" should find the Romance page, "sad poems" the poetry pages). A category or genre page's
 * search title adds its form's short words ("Romance: stories and novels"); the description lists
 * every word for the form ("stories, short stories, novellas, novels and books"). There is no word
 * count rule: a story still being written may become a novel, so a prose page carries every prose
 * word from the start. The screens keep saying "story"; only search titles and lines borrow these.
 *
 * Who calls it: server/list-page-head.ts (the first HTML) and StoryListPage (the title the browser
 * shows once the app runs), so both write the same title.
 * What it calls: the searchPages locale files, in English and Romanian here and in every other
 * language through otherLanguageTexts.ts (S1-E18-02).
 */
import englishSearchPages from '../locales/en/searchPages.json';
import romanianSearchPages from '../locales/ro/searchPages.json';
import { textsInLanguage } from './otherLanguageTexts';

/** The forms a list page can name; "any" for a tag page or a genre of unknown group. */
export type ListPageForm = 'fiction' | 'poetry' | 'drama' | 'nonfiction' | 'any';

/** Each category's form (the categories table's slugs). */
const formOfCategory: Record<string, ListPageForm> = {
  fiction: 'fiction',
  poetry: 'poetry',
  nonfiction_essays: 'nonfiction',
  plays: 'drama',
};

/** Each genre group's form (genres.group_key): young adult and children's genres are fiction. */
const formOfGenreGroup: Record<string, ListPageForm> = {
  fiction: 'fiction',
  young_adult: 'fiction',
  children: 'fiction',
  poetry: 'poetry',
  drama: 'drama',
  nonfiction: 'nonfiction',
};

/**
 * A category's form.
 *
 * @param slug - the category's slug
 * @returns its form, or "any" for a category this list doesn't know yet
 */
export function categoryForm(slug: string): ListPageForm {
  return formOfCategory[slug] ?? 'any';
}

/**
 * A genre's form, from its group.
 *
 * @param groupKey - genres.group_key, or null when unknown
 * @returns its form, or "any"
 */
export function genreForm(groupKey: string | null): ListPageForm {
  return formOfGenreGroup[groupKey ?? ''] ?? 'any';
}

/**
 * The list page words in one language.
 *
 * @param language - the page's language
 * @returns the listPages part of its searchPages.json; English for a text it doesn't have
 */
export function listPageWordsIn(language: string) {
  return textsInLanguage(language, 'searchPages', {
    en: englishSearchPages,
    ro: romanianSearchPages,
  }).listPages;
}

/** French sets a space before a colon; it is one that never breaks, so the colon keeps its word. */
const FRENCH_COLON = '\u00a0:';

/**
 * A name and the words after it, with the colon as the language writes it (S1-E18-40).
 *
 * @param name - the first part ("Mystère")
 * @param words - the words after the colon ("histoires et romans")
 * @param language - the page's language
 * @returns "Mystery: stories and novels", "Mystère : histoires et romans"
 */
function withColon(name: string, words: string, language: string): string {
  return `${name}${language.startsWith('fr') ? FRENCH_COLON : ':'} ${words}`;
}

/**
 * Whether a genre's name already says its form, so the form's words would repeat it: "Ghost stories"
 * needs no "stories and novels" after it (S1-E5-48). A name says it when one of its
 * words ends with one of the form's nouns, because Swedish, Norwegian, Danish and German join
 * words: "Kärleksdikter" ends with "dikter".
 *
 * @param name - the genre's name in the page's language, or null for no genre
 * @param form - the form its stories take
 * @param language - the page's language
 * @returns true when the form's words should stay away
 */
function saysItsForm(name: string | null, form: ListPageForm, language: string): boolean {
  if (name === null || form === 'any') return false;
  const nouns = listPageWordsIn(language).formNouns[form].split(', ');
  // The words of the name: letters only, so "l’école" and "Science-Fiction" fall apart.
  const nameWords = name.toLocaleLowerCase(language).split(/[^\p{L}]+/u);
  return nameWords.some((word) => nouns.some((noun) => word.endsWith(noun)));
}

/** A list page, as its search name needs it. */
export interface NamedListPage {
  /** The page's name as its screen shows it ("Romance"). */
  name: string;
  form: ListPageForm;
  /** The genre's slug on a genre's own page; null on any other list. */
  genreSlug: string | null;
}

/**
 * A list page's name for search results. Three genres have words of their own, because people
 * search for "sonnet examples" (S1-E5-36); the rest take their form's.
 *
 * @param page - the page's name, form and genre
 * @param language - the page's language
 * @returns "Romance: stories and novels", "Sonnets: poems and examples"; the name alone for "any"
 *   and for a genre whose name says its form ("Ghost stories")
 */
export function listSearchName(page: NamedListPage, language: string): string {
  const { name, form, genreSlug } = page;
  if (form === 'any' || name === '') return name;
  const words = listPageWordsIn(language);
  const genreWords: Record<string, string | undefined> = words.genreTitleWords;
  const ownWords = genreSlug === null ? undefined : genreWords[genreSlug];
  // Only a genre's name can repeat its form; the category "Poetry: poems and verse" is on purpose.
  if (ownWords === undefined && genreSlug !== null && saysItsForm(name, form, language)) {
    return name;
  }
  return withColon(name, ownWords ?? words.formWordsShort[form], language);
}

/**
 * A mood page's name for search results (MOODS-3): "Sad: stories and poems", "Trist: povești și
 * poezii", whatever form its stories take. The server's head (server/list-page-head.ts) and the
 * screen's title (useListSearchName) both use it, so they always agree.
 *
 * @param name - the mood's name in the page's language ("Sad")
 * @param language - the page's language
 * @returns the name with the mood words, or the name alone while it is still unknown
 */
export function moodSearchName(name: string, language: string): string {
  if (name === '') return name;
  return withColon(name, listPageWordsIn(language).moodFormShort, language);
}

/**
 * The genres whose English name says what kind of writing they are with a word that isn't one of the
 * form's own: "Haiku" needs no "poems and verse" after it (S1-E5-44). saysItsForm() finds the
 * names that do use the form's words, such as "Ghost stories", in every language.
 */
const genresNamedLikeAForm: ReadonlySet<string> = new Set([
  // Fiction and children's genres.
  'early_readers',
  'fables',
  'fairy_tale_retellings',
  'folklore',
  'myth_retellings',
  'picture_books',
  // Drama.
  'audio_drama',
  'monologues',
  // Poetry.
  'ballads',
  'elegies',
  'epigrams',
  'haiku',
  'odes',
  'song_lyrics',
  'sonnets',
  // Non-fiction.
  'autobiography',
  'biography',
  'letters_and_diaries',
  'memoir',
]);

/**
 * Whether the form's words would repeat what a saved search's genre already says.
 *
 * @param genreName - the genre's name as the page writes it, or null when it isn't written
 * @param labels - the page's labels
 * @param language - the page's language
 * @returns true for "Ghost stories", "Povești cu fantome" and "Haiku", false for "Romance"
 */
function isFormInGenre(
  genreName: string | null,
  labels: SavedSearchLabels,
  language: string,
): boolean {
  if (genreName === null || genreName === '' || labels.genreSlug === null) return false;
  if (saysItsForm(genreName, labels.form, language)) return true;
  return language.startsWith('en') && genresNamedLikeAForm.has(labels.genreSlug);
}

/**
 * The labels a saved-search page names (SAVED-1): its form's, genre's and mood's names in the
 * page's language, each null when the page has no such filter, and the form its stories take.
 */
export interface SavedSearchLabels {
  categoryName: string | null;
  /** The genre's slug, so a genre that says the same as the form is named once; null for none. */
  genreSlug: string | null;
  genreName: string | null;
  moodName: string | null;
  form: ListPageForm;
}

/**
 * The genre's name to write beside the form's, or null when the form already says it. "Plays" is
 * a form and a genre, so "Plays plays and scripts" becomes "Plays and scripts" in every language
 * (S1-E5-44).
 *
 * @param labels - the page's labels
 * @returns the genre's name, or null
 */
function genreBesideForm(labels: SavedSearchLabels): string | null {
  return labels.genreSlug === 'plays' && labels.form === 'drama' ? null : labels.genreName;
}

/**
 * A saved-search page's heading as its screen shows it: the labels in their one order, joined by
 * a middot ("Poetry · Sad", "Fiction · Romance · Sad"), so it reads the same in every language.
 *
 * @param labels - the page's labels
 * @returns the heading
 */
export function savedSearchHeading(labels: SavedSearchLabels): string {
  // A page with no category still needs its genre's name ("Plays · Sad").
  const genre = labels.categoryName === null ? labels.genreName : genreBesideForm(labels);
  return [labels.categoryName, genre, labels.moodName]
    .filter((label) => label !== null && label !== '')
    .join(' · ');
}

/**
 * A saved-search page's name for search results (SAVED-1; Robert, 17 Dec 2026: "sad poems" and
 * "romance novels" should find the page): in English the words people type, mood first, then
 * the genre and the form's short words ("Sad poems and verse", "Sad romance stories and
 * novels"); in every other language the form's words, then the labels ("Poezii și versuri:
 * Trist"), because there an adjective would have to agree with its noun (S1-E18-02). When the genre's name
 * already says the form, the form's words stay away: "Scary short stories", "Povești cu fantome".
 *
 * @param labels - the page's labels
 * @param language - the page's language
 * @returns the name for the title and share title
 */
export function savedSearchName(labels: SavedSearchLabels, language: string): string {
  const formWords = listPageWordsIn(language).formWordsShort[labels.form];
  const genre = genreBesideForm(labels);
  const named = [genre, labels.moodName].filter(
    (label): label is string => label !== null && label !== '',
  );
  // S1-E5-44 and S1-E5-48: "Ghost stories", never "Ghost stories stories and novels".
  const isFormSaid = isFormInGenre(genre, labels, language);
  if (!language.startsWith('en')) {
    if (isFormSaid) return named.join(', ');
    const capitalised = formWords.charAt(0).toUpperCase() + formWords.slice(1);
    return named.length === 0 ? capitalised : withColon(capitalised, named.join(', '), language);
  }
  // English: "Sad" stays capitalised at the front; the genre after it reads in lower case.
  const [firstLabel, ...otherLabels] = [labels.moodName, genre].filter(
    (label): label is string => label !== null && label !== '',
  );
  if (firstLabel === undefined) return formWords.charAt(0).toUpperCase() + formWords.slice(1);
  const rest = otherLabels.map((label) => label.toLowerCase());
  return [firstLabel, ...rest, ...(isFormSaid ? [] : [formWords])].join(' ');
}

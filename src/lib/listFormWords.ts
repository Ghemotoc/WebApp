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
 */
export function listSearchName(page: NamedListPage, language: string): string {
  const { name, form, genreSlug } = page;
  if (form === 'any' || name === '') return name;
  const words = listPageWordsIn(language);
  const genreWords: Record<string, string | undefined> = words.genreTitleWords;
  const ownWords = genreSlug === null ? undefined : genreWords[genreSlug];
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
 * The genres whose English name already says what kind of writing they are, so the form's words
 * after it would say it twice: "Ghost stories stories and novels" (S1-E5-44). A poetry genre that
 * ends in "_poetry" counts too and isn't listed one by one.
 */
const genresThatNameTheirForm: ReadonlySet<string> = new Set([
  // Fiction and children's genres.
  'animal_stories',
  'bedtime_stories',
  'early_readers',
  'fables',
  'fairy_tale_retellings',
  'fairy_tales',
  'folklore',
  'funny_stories_for_children',
  'ghost_stories',
  'holiday_stories',
  'myth_retellings',
  'novellas',
  'picture_books',
  'school_stories',
  'sea_stories',
  'short_stories',
  // Drama.
  'monologues',
  'plays',
  'screenplays',
  // Poetry.
  'ballads',
  'elegies',
  'epigrams',
  'free_verse',
  'haiku',
  'odes',
  'poetry_for_children',
  'sonnets',
  // Non-fiction.
  'autobiography',
  'biography',
  'humorous_essays',
  'letters_and_diaries',
  'literary_essays',
  'memoir',
  'personal_essays',
]);

/**
 * Whether a genre's English name already says the form of its works.
 *
 * @param genreSlug - the genre's slug, or null
 * @returns true for "ghost_stories" and "love_poetry", false for "romance"
 */
function genreNamesItsForm(genreSlug: string | null): boolean {
  if (genreSlug === null) return false;
  return genreSlug.endsWith('_poetry') || genresThatNameTheirForm.has(genreSlug);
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
 * novels"). An English genre name that already says the form stands without the form's words
 * ("Sad ghost stories"; S1-E5-44). In every other language the form's words, then the labels ("Poezii și versuri:
 * Trist") come first, because there an adjective would have to agree with its noun (S1-E18-02).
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
  if (!language.startsWith('en')) {
    const capitalised = formWords.charAt(0).toUpperCase() + formWords.slice(1);
    return named.length === 0 ? capitalised : withColon(capitalised, named.join(', '), language);
  }
  // English: "Sad" stays capitalised at the front; the genre after it reads in lower case.
  const [firstLabel, ...otherLabels] = [labels.moodName, genre].filter(
    (label): label is string => label !== null && label !== '',
  );
  if (firstLabel === undefined) return formWords.charAt(0).toUpperCase() + formWords.slice(1);
  const rest = otherLabels.map((label) => label.toLowerCase());
  // S1-E5-44: "Ghost stories", never "Ghost stories stories and novels".
  const genreSaysForm = Boolean(genre) && genreNamesItsForm(labels.genreSlug);
  return [firstLabel, ...rest, ...(genreSaysForm ? [] : [formWords])].join(' ');
}

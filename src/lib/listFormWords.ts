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
 * What it calls: the searchPages locale files, where the words live in English and Romanian.
 */
import englishSearchPages from '../locales/en/searchPages.json';
import romanianSearchPages from '../locales/ro/searchPages.json';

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
 * @param language - "ro" for Romanian; anything else reads English
 * @returns the listPages part of searchPages.json
 */
export function listPageWordsIn(language: string) {
  return (language === 'ro' ? romanianSearchPages : englishSearchPages).listPages;
}

/**
 * A list page's name for search results.
 *
 * @param name - the page's name as its screen shows it ("Romance")
 * @param form - the page's form
 * @param language - the page's language
 * @returns "Romance: stories and novels"; the name alone for "any"
 */
export function listSearchName(name: string, form: ListPageForm, language: string): string {
  if (form === 'any' || name === '') return name;
  return `${name}: ${listPageWordsIn(language).formWordsShort[form]}`;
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
  return `${name}: ${listPageWordsIn(language).moodFormShort}`;
}

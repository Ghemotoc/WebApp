/**
 * useListTitle: the eyebrow, title and lead of a story list page (story S1-E5-09; board 3.10;
 * the lead sentence since board A05, NEWLOOK-4b).
 *
 * Who calls it: StoryListPage and StoryListHeader. A category page is named after its category
 * (unknown until the categories load, and "no such list" for a slug that isn't one); a writer's
 * list uses the writer's display name from the first card, or the username before it loads.
 */
import type { TFunction } from 'i18next';

import { useStoryCategories } from '@/features/writing/hooks/useStoryCategories';

import type { ListedStory, ListKind, ListRequest } from '../api/storyLists';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** The words above the list. */
export interface ListTitle {
  eyebrow: string;
  title: string;
  /**
   * One sentence on what the list holds, under the title (board A05: "Stories readers opened
   * most…"), or null for a list whose title says it all (a genre, a tag, a writer, a search).
   */
  lead: string | null;
  /** True for a category slug that isn't a category. */
  isUnknown: boolean;
}

/**
 * The eyebrow and title of a list named by its kind alone (Discover's shelves), or of a library
 * shelf (S1-E4-03), whose key is the shelf, or of someone's library (S1-E13-01), whose key is
 * their username.
 *
 * @param kind - the list
 * @param key - the shelf, for a library list
 * @param t - the discovery translations
 * @returns the eyebrow and title
 */
function namedListTitle(kind: ListKind, key: string, t: TFunction<'discovery'>): ListTitle {
  if (kind === 'library') {
    return {
      eyebrow: t('lists.libraryEyebrow'),
      title: t(`lists.libraryShelves.${key}`, { defaultValue: '' }),
      lead: null,
      isUnknown: false,
    };
  }
  // S1-E13-01: someone's library, named by their username (the cards carry only the writers').
  if (kind === 'reader_library') {
    return {
      eyebrow: t('lists.readerLibraryEyebrow'),
      title: t('lists.readerLibrary', { name: `@${key}` }),
      lead: null,
      isUnknown: false,
    };
  }
  // The lead: one sentence per list in the locale files; a list without one gets none.
  const lead = t(`lists.${kind}Lead`, { defaultValue: '' });
  return {
    eyebrow: t(`lists.${kind}Eyebrow`),
    title: t(`lists.${kind}`),
    lead: lead === '' ? null : lead,
    isUnknown: false,
  };
}

/**
 * Works out the eyebrow and title.
 *
 * @param request - the list
 * @param stories - the stories loaded so far (for the writer's name)
 * @returns the eyebrow, the title and whether the list exists
 */
export function useListTitle(request: ListRequest, stories: ListedStory[]): ListTitle {
  const { t } = useDiscoveryTranslation();
  const { categories, isLoaded } = useStoryCategories();
  const key = request.key ?? '';
  switch (request.kind) {
    case 'category': {
      // Step 1: a category page needs a real category; until the list loads, the slug's name.
      const isKnown = categories.some((category) => category.slug === key);
      return {
        eyebrow: t('lists.categoryEyebrow'),
        title: isKnown ? t(`categories.${key}`, { ns: 'writing' }) : '',
        lead: null,
        isUnknown: isLoaded && !isKnown,
      };
    }
    case 'tag':
      return {
        eyebrow: t('lists.tagEyebrow'),
        title: t('lists.tag', { tag: key }),
        lead: null,
        isUnknown: false,
      };
    case 'writer': {
      // Step 2: the writer's name comes with their stories; the username stands in before that.
      const name = stories[0]?.writer.displayName ?? `@${key}`;
      return {
        eyebrow: t('lists.writerEyebrow'),
        title: t('lists.writer', { name }),
        lead: null,
        isUnknown: false,
      };
    }
    case 'search':
      // S1-E5-04: the search page's "View more" for stories.
      return {
        eyebrow: t('lists.searchEyebrow'),
        title: t('lists.search', { term: key }),
        lead: null,
        isUnknown: false,
      };
    default:
      return namedListTitle(request.kind, key, t);
  }
}

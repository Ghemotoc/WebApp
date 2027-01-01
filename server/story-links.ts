/**
 * The links of a story page and of a chapter page in their first HTML (S1-E5-35, part 2).
 *
 * Why: a crawler that runs no JavaScript found no way from a story to its writer or to another
 * story. These are the links the screens show: on a story page the writer, the category, the tags
 * and "More by" the same writer (StoryWriterCard, ClassicAuthorCard, StoryFactsLine,
 * StoryTagChips, StorySuggestions); on a chapter page the story, the writer and the next chapter
 * (ChapterReaderHeader, ChapterNavigation). The genre lists are written by story-more-links.ts.
 * What a visitor may see: get_story_page() and more_by_writer() answer as they answer a visitor, so
 * ratings, blocks and removed works follow the database's rules. A story hidden in the visitor's
 * country and one behind the mature gate give no links at all.
 * A member's profile is linked only when profile_search_head() says search engines may list it, and
 * a member's chapter is never linked (Robert, 26 Nov 2026, 19:45 UTC: "the chapters of user
 * generated content should not be crawlable, just the book page").
 * Who calls it: server/page-links.ts. What it calls: server/link-parts.ts.
 */
import {
  localPath,
  storyLinks,
  type PageAnswers,
  type PageLink,
  type StoryRow,
} from './link-parts.ts';

/** One chapter in get_story_page()'s list; only the parts a link needs. */
interface ChapterRow {
  code?: unknown;
  number?: unknown;
  title?: unknown;
  status?: unknown;
}

/** The parts of get_story_page()'s answer the links need. */
interface StoryPageAnswer extends StoryRow {
  category_slug?: unknown;
  tags?: unknown[];
  chapters?: ChapterRow[];
  mature_gate?: unknown;
  unavailable_here?: unknown;
  app_only?: unknown;
}

/**
 * The first answer of one database function among a page's answers.
 *
 * @param answers - the page's answers, by request
 * @param name - the function ("rpc/get_story_page")
 * @returns the answer, or null when there is none
 */
function answerOf(answers: PageAnswers, name: string): unknown {
  return Object.entries(answers).find(([key]) => key.startsWith(`${name} `))?.[1] ?? null;
}

/**
 * The story behind the page, when a visitor sees its page without a question first.
 *
 * @param answers - the page's answers
 * @returns the story, or null for an unknown one, one hidden here and one behind the mature gate
 */
function openStory(answers: PageAnswers): StoryPageAnswer | null {
  const story = answerOf(answers, 'rpc/get_story_page') as StoryPageAnswer | null;
  if (story === null || typeof story.slug !== 'string') return null;
  const isClosed = story.unavailable_here === true || (story.mature_gate ?? null) !== null;
  return isClosed ? null : story;
}

/**
 * The link to a member's profile, when its owner lets search engines list it.
 *
 * @param story - the story
 * @param answers - the page's answers, profile_search_head()'s among them for a member's story
 * @returns one link or none; a classic's writer comes with the story's own links (storyLinks())
 */
function memberLinks(story: StoryPageAnswer, answers: PageAnswers): PageLink[] {
  const profile = answerOf(answers, 'rpc/profile_search_head') as { indexable?: unknown } | null;
  const { handle, display_name: name } = story.writer ?? {};
  if (profile?.indexable !== true) return [];
  if (typeof handle !== 'string' || typeof name !== 'string') return [];
  return [{ href: `/u/${encodeURIComponent(handle)}`, text: name }];
}

/**
 * A story page's own links.
 *
 * @param language - the page's language
 * @param categories - the categories' names in that language, by slug
 * @param answers - the page's answers
 * @returns the writer, the category, the tags and the writer's other works
 */
export function storyPageLinks(
  language: string,
  categories: Record<string, string | undefined>,
  answers: PageAnswers,
): PageLink[] {
  const story = openStory(answers);
  if (story === null) return [];
  // Step 1: the writer. The first of a story's own links is the page itself, so it is left out.
  const writer = [...storyLinks(story, language).slice(1), ...memberLinks(story, answers)];
  // Step 2: the category and the tags, each with a list of its own.
  const categorySlug = String(story.category_slug);
  const categoryName = categories[categorySlug];
  const category =
    categoryName === undefined
      ? []
      : [{ href: localPath(language, `/discover/c/${categorySlug}`), text: categoryName }];
  const tags = (story.tags ?? [])
    .filter((tag): tag is string => typeof tag === 'string')
    .map((tag) => ({
      href: localPath(language, `/discover/t/${encodeURIComponent(tag)}`),
      text: tag,
    }));
  // Step 3: "More by" the same writer.
  const moreBy = answerOf(answers, 'rpc/more_by_writer') as { stories?: StoryRow[] } | null;
  const works = (moreBy?.stories ?? []).flatMap((work) => storyLinks(work, language));
  return [...writer, ...category, ...tags, ...works];
}

/**
 * A chapter's name: its title, or its number as in the contents (book-contents-html.ts).
 *
 * @param chapter - the chapter
 * @returns the name
 */
function chapterName(chapter: ChapterRow): string {
  const title = typeof chapter.title === 'string' ? chapter.title.trim() : '';
  return title === '' ? String(chapter.number) : title;
}

/**
 * The next chapter of a classic.
 *
 * @param story - the story with its chapters in reading order
 * @param chapterCode - the chapter the page shows
 * @returns one link; none after the last chapter, for a member's story and for one read in the app
 */
function nextChapterLinks(story: StoryPageAnswer, chapterCode: string): PageLink[] {
  const isClassic = (story.writer?.classic_author ?? null) !== null;
  if (!isClassic || story.app_only === true) return [];
  const chapters = (story.chapters ?? []).filter((chapter) => chapter.status === 'published');
  const place = chapters.findIndex((chapter) => chapter.code === chapterCode);
  const next = place === -1 ? undefined : chapters[place + 1];
  if (typeof next?.code !== 'string') return [];
  const href = `/s/${encodeURIComponent(String(story.slug))}/${next.code}`;
  return [{ href, text: chapterName(next) }];
}

/**
 * A chapter page's own links.
 *
 * @param chapterCode - the chapter's code, from the address
 * @param language - the page's language
 * @param answers - the page's answers
 * @returns the story, its writer and the next chapter
 */
export function chapterPageLinks(
  chapterCode: string,
  language: string,
  answers: PageAnswers,
): PageLink[] {
  const story = openStory(answers);
  if (story === null) return [];
  return [
    ...storyLinks(story, language),
    ...memberLinks(story, answers),
    ...nextChapterLinks(story, chapterCode),
  ];
}

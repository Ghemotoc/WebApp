/**
 * The question each list page asks the database, written down once (S1-E5-39).
 *
 * Who uses it: two tests that hold both sides to the same table. The screen's is
 * src/features/discovery/components/StoryListPage.test.tsx, the server's is
 * server/start-data.test.ts. A page number then names the same stories in the first HTML and on
 * the screen.
 */

/** One address and what it asks browse_stories(). */
export interface ListQuestionCase {
  /** The address without its language. */
  path: string;
  /** The query: which part of the list. */
  query: string;
  /** The language of the page, for a visitor who has picked no reading languages. */
  language: 'en' | 'ro';
  question: Record<string, unknown>;
}

export const listQuestionCases: ListQuestionCase[] = [
  {
    path: '/discover/all/classics',
    query: '',
    language: 'en',
    question: { list_kind: 'classics', languages_first: 'en', page_size: 20, page_offset: 0 },
  },
  {
    path: '/discover/all/classics',
    query: '?page=205',
    language: 'ro',
    question: { list_kind: 'classics', languages_first: 'ro', page_size: 20, page_offset: 4080 },
  },
  {
    path: '/discover/all/new',
    query: '?page=2',
    language: 'en',
    question: { list_kind: 'new', language: 'en', page_size: 20, page_offset: 20 },
  },
  {
    path: '/discover/c/poetry',
    query: '',
    language: 'ro',
    question: {
      list_kind: 'category',
      list_key: 'poetry',
      language: 'ro',
      page_size: 20,
      page_offset: 0,
    },
  },
];

/**
 * Decides what the app gets to read while GitHub takes pictures of it on an iPhone and an iPad.
 *
 * Who calls it: server.ts, for every question of the app.
 * What it calls next: nothing; server.ts gives it the saved answers and the way to ask the live site.
 *
 * Anybody can download the pictures of a public repository, so no member may be on them. Two kinds
 * of answers exist:
 *   - Classics come from the live site, as every visitor gets them. Whatever isn't a classic is
 *     taken out here, before the app sees it.
 *   - Everything else comes from the saved answers of the Android picture test, which were made with
 *     invented people.
 */

/** Any value of a JSON file. */
export type Json = null | boolean | number | string | Json[] | { [name: string]: Json };

/** Questions with their answers, as in androidApp/src/test/pictures/answers. */
export type SavedAnswers = Record<string, Json>;

/** Asks the live site one question as a visitor. It fails when the site doesn't answer. */
export type AskLiveSite = (question: string, input: Json) => Promise<Json>;

/** What the app gets, or that nobody saved an answer to this question. */
export type Answer = { found: true; value: Json } | { found: false };

/** The lists that may come from the live site, cleaned of everything that isn't a classic. */
const liveLists = new Set(['classics', 'search']);

/** Questions about one story that a classic may answer itself. */
const classicQuestions = new Set([
  'get_story_page',
  'get_chapter',
  'get_public_story_plan',
  'story_series_line',
]);

/** Empty answers, so that a page without members' words still opens. */
const emptyAnswers: SavedAnswers = {
  chapter_comments: {
    comments_enabled: true,
    audience_allows_me: true,
    comments_paused_until: null,
    can_resume_comments: false,
    total: 0,
    has_more: false,
    comments: [],
  },
  paragraph_comment_counts: {
    comments_enabled: true,
    paragraphs: [],
    earlier: 0,
    parts: [],
    answered: [],
    chapter_comments: 0,
    readers_reached_end: 0,
  },
  search_writers: { total: 0, writers: [] },
  search_suggestion: null,
  story_series_line: null,
  classic_download: null,
  record_chapter_read: null,
};

/** The object behind a JSON value, or an empty one. */
function objectOf(value: Json | undefined): { [name: string]: Json } {
  return typeof value === 'object' && value !== null && !Array.isArray(value) ? value : {};
}

/** The same value always gives the same text, in whatever order its names stand. */
function inOneOrder(value: Json): string {
  if (Array.isArray(value)) return `[${value.map(inOneOrder).join(',')}]`;
  if (typeof value !== 'object' || value === null) return JSON.stringify(value);
  const names = Object.keys(value).sort();
  return `{${names.map((name) => `${JSON.stringify(name)}:${inOneOrder(value[name] ?? null)}`).join(',')}}`;
}

/** True for a story card or a story page whose writer is a classic author. */
function isClassic(story: Json | undefined): boolean {
  const writer = objectOf(objectOf(story).writer);
  return Object.keys(objectOf(writer.classic_author)).length > 0;
}

/** Answers the app's questions; it remembers which stories the live site called a classic. */
export class AppAnswers {
  /** Asks the live site. */
  private readonly askLiveSite: AskLiveSite;

  /** The saved answers by the question's name, and under it by what was asked. */
  private readonly saved = new Map<string, Map<string, Json>>();

  /** The slugs that the live site gave a classic author. */
  private readonly classics = new Set<string>();

  /** The questions nobody saved an answer to, by name only: a name holds nothing of a reader. */
  readonly missing = new Set<string>();

  /**
   * @param savedAnswers the saved files together, as "name {input}" or "table?columns".
   * @param askLiveSite asks the live site.
   */
  constructor(savedAnswers: SavedAnswers, askLiveSite: AskLiveSite) {
    this.askLiveSite = askLiveSite;
    for (const [question, answer] of Object.entries(savedAnswers)) {
      const space = question.indexOf(' {');
      // A table has no input, so its whole question is its name.
      const name = space < 0 ? question : question.slice(0, space);
      const input = space < 0 ? '{}' : inOneOrder(JSON.parse(question.slice(space + 1)) as Json);
      const answers = this.saved.get(name) ?? new Map<string, Json>();
      answers.set(input, answer);
      this.saved.set(name, answers);
    }
  }

  /**
   * The rows of a table.
   * @param question the table and its columns, as "settings?key,value".
   */
  table(question: string): Answer {
    return this.savedAnswer(question, {});
  }

  /**
   * The answer of a database function.
   * @param name the function, as "get_story_page".
   * @param input what the app sent with it.
   */
  async call(name: string, input: Json): Promise<Answer> {
    const asked = objectOf(input);
    // Step 1: a list of classics, or a search, from the live site and without other stories.
    if (name === 'browse_stories' && liveLists.has(String(asked.list_kind))) {
      return { found: true, value: await this.classicList(input) };
    }
    // Step 2: a saved answer to exactly this question.
    const saved = this.savedAnswer(name, input, false);
    if (saved.found) return saved;
    // Step 3: a classic's own page, chapter or world.
    const slug = asked.story_slug;
    if (classicQuestions.has(name) && typeof slug === 'string') {
      if (!(await this.isKnownClassic(slug))) return { found: true, value: null };
      return { found: true, value: await this.askLiveSite(name, input) };
    }
    // Step 4: an empty answer, or the nearest saved one.
    if (name in emptyAnswers) return { found: true, value: emptyAnswers[name] ?? null };
    return this.savedAnswer(name, input);
  }

  /** A list from the live site that keeps classics only. */
  private async classicList(input: Json): Promise<Json> {
    const answer = objectOf(await this.askLiveSite('browse_stories', input));
    const stories = Array.isArray(answer.stories) ? answer.stories.filter(isClassic) : [];
    for (const story of stories) this.classics.add(String(objectOf(story).slug));
    return { ...answer, stories };
  }

  /** Whether the live site says that this story is a classic. */
  private async isKnownClassic(slug: string): Promise<boolean> {
    if (this.classics.has(slug)) return true;
    const page = await this.askLiveSite('get_story_page', { story_slug: slug });
    if (isClassic(page)) this.classics.add(slug);
    return this.classics.has(slug);
  }

  /**
   * The saved answer to a question.
   * @param mayBeNear true takes another answer with the same name when this exact one is missing. It
   *   never does for a question about one story, or a page would show another story.
   */
  private savedAnswer(name: string, input: Json, mayBeNear = true): Answer {
    const answers = this.saved.get(name);
    const exact = answers?.get(inOneOrder(input));
    if (exact !== undefined) return { found: true, value: exact };
    const near = answers?.values().next();
    if (mayBeNear && near && !near.done && !('story_slug' in objectOf(input))) {
      return { found: true, value: near.value };
    }
    if (mayBeNear) this.missing.add(name);
    return { found: false };
  }
}

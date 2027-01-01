/**
 * The website content contract: the shape of each kind of CMS content and its limits (stories
 * S1-E11-06, S1-E11-10 and S1-E11-12; architecture 1.8.6, B31).
 *
 * Who uses it: the WebsiteContentStore (src/features/website/api/websiteContentStore.ts) parses
 * every row it reads with these schemas, and the editors (src/features/website/) use the limits
 * for their counters. The database checks the same limits before publishing
 * (cms_content_problems() in …_s1_e11_06_website_cms.sql), so the counter and the server agree.
 * When the website gets its own database (set-up OPEN), its store parses the same shapes.
 */
import { z } from 'zod';

/**
 * The kinds of website content, one store table for all of them: the four pages of S1-E11-06,
 * 10 and 12, then writing guides with their areas and authors (GUIDES-1; their shapes are in
 * src/schemas/guides.ts).
 */
export const websiteContentKinds = [
  'home_page',
  'notice',
  'help_page',
  'question',
  'guide',
  'guide_area',
  'guide_author',
] as const;
export type WebsiteContentKind = (typeof websiteContentKinds)[number];

/**
 * The home page's limits (proposals in S1-E11-06 criterion 5). The headline's two lines share
 * 40 characters between them.
 */
export const homePageLimits = {
  eyebrow: 50,
  // The two headline lines share 60 characters since the new look (NEWLOOK-3b; 40 before).
  headline: 60,
  lede: 170,
  button: 20,
  point: 30,
  sectionHeading: 60,
  cardTitle: 60,
  cardBody: 260,
  safetyLine: 200,
  rightsEyebrow: 30,
  rightsTitle: 60,
  rightsLine: 60,
  // The four bands lower down (LOOK-3).
  bandEyebrow: 30,
  bandHeading: 60,
  bandLede: 300,
  bandButton: 30,
  bandPointTitle: 60,
  bandPointBody: 200,
  // The landing in the new look (NEWLOOK-3b, board A02).
  heroNote: 160,
  factsLine: 160,
  partsLede: 160,
  partTab: 20,
  partHeading: 60,
  partBody: 260,
  partLink: 30,
  partNote: 120,
  partFigure: 6,
  partFigureLabel: 60,
  stepTitle: 60,
  stepBody: 200,
  stayTitle: 60,
  stayBody: 200,
  stayLink: 30,
  // The home page in the look of About us (S1-E11-85): Together's marked line and the words after
  // it, the class tools beside the figure, and the last band.
  markedLine: 80,
  markedLineRest: 160,
  classPoint: 30,
  closingBody: 260,
} as const;

/**
 * The search and share fields' limits (story S1-E11-37; bundle SEO-1b). Search results show about
 * 60 characters of a title and 160 of a description; the database refuses more than these
 * (cms_search_problems()), and the staff screen of SEO-1d warns outside the usual ranges.
 */
export const pageSearchLimits = { title: 70, description: 200 } as const;

/**
 * A page's search and share fields (S1-E11-37). Every field may stay empty: the server then uses
 * the page's own words (server/website-head.ts). `hidden` asks search engines not to list the page.
 * Optional on each page, so versions saved before SEO-1b still read.
 */
export const pageSearchSchema = z.object({
  title: z.string().default(''),
  description: z.string().default(''),
  hidden: z.boolean().default(false),
});
export type PageSearch = z.infer<typeof pageSearchSchema>;

/** One "Why write here" card. */
const whyCardSchema = z.object({ title: z.string(), body: z.string() });

/**
 * The gold "Your rights" card on the hero's cover wall (board Website-Home; bundle LOOK-2).
 * Optional, so versions saved before it existed still read; the page leaves it out while its
 * title is empty.
 */
const rightsCardSchema = z.object({ eyebrow: z.string(), title: z.string(), body: z.string() });
export type HomeRightsCard = z.infer<typeof rightsCardSchema>;

/** One of the writers' band's four short points (LOOK-3). */
const bandPointSchema = z.object({ title: z.string(), body: z.string() });

/**
 * One band lower down the home page (board Website-Home; bundle LOOK-3): a small label, a heading,
 * a paragraph and a button, with an optional second button. Optional, so versions saved before
 * the bands existed still read; the page leaves a band out while its heading is empty. Only the
 * writers' band has points.
 */
const homeBandSchema = z.object({
  eyebrow: z.string(),
  heading: z.string(),
  lede: z.string(),
  button: z.string(),
  secondaryButton: z.string().default(''),
  points: z.array(bandPointSchema).optional(),
});
export type HomeBand = z.infer<typeof homeBandSchema>;

/** One part of "Everything a story needs" (NEWLOOK-3b): its tab, heading, text and link. */
const storyPartSchema = z.object({
  tab: z.string(),
  heading: z.string(),
  body: z.string(),
  link: z.string(),
});

/**
 * "Everything a story needs, in one place" (NEWLOOK-3b, board A02): a heading, a line and four
 * parts behind tabs. Write adds the small editor's button, Together a reader's note and the
 * writer's answer, Classes a figure and its words. Optional, so versions saved before the new
 * look still read; the page leaves it out while it is empty.
 */
const storyPartsSchema = z.object({
  heading: z.string(),
  lede: z.string(),
  write: storyPartSchema.extend({ button: z.string() }),
  read: storyPartSchema,
  together: storyPartSchema.extend({
    note: z.string(),
    answer: z.string(),
    /** The sentence the reader marked and the words after it (S1-E11-85); both empty hides them. */
    line: z.string().default(''),
    lineRest: z.string().default(''),
  }),
  classes: storyPartSchema.extend({
    figure: z.string(),
    figureLabel: z.string(),
    /** The three class tools listed beside the figure (S1-E11-85). */
    points: z.array(z.string()).default([]),
  }),
});
export type HomeStoryParts = z.infer<typeof storyPartsSchema>;

/** "Start in 3 steps" (NEWLOOK-3b): a heading, three steps and the button under them. */
const stepsSchema = z.object({
  heading: z.string(),
  items: z.array(z.object({ title: z.string(), body: z.string() })).length(3),
  button: z.string(),
});
export type HomeSteps = z.infer<typeof stepsSchema>;

/**
 * "Why readers and writers stay" (NEWLOOK-3b): a heading, three cards with a title, a line and
 * a link, and the note and answer drawn on the middle card.
 */
const staySchema = z.object({
  heading: z.string(),
  cards: z.array(z.object({ title: z.string(), body: z.string(), link: z.string() })).length(3),
  note: z.string(),
  answer: z.string(),
});
export type HomeStay = z.infer<typeof staySchema>;

/**
 * The last band of the home page (S1-E11-85): "Every story starts tangled.", a line about the
 * guides and two buttons. The page leaves it out while its heading is empty.
 */
const closingSchema = z.object({
  heading: z.string(),
  body: z.string(),
  primaryButton: z.string(),
  secondaryButton: z.string(),
});
export type HomeClosing = z.infer<typeof closingSchema>;

/** The home page, one per market and language. */
export const homePageContentSchema = z.object({
  eyebrow: z.string(),
  headlineFirst: z.string(),
  headlineSecond: z.string(),
  /**
   * The word that once got a gold underline. Nothing draws it since LOGO-2 (Robert, 11 Nov 2026),
   * and the editor no longer shows it; it stays so every stored page version still reads.
   */
  underlinedWord: z.string().optional(),
  lede: z.string(),
  primaryButton: z.string(),
  secondaryButton: z.string(),
  /**
   * The parts below are retired since the new look (NEWLOOK-3b): nothing draws them and the
   * editor no longer shows them. They stay optional so every stored page version still reads.
   */
  points: z.array(z.string()).optional(),
  rightsCard: rightsCardSchema.optional(),
  whyHeading: z.string().optional(),
  whyCards: z.array(whyCardSchema).optional(),
  safetyHeading: z.string().optional(),
  safetyLines: z.array(z.string()).optional(),
  questionsHeading: z.string(),
  writeBand: homeBandSchema.optional(),
  communityBand: homeBandSchema.optional(),
  firstStoryBand: homeBandSchema.optional(),
  appsBand: homeBandSchema.optional(),
  /** The line under the hero's buttons ("Free to read and write."). */
  heroNote: z.string().default(''),
  /** The facts line in the lilac strip under the hero. */
  factsLine: z.string().default(''),
  storyParts: storyPartsSchema.optional(),
  steps: stepsSchema.optional(),
  stay: staySchema.optional(),
  closing: closingSchema.optional(),
  /** The search and share fields (S1-E11-37). */
  search: pageSearchSchema.optional(),
});
export type HomePageContent = z.infer<typeof homePageContentSchema>;

/** Where a question shows (S1-E11-12 criterion 2). */
export const questionPlaces = ['home', 'help', 'both'] as const;
export type QuestionPlace = (typeof questionPlaces)[number];

/** The question limits: the question and its answer (safe Markdown). */
export const questionLimits = { question: 160, answer: 1500 } as const;

/** A question, one per market and language. */
export const questionContentSchema = z.object({
  question: z.string(),
  /** The answer, in the safe Markdown subset. */
  answer: z.string(),
  position: z.number().int(),
  showOn: z.enum(questionPlaces),
  /** Legal wording (age, consent, privacy, reporting, messaging, money): the editor reminds staff. */
  isLegal: z.boolean().default(false),
});
export type QuestionContent = z.infer<typeof questionContentSchema>;

/** The help page limits. */
export const helpPageLimits = { title: 80, section: 40, body: 20000 } as const;

/** The six groups of the Help page, in their order (S1-E20-04). The table help_groups holds their names. */
export const helpGroupKeys = ['start', 'account', 'read', 'write', 'together', 'safety'] as const;
export type HelpGroupKey = (typeof helpGroupKeys)[number];

/** A help page, one per market and language; its address is the entry key. */
export const helpPageContentSchema = z.object({
  title: z.string(),
  /** The name of the page's group in the page's language, shown above the page and in the apps. */
  section: z.string(),
  /**
   * The next three are kept once for every language, outside the text (S1-E20-04), and the database
   * adds them for readers. A page that is in no group yet has none of them.
   */
  group: z.enum(helpGroupKeys).optional().catch(undefined),
  /** The page's place among the help pages: a lower number comes first. */
  order: z.number().optional(),
  /** 1 to 3 for a page in the note beside the search. */
  notePlace: z.number().optional(),
  /** The page, in the safe Markdown subset. */
  body: z.string(),
  isLegal: z.boolean().default(false),
  /** The search and share fields (S1-E11-37). */
  search: pageSearchSchema.optional(),
});
export type HelpPageContent = z.infer<typeof helpPageContentSchema>;

/** A notice's types; each has its own design-token colours (S1-E11-10). */
export const noticeTypes = ['news', 'contest', 'important'] as const;
export type NoticeType = (typeof noticeTypes)[number];

/** Where a notice shows. */
export const noticePlaces = ['all', 'home'] as const;
export type NoticePlace = (typeof noticePlaces)[number];

/**
 * Who sees a notice: everyone, or only people who are signed in (NOTICE-1; Robert, 22 Dec 2026).
 * News about something only members have agreed to, such as a new Privacy notice, is for members.
 */
export const noticeAudiences = ['everyone', 'members'] as const;
export type NoticeAudience = (typeof noticeAudiences)[number];

/** A notice's text limit, in each language (proposal in S1-E11-10). */
export const noticeTextLimit = 120;

/** A notice: one per market, with the text in every language of the market. */
export const noticeContentSchema = z.object({
  /** The text by language code ("ro", "en"). */
  texts: z.record(z.string(), z.string()),
  /** An optional link to one of our own pages ("/discover"). */
  link: z.string().nullable().default(null),
  noticeType: z.enum(noticeTypes),
  showOn: z.enum(noticePlaces),
  /** Notices written before NOTICE-1 have no audience: they stay for everyone. */
  audience: z.enum(noticeAudiences).default('everyone'),
});
export type NoticeContent = z.infer<typeof noticeContentSchema>;

/** Every entry key: a lower-case web address part (the database checks the same pattern). */
export const entryKeySchema = z.string().regex(/^[a-z0-9][a-z0-9-]{0,59}$/);

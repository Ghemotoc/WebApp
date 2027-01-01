/**
 * The writing guides contract: the shape and limits of a guide, a guide area and a guide author
 * (story GUIDES-1; spec "Guides: writing guides research, content, pages and staff tools", boards
 * A11 to A15).
 *
 * Who uses it: the WebsiteContentStore (src/features/website/api/websiteContentStore.ts) parses
 * every guide row it reads with these schemas; the Guides pages (GUIDES-2), the staff editor
 * (GUIDES-4) and the app bands (GUIDES-5) read the parsed shapes. The database checks the same
 * limits before publishing (cms_guide_kind_problems() in …_guides1_guide_content_kind.sql), so
 * the editor's counters and the server agree.
 * Guides are website page text, so their words live only in the CMS, never in the locale files
 * (CLAUDE.md rule 4).
 */
import { z } from 'zod';
import {
  guideChallengeParts,
  guideExampleParts,
  guideTopPictureParts,
  readGuideBlocks,
} from './guideBlocks';
import { pageSearchSchema } from './websiteContent';

/** The guide kinds of website content (GUIDES-1), stored beside the other CMS kinds. */
export const guideContentKinds = ['guide', 'guide_area', 'guide_author'] as const;
export type GuideContentKind = (typeof guideContentKinds)[number];

/** The guide area entry that holds the Guides home page's own title and line. */
export { guidesHomeAreaKey } from '../lib/guideOrder';

/** How far into an area a guide sits: the board A12 shows "First steps" and "Going further". */
export const guideLevels = ['first_steps', 'going_further'] as const;
export type GuideLevel = (typeof guideLevels)[number];

/**
 * A guide's limits, the same as cms_guide_problems() and its helpers in the database. Only the title
 * and the card line have a longest length, because cards, link pictures and search results cut them;
 * no other text of a guide has one (Robert, 28 Dec 2026; S1-E11-125).
 */
export const guideLimits = {
  title: 80,
  summary: 140,
  related: 3,
  minutes: 99,
  tryItMinutes: 99,
} as const;

/** A guide area's and a guide author's limits (cms_guide_kind_problems()). */
export const guideAreaLimits = { title: 60, summary: 200 } as const;
export const guideAuthorLimits = { name: 60, role: 80, bio: 400 } as const;

/**
 * One numbered step: a heading in bold, a body in the safe Markdown subset and its visual blocks. The
 * body makes sense on its own, because the apps show no blocks (S1-E11-125).
 */
const guideStepSchema = z.object({
  heading: z.string(),
  body: z.string(),
  blocks: z.unknown().transform(readGuideBlocks).optional(),
});
export type GuideStep = z.infer<typeof guideStepSchema>;

/**
 * The classic example box (board A13): a book from the library that shows the step at work,
 * with an optional link to read it ("Read the first chapter").
 */
const guideExampleSchema = z.object({
  title: z.string(),
  author: z.string(),
  text: z.string(),
  /** One of our own addresses, such as "/s/the-metamorphosis"; empty for none. */
  link: z.string().default(''),
  ...guideExampleParts,
});
export type GuideExample = z.infer<typeof guideExampleSchema>;

/**
 * "Try it": an exercise with how long it takes (board A13), and since S1-E11-125 the parts of a
 * challenge. The apps can't read a guide without `text`, so it always says what to write.
 */
const guideTryItSchema = z.object({
  title: z.string(),
  text: z.string(),
  minutes: z.coerce.number().int(),
  ...guideChallengeParts,
});
export type GuideTryIt = z.infer<typeof guideTryItSchema>;

/**
 * Where the app shows a guide besides its area (GUIDES-5): staff pick each one. "write" is the
 * empty Write page's "Guides for a first story" (GUIDES-6).
 */
export const guidePickPlaces = ['guides_home', 'home', 'hub', 'write'] as const;
export type GuidePickPlace = (typeof guidePickPlaces)[number];

/** One writing guide; its address is the entry key, under its area's address. */
export const guideContentSchema = z.object({
  title: z.string(),
  /** The one line on a guide's card (board A11). */
  summary: z.string(),
  /** The line under the title on the guide's own page; the card line when empty (board A13). */
  subtitle: z.string().default(''),
  /** The address of the guide's area, such as "start". */
  area: z.string(),
  level: z.enum(guideLevels),
  /** Its place in the area, smallest first. */
  order: z.coerce.number().int(),
  /** About how many minutes it takes to read. */
  minutes: z.coerce.number().int(),
  /** The paragraph before the steps, in the safe Markdown subset. */
  intro: z.string(),
  steps: z.array(guideStepSchema),
  /** The classic example, shown after the first step. */
  example: guideExampleSchema.optional(),
  tryIt: guideTryItSchema,
  /** Up to three guides for "Next", by address. */
  related: z.array(z.string()).default([]),
  /** The address of the guide author credited in the byline. */
  author: z.string(),
  /** Where else the app shows it (GUIDES-5). */
  picks: z.array(z.enum(guidePickPlaces)).default([]),
  /** The day staff check it again (GUIDES-4 "Due for review"); never shown to visitors. */
  reviewBy: z.string().optional(),
  /** The picture beside the title, with its description and caption (S1-E11-125). */
  ...guideTopPictureParts,
  /** The search and share fields (S1-E11-37). */
  search: pageSearchSchema.optional(),
});
export type GuideContent = z.infer<typeof guideContentSchema>;

/**
 * A guide's card: the fields guide_cards() returns for every live guide (S1-E5-42). The lists, the
 * cards and the guides' order need no more, so the steps and the exercise stay in the database
 * until a reader opens the guide.
 */
export const guideCardSchema = guideContentSchema.pick({
  title: true,
  summary: true,
  area: true,
  level: true,
  order: true,
  minutes: true,
  picks: true,
  related: true,
  author: true,
});
export type GuideCardContent = z.infer<typeof guideCardSchema>;

/**
 * The line icons an area card can show (NEWLOOK-4d, board A11); drawn by GuideAreaIcon. Staff pick
 * one in the area editor; an area saved before the pick existed falls back to areaIconOf().
 */
export const guideAreaIcons = ['spark', 'people', 'book', 'list', 'quote', 'send'] as const;
export type GuideAreaIconName = (typeof guideAreaIcons)[number];

/** One guide area (board A12), or the Guides home page's own words when its key is "home". */
export const guideAreaContentSchema = z.object({
  title: z.string(),
  summary: z.string(),
  order: z.coerce.number().int(),
  /** The icon on its card on the Guides home (NEWLOOK-4d); none chosen reads the default. */
  icon: z.enum(guideAreaIcons).optional().catch(undefined),
  search: pageSearchSchema.optional(),
});
export type GuideAreaContent = z.infer<typeof guideAreaContentSchema>;

/** A staff member credited on guides (board A15). No photo (the team never uses a made-up one). */
export const guideAuthorContentSchema = z.object({
  name: z.string(),
  /** The line under the name, such as "Founder". */
  role: z.string(),
  bio: z.string(),
});
export type GuideAuthorContent = z.infer<typeof guideAuthorContentSchema>;

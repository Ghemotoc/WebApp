/**
 * The visual blocks of a writing guide, and the parts a guide's exercise and example may have
 * (story S1-E11-125; names agreed by Quinn, 28 Dec 2026).
 *
 * A step holds a list `blocks`. There are six types: a picture with marks, scenes beside each other,
 * one marked scene, a filled card, a line in time and a checklist.
 * Who uses it: src/schemas/guides.ts reads every guide with it, for the guide page (S1-E11-126) and
 * the staff form. The database checks the same shape before publishing: cms_guide_block_problems()
 * in …_s1_e11_125_guide_blocks.sql.
 * No text here has a longest length (Robert, 28 Dec 2026: "The design should accommodate your
 * writing, not vice versa.").
 */
import { z } from 'zod';

/** A text a published block always has. A draft may lack it, so it reads as empty. */
const neededWords = z.string().default('');
/** A text that may be left out. */
const optionalWords = z.string().optional();
/** A number that is the same in every language; empty in a draft. */
const settingNumber = z.number().nullish();

/** A picture file in public/guide-pictures/, with its size, so the page keeps its place while it loads. */
export const guidePictureSchema = z.object({
  file: neededWords,
  width: settingNumber,
  height: settingNumber,
});
export type GuidePicture = z.infer<typeof guidePictureSchema>;

/** One point of a line in time. A point that stands out has a title. */
export const guideTimePointSchema = z.object({
  title: optionalWords,
  line: neededWords,
  standsOut: z.boolean().optional(),
});
export type GuideTimePoint = z.infer<typeof guideTimePointSchema>;

/** A mark on a scene: the phrase stands in the scene exactly once, letter for letter. */
const guidePhraseMarkSchema = z.object({ phrase: neededWords, note: neededWords });
export type GuidePhraseMark = z.infer<typeof guidePhraseMarkSchema>;

/** A mark on a picture: x and y are 0 to 100, counted from the top left corner. */
const guidePictureMarkSchema = z.object({
  x: settingNumber,
  y: settingNumber,
  title: neededWords,
  note: neededWords,
  source: optionalWords,
});

/** One card of the scenes block. */
const guideSceneCardSchema = z.object({
  title: neededWords,
  lineBefore: optionalWords,
  crossedOutLine: optionalWords,
  scene: neededWords,
  source: optionalWords,
  timePoints: z.array(guideTimePointSchema).optional(),
  marks: z.array(guidePhraseMarkSchema).optional(),
});

/** Where a block stands: 0 before the text, 1 after its first paragraph; left out, at the end. */
const place = { afterParagraph: settingNumber };

const pictureWithMarksSchema = z.object({
  type: z.literal('pictureWithMarks'),
  ...place,
  picture: guidePictureSchema.nullish(),
  altText: neededWords,
  caption: neededWords,
  marks: z.array(guidePictureMarkSchema).optional(),
});
const scenesSchema = z.object({
  type: z.literal('scenes'),
  ...place,
  question: optionalWords,
  cards: z.array(guideSceneCardSchema).default([]),
});
const markedSceneSchema = z.object({
  type: z.literal('markedScene'),
  ...place,
  scene: neededWords,
  marks: z.array(guidePhraseMarkSchema).default([]),
});
const filledCardSchema = z.object({
  type: z.literal('filledCard'),
  ...place,
  name: neededWords,
  line: optionalWords,
  rows: z
    .array(z.object({ label: neededWords, text: neededWords, chapter: optionalWords }))
    .default([]),
});
const lineInTimeSchema = z.object({
  type: z.literal('lineInTime'),
  ...place,
  timePoints: z.array(guideTimePointSchema).default([]),
});
const checklistSchema = z.object({
  type: z.literal('checklist'),
  ...place,
  questions: z.array(z.string()).default([]),
});

/** One block of a step; `type` says which. */
export const guideBlockSchema = z.discriminatedUnion('type', [
  pictureWithMarksSchema,
  scenesSchema,
  markedSceneSchema,
  filledCardSchema,
  lineInTimeSchema,
  checklistSchema,
]);
export type GuideBlock = z.infer<typeof guideBlockSchema>;
export type GuideBlockType = GuideBlock['type'];

/** The block types, in the order the staff form offers them. */
export const guideBlockTypes = [
  'scenes',
  'markedScene',
  'filledCard',
  'lineInTime',
  'checklist',
  'pictureWithMarks',
] as const satisfies readonly GuideBlockType[];

/**
 * Reads a step's blocks one by one. A block this version of the site doesn't know, or can't read, is
 * left out, so an open tab older than the text still shows the guide.
 *
 * @param blocks - what the database holds
 * @returns the blocks that can be shown
 */
export function readGuideBlocks(blocks: unknown): GuideBlock[] {
  if (!Array.isArray(blocks)) return [];
  return blocks.flatMap((block: unknown) => {
    const parsed = guideBlockSchema.safeParse(block);
    return parsed.success ? [parsed.data] : [];
  });
}

/**
 * The parts that turn the exercise (`tryIt`) into a challenge. Each may be left out; one that can't be
 * read is left out too, because a guide never disappears for an extra.
 */
export const guideChallengeParts = {
  limit: optionalWords.catch(undefined),
  rules: z.array(z.string()).optional().catch(undefined),
  timePoints: z.array(guideTimePointSchema).optional().catch(undefined),
  question: optionalWords.catch(undefined),
  sample: optionalWords.catch(undefined),
  explanation: optionalWords.catch(undefined),
};

/** The parts the classic example may have beside its title, author, text and link. */
export const guideExampleParts = {
  heading: optionalWords.catch(undefined),
  quote: optionalWords.catch(undefined),
  picture: guidePictureSchema.nullish().catch(undefined),
  pictureAlt: optionalWords.catch(undefined),
};

/** The picture at the top of a guide. */
export const guideTopPictureParts = {
  picture: guidePictureSchema.nullish().catch(undefined),
  pictureAlt: optionalWords.catch(undefined),
  pictureCaption: optionalWords.catch(undefined),
};

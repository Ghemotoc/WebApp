/**
 * The story forms' rules, shared by the forms and any later server code that checks the same
 * answers (stories S1-E3-01, S1-E3-05, S1-E3-06; architecture 1.5: one zod schema in the
 * browser and on the server).
 *
 * Who uses it: useNewStoryForm (src/features/writing/hooks/) checks the answers before sending
 * them to create_story(). The database checks them again (supabase/migrations/…_s1_e3_01_stories.sql),
 * because the screen is never the protection (architecture 1.1, principle 3).
 * Each message is a translation key in src/locales/<language>/writing.json.
 */
import { z } from 'zod';

import {
  writerColourKeys,
  writerCoverDesignKeys,
  type CoverColourKey,
} from '@/components/covers/coverDesigns';
import { MAXIMUM_TAG_LENGTH, MAXIMUM_TAGS, normaliseTag } from '@/features/writing/lib/tags';
import type { Database } from '@/lib/database.types';

/** The title's limit: 200 characters with spaces, as on Amazon KDP (Robert, 11 Dec 2026, TITLES-1; board 4.2 said 120). */
export const MAXIMUM_TITLE_LENGTH = 200;

/** The blurb's limit (board 4.2: "of 500 characters"). */
export const MAXIMUM_BLURB_LENGTH = 500;

/**
 * A cover choice: automatic (nothing stored), drawn (a design and two palette colours) or an
 * uploaded picture (its path in the covers bucket, registered for the picture check, S1-E10-05).
 */
export const storyCoverSchema = z.discriminatedUnion('kind', [
  z.object({ kind: z.literal('automatic') }),
  z.object({ kind: z.literal('upload'), tallPath: z.string().min(1).max(200) }),
  z.object({
    kind: z.literal('drawn'),
    // Only what a writer can pick: the twelve new-look colours and their designs (NEWLOOK-1b).
    // The colours from before the new look are refused here and by the database.
    design: z.enum(writerCoverDesignKeys),
    background: z.enum(writerColourKeys as [CoverColourKey, ...CoverColourKey[]]),
    accent: z.enum(writerColourKeys as [CoverColourKey, ...CoverColourKey[]]),
  }),
]);

/** A cover choice as the form keeps it. */
export type StoryCoverChoice = z.infer<typeof storyCoverSchema>;

/**
 * The cover as create_story() and update_my_story() read it: an upload's path travels as
 * tall_path (the database's name); the other kinds go as they are.
 *
 * @param cover - the form's choice
 * @returns the JSON for the database
 */
export function coverJsonFor(cover: StoryCoverChoice): Record<string, string> {
  if (cover.kind === 'upload') return { kind: 'upload', tall_path: cover.tallPath };
  return { ...cover };
}

/** The four ratings, youngest first (Q17; the database enum story_rating). */
export const storyRatings = ['all_ages', '13_plus', '16_plus', '18_plus'] as const;

/** A rating as stored. */
export type StoryRating = Database['public']['Enums']['story_rating'];

/**
 * The three ratings people see and pick (S1-E3-15; Robert, 3 Dec 2026): Everyone, Young Adult and
 * Adult. Everyone stands for two stored ratings, all_ages and 13_plus, because both are open to
 * every member and visitor (rating_allows()). A new choice of Everyone saves all_ages.
 */
export const ratingChoices = ['all_ages', '16_plus', '18_plus'] as const;

/**
 * Whether a stored rating is shown as Everyone (S1-E3-15).
 *
 * @param rating - the stored rating
 * @returns true for all_ages and 13_plus
 */
export function isForEveryone(rating: StoryRating): boolean {
  return rating === 'all_ages' || rating === '13_plus';
}

/**
 * The three choices for a field that already holds a rating (S1-E3-15). A story saved as 13_plus
 * keeps that value under the name Everyone until its writer picks again, so opening and saving
 * the form changes nothing.
 *
 * @param stored - the rating in the field now, or null while none is picked
 * @returns the ratings to offer, youngest first, never two that are both called Everyone
 */
export function ratingChoicesFor(stored: StoryRating | null): StoryRating[] {
  return ratingChoices.map((choice) =>
    choice === 'all_ages' && stored === '13_plus' ? '13_plus' : choice,
  );
}

/** The youngest reader each rating allows; the copy says "hidden from anyone under N". */
export const ratingMinimumAge: Record<StoryRating, number> = {
  all_ages: 0,
  '13_plus': 13,
  '16_plus': 16,
  '18_plus': 18,
};

/** The writer's AI answers (Q24; the database enum ai_disclosure). */
export const aiDisclosures = ['no_ai', 'ai_brainstorming', 'partly_ai_written'] as const;

/** An AI answer as stored. */
export type AiDisclosure = Database['public']['Enums']['ai_disclosure'];

/**
 * Why a story is 16+ or 18+ (SPONSORS-f; Robert, 2 Nov 2026), in the form's order. The database
 * enum story_rating_reason holds the same list.
 */
export const storyRatingReasons = [
  'sexual_content',
  'nudity',
  'graphic_violence',
  'strong_language',
  'drugs',
  'self_harm',
  'dark_themes',
] as const satisfies readonly Database['public']['Enums']['story_rating_reason'][];

/** One reason as stored. */
export type StoryRatingReason = Database['public']['Enums']['story_rating_reason'];

/** The ratings that need reasons (SPONSORS-f). */
export const ratingsWithReasons: readonly StoryRating[] = ['16_plus', '18_plus'];

/** The content note's limit (S1-E3-06). */
export const MAXIMUM_CONTENT_NOTE_LENGTH = 300;

/** The ratings that may carry abuse or coercion as a theme (17 Oct 2026, 10:36). */
const ratingsAllowingAbuseTheme: readonly StoryRating[] = ['16_plus', '18_plus'];

/**
 * The labels (S1-E3-06): the rating and the AI answer are required; a story about abuse or
 * coercion must be 16+ or 18+ with a content note. The database checks the same rules in
 * check_story_labels().
 */
const storyLabelsShape = {
  rating: z.enum(storyRatings, { error: 'errors.ratingRequired' }),
  isFanFiction: z.boolean(),
  isParody: z.boolean(),
  dealsWithAbuseOrCoercion: z.boolean(),
  contentNote: z.string().trim().max(MAXIMUM_CONTENT_NOTE_LENGTH, 'errors.contentNoteTooLong'),
  aiDisclosure: z.enum(aiDisclosures, { error: 'errors.aiRequired' }),
  // Why it is 16+ or 18+ (SPONSORS-f); the rules below ask for at least one then.
  ratingReasons: z.array(z.enum(storyRatingReasons)),
};

/** The labels the rules that span fields read. */
interface LabelsForRules {
  dealsWithAbuseOrCoercion: boolean;
  rating: StoryRating;
  contentNote: string;
  ratingReasons: StoryRatingReason[];
}

/**
 * The rules that span fields: 16+ and 18+ say why (SPONSORS-f), and abuse or coercion as a theme
 * needs 16+ or 18+ and a content note (17 Oct 2026, 10:36). Applied last, because zod drops
 * refinements when a schema is extended.
 */
function labelRules(labels: LabelsForRules, context: z.RefinementCtx) {
  // Step 0: a 16+ or 18+ story says why (Robert, 2 Nov 2026; network ads read the reasons).
  if (ratingsWithReasons.includes(labels.rating) && labels.ratingReasons.length === 0) {
    context.addIssue({
      code: 'custom',
      path: ['ratingReasons'],
      message: 'errors.ratingReasonsMissing',
    });
  }
  if (!labels.dealsWithAbuseOrCoercion) return;
  // Step 1: abuse or coercion as a theme needs the 16+ or 18+ rating.
  if (!ratingsAllowingAbuseTheme.includes(labels.rating)) {
    context.addIssue({ code: 'custom', path: ['rating'], message: 'errors.abuseNeedsRating' });
  }
  // Step 2: and a content note, so readers know before they open it.
  if (labels.contentNote === '') {
    context.addIssue({ code: 'custom', path: ['contentNote'], message: 'errors.abuseNeedsNote' });
  }
}

/** Who can read a story (NEW-1): everyone, anyone with the link, or only the writer. */
export const storyVisibilities = ['public', 'unlisted', 'private'] as const;

/** One of storyVisibilities. */
export type StoryVisibility = (typeof storyVisibilities)[number];

/** At most this many countries in "Set in" (CALM-9, board D02; stories_set_in_countries_are_codes). */
export const MAXIMUM_SET_IN_COUNTRIES = 5;

/** At most this many genres per story (S1-E3-01; stories_genre_slugs_are_keys). */
export const MAXIMUM_GENRES = 3;

/** At most this many moods per story (MOODS-1; stories_mood_slugs_are_keys). */
export const MAXIMUM_STORY_MOODS = 2;

/** The answers on the new story form, before the rules that span fields. */
const newStoryShape = z.object({
  // The form makes the story's ID (crypto.randomUUID()) so the automatic cover is known before
  // the story exists (S1-E3-13); the database refuses an ID already in use.
  storyId: z.uuid('errors.storyIdInvalid'),
  title: z
    .string()
    .trim()
    .min(1, 'errors.titleMissing')
    .max(MAXIMUM_TITLE_LENGTH, 'errors.titleTooLong'),
  blurb: z.string().trim().max(MAXIMUM_BLURB_LENGTH, 'errors.blurbTooLong'),
  languageCode: z.string().min(1, 'errors.languageMissing'),
  categorySlug: z.string().min(1, 'errors.categoryMissing'),
  tags: z
    .array(z.string().trim().min(1).max(MAXIMUM_TAG_LENGTH, 'errors.tagTooLong'))
    .max(MAXIMUM_TAGS, 'errors.tooManyTags')
    // Look-alikes count as one tag, so two of them are a mistake the form prevents.
    .refine((tags) => new Set(tags.map(normaliseTag)).size === tags.length, 'errors.duplicateTag'),
  cover: storyCoverSchema,
  /**
   * Where the story takes place (CALM-9, board D02 "Set in"): two-letter codes, at most five;
   * saved through set_my_story_set_in_countries(), which cleans them again.
   */
  setInCountries: z
    .array(z.string().regex(/^[A-Z]{2}$/, 'errors.setInInvalid'))
    .max(MAXIMUM_SET_IN_COUNTRIES, 'errors.setInTooMany'),
  /**
   * The story's bookshop genres (S1-E3-01; Robert, 26 Nov 2026): genres.slug keys, at most
   * three; saved through set_my_story_genres(), which checks each against the genre list and the
   * story's rating again (an 18+ genre needs an 18+ story).
   */
  genreSlugs: z
    .array(z.string().regex(/^[a-z_]{2,40}$/, 'errors.genreInvalid'))
    .max(MAXIMUM_GENRES, 'errors.genresTooMany'),
  /**
   * The story's moods (MOODS-1; Robert, 17 Dec 2026): moods.slug keys, at most two; saved
   * through set_my_story_moods(), which checks each against the list again.
   */
  moodSlugs: z
    .array(z.string().regex(/^[a-z_]{2,40}$/, 'errors.moodInvalid'))
    .max(MAXIMUM_STORY_MOODS, 'errors.moodsTooMany'),
  /** Who can read it (NEW-1); the wizard's step 4, saved through its own function. */
  visibility: z.enum(storyVisibilities),
  ...storyLabelsShape,
});

/**
 * The new story form's answers, with the label rules (S1-E3-06). A new story needs a blurb
 * (NEWLOOK-7a, board D02: "Write a blurb to go on: one or two sentences"); story settings keeps
 * it optional, so a story saved before can still change its other settings.
 */
export const newStorySchema = newStoryShape
  .extend({
    blurb: z
      .string()
      .trim()
      .min(1, 'errors.blurbMissing')
      .max(MAXIMUM_BLURB_LENGTH, 'errors.blurbTooLong'),
  })
  .superRefine(labelRules);

/** The checked answers. */
export type NewStoryInput = z.infer<typeof newStorySchema>;

/**
 * The colours a writer may pick for their story's quote and picture cards (IDEAS-1c): the board's
 * nine palette colours. The database's stories_card_colour_on_palette check holds the same list.
 */
export const cardColourKeys = [
  'plum',
  'violet',
  'gold',
  'ink',
  'lilac',
  'blush',
  'sky',
  'sage',
  'paper',
] as const;

/**
 * Who may add comments while they are on (MUST-1a; the check on stories.comment_audience):
 * everyone, or only people who follow the writer.
 */
export const commentAudiences = ['everyone', 'followers'] as const;

/** One of commentAudiences. */
export type CommentAudience = (typeof commentAudiences)[number];

/**
 * How long a writer pauses new comments (bundle CALM-8; IDEA-20261109-8): 24 hours, 3 days or 7
 * days, the idea's three lengths. update_my_story() works out the end from these on the
 * database's clock.
 */
export const commentPauseLengths = ['24h', '3d', '7d'] as const;

/** One of commentPauseLengths. */
export type CommentPauseLength = (typeof commentPauseLengths)[number];

/**
 * What the story settings form asks of the pause when it saves: a length pauses new comments from
 * the save, 'off' ends a pause that runs. update_my_story() refuses anything else
 * (check_violation).
 */
export const commentPauseChoices = [...commentPauseLengths, 'off'] as const;

/** One of commentPauseChoices. */
export type CommentPauseChoice = (typeof commentPauseChoices)[number];

/** The story settings form's answers (S1-E3-05): the same fields plus status, comments and the sharing switches. */
export const storySettingsSchema = newStoryShape
  .omit({ storyId: true })
  .extend({
    completionStatus: z.enum(['ongoing', 'completed']),
    commentsEnabled: z.boolean(),
    /** Who may comment while comments are on (MUST-1a; stories.comment_audience). */
    commentAudience: z.enum(commentAudiences),
    /**
     * The pause of new comments asked for in this save (CALM-8), or null to leave it as it is, so
     * saving another setting never starts a pause again.
     */
    commentPause: z.enum(commentPauseChoices).nullable(),
    /** The writer's switch for quote cards (S1-E4-07) and passage links (S1-E4-11). */
    quoteCardsEnabled: z.boolean(),
    /** The writer's switch for sharing the chapters' pictures (S1-E4-11). */
    pictureSharingEnabled: z.boolean(),
    /** The palette colour readers' new cards start in, or null for our default (IDEAS-1c). */
    cardColour: z.enum(cardColourKeys).nullable(),
    /** "In the app only" (S1-E3-08, GAPS-15); saved through its own function. */
    isAppOnly: z.boolean(),
    /**
     * The countries where the story is hidden (COUNTRY-1, board D07): two-letter codes, at most
     * 60; saved through its own function, which cleans them again.
     */
    hiddenInCountries: z.array(z.string().regex(/^[A-Z]{2}$/)).max(60),
  })
  .superRefine(labelRules);

/** The checked settings. */
export type StorySettingsInput = z.infer<typeof storySettingsSchema>;

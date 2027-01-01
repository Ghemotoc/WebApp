/**
 * Reads and makes the signed-in writer's stories (story S1-E3-01).
 *
 * Who calls it: the hooks in src/features/writing/hooks/.
 * What it calls next: Supabase.
 * - Reading the form's categories: the categories table (categories_select_public). The languages
 *   need no read: every language of the world may be picked (src/lib/world-languages.ts, S1-E3-01).
 * - Making a story: create_story() (supabase/migrations/…_s1_e3_01_stories.sql), which answers
 *   {outcome: 'ok', slug} or {outcome: 'not_active'} when the account may not write yet.
 * - Reading the writer's own stories: stories with their tags, category and live chapters,
 *   through stories_select_own, story_tags_select_own and chapters_select_own (a writer reads
 *   only their own rows), deleted stories included so "Recently deleted" can offer undo (S1-E3-05).
 * - Settings (S1-E3-05): update_my_story(), delete_my_story() and restore_my_story()
 *   (supabase/migrations/…_s1_e3_05_story_settings.sql), which answer with an outcome.
 * - The labels (S1-E3-06): create_story() and update_my_story() take a `labels` object
 *   (…_s1_e3_06_ratings_and_labels.sql, check_story_labels()).
 * - The genres (S1-E3-01, 26 Nov 2026): set_my_story_genres() (…_s1_e3_01_genres.sql), after
 *   the rating is saved; the list itself is read by api/genres.ts.
 * Readers never read these tables: they go through get_story_page() and get_chapter()
 * (ADR 0004, S1-E3-05 and S1-E4-01a).
 */
import type { CoverColourKey, CoverDesignKey } from '@/components/covers/coverDesigns';
import type { Database } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';
import type {
  AiDisclosure,
  CommentAudience,
  NewStoryInput,
  StoryRating,
  StoryRatingReason,
  StorySettingsInput,
  StoryVisibility,
} from '@/schemas/story';

import { coverJsonFor } from '../lib/coverJson';
import { setMyStoryMoods } from './moods';

/** A category as the form shows it: its key (translated by the screen) and its order. */
export interface StoryCategory {
  slug: string;
  position: number;
}

/** What create_story() answers. */
export type CreateStoryResult =
  { outcome: 'ok'; slug: string } | { outcome: 'not_active' | 'adult_needs_18' };

/** A chapter's status as stored (S1-E3-02a). */
export type ChapterStatus = Database['public']['Enums']['chapter_status'];

/** The cover kind as stored (automatic, drawn or upload). */
export type StoredCoverKind = Database['public']['Enums']['cover_kind'];

/** One of the writer's own stories, as the Your writing page lists it. */
export interface MyStory {
  id: string;
  slug: string;
  title: string;
  blurb: string;
  languageCode: string;
  categorySlug: string;
  tags: string[];
  coverKind: StoredCoverKind;
  /** An uploaded cover's path in the covers bucket; null for the other kinds (S1-E10-05). */
  coverTallPath: string | null;
  /** The drawn cover's design and colours; null for the other kinds. */
  drawnCover: { design: CoverDesignKey; background: CoverColourKey; accent: CoverColourKey } | null;
  /** The cover's look and title font (bundle CALM-4; set_my_story_cover_look()). */
  coverStyle: Database['public']['Enums']['cover_style'];
  titleFont: Database['public']['Enums']['cover_title_font'];
  firstPublishedAt: string | null;
  createdAt: string;
  /** Ongoing or Completed (S1-E3-05). */
  completionStatus: 'ongoing' | 'completed';
  /** Who can read it: public, unlisted or private (NEW-1). */
  visibility: StoryVisibility;
  /** The writer chose "In the app only" (S1-E3-08, GAPS-15); applies once the switch is on. */
  isAppOnly: boolean;
  /** The countries where the story is hidden (COUNTRY-1); empty when it shows everywhere. */
  hiddenInCountries: string[];
  /** The countries the story takes place in (CALM-9, board D02); empty when not said. */
  setInCountries: string[];
  /** The story's genres as genre slugs, at most three (S1-E3-01); empty when none is picked. */
  genreSlugs: string[];
  /** The story's moods as mood slugs, at most two (MOODS-1); empty when none is ticked. */
  moodSlugs: string[];
  commentsEnabled: boolean;
  /** Who may comment while comments are on (MUST-1a). */
  commentAudience: CommentAudience;
  /**
   * When the writer's pause of new comments ends (CALM-8; IDEA-20261109-8), or null when none was
   * set. It may already have passed for a few minutes before end_comment_pauses() clears it, so
   * screens check it against the time now (runningPauseEnd() in src/lib/comment-pause.ts).
   */
  commentsPausedUntil: string | null;
  /** Whether readers may make quote cards and passage links from its chapters (S1-E4-07, S1-E4-11). */
  quoteCardsEnabled: boolean;
  /** Whether readers may share its chapters' pictures (S1-E4-11). */
  pictureSharingEnabled: boolean;
  /** The palette colour readers' new cards start in (IDEAS-1c); null for our default. */
  cardColour: string | null;
  /** When the writer deleted it; null for a live story. Undo is possible for 30 days (S1-E3-05). */
  deletedAt: string | null;
  /** The labels (S1-E3-06). */
  rating: StoryRating;
  isFanFiction: boolean;
  isParody: boolean;
  dealsWithAbuseOrCoercion: boolean;
  contentNote: string;
  aiDisclosure: AiDisclosure;
  /** Why it is 16+ or 18+ (SPONSORS-f); empty below 16+. */
  ratingReasons: StoryRatingReason[];
  /** When staff labelled it "AI-written, not disclosed"; null otherwise (Q24). */
  aiUndisclosedLabelledAt: string | null;
  /** The live chapters in order (S1-E3-02a): the card links to the latest one. */
  chapters: { code: string; position: number; status: ChapterStatus }[];
}

/** The labels as create_story() and update_my_story() take them (check_story_labels()). */
type StoryLabelsPayload = Pick<
  NewStoryInput,
  | 'rating'
  | 'isFanFiction'
  | 'isParody'
  | 'dealsWithAbuseOrCoercion'
  | 'contentNote'
  | 'aiDisclosure'
  | 'ratingReasons'
>;

/**
 * Turns the form's label answers into the JSON the database functions take.
 *
 * @param labels - the checked answers
 * @returns the labels object, snake_case as the SQL reads it
 */
function toLabelsJson(labels: StoryLabelsPayload) {
  return {
    rating: labels.rating,
    is_fan_fiction: labels.isFanFiction,
    is_parody: labels.isParody,
    deals_with_abuse_or_coercion: labels.dealsWithAbuseOrCoercion,
    content_note: labels.contentNote,
    ai_disclosure: labels.aiDisclosure,
    // SPONSORS-f: the database keeps none for a rating below 16+.
    rating_reasons: labels.ratingReasons,
  };
}

/** What the settings functions answer. */
export type SettingsOutcome = 'ok' | 'not_active' | 'not_found' | 'adult_needs_18';

/** The database's hint when a rating needs an older writer (story_rating_fits_writer()). */
const RATING_TOO_HIGH_HINT = 'rating_too_high_for_age';

/**
 * Reads the story categories in the order the form shows them.
 *
 * @param client - the shared Supabase client
 * @returns the categories
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchCategories(client: AppSupabaseClient): Promise<StoryCategory[]> {
  const { data, error } = await client
    .from('categories')
    .select('slug, position')
    .order('position');
  if (error !== null) throw new Error(`Could not read the categories: ${error.message}`);
  return data;
}

/**
 * Makes a story for the signed-in writer.
 *
 * @param client - the shared Supabase client
 * @param input - the checked form answers (src/schemas/story.ts)
 * @returns the new story's public address, or 'not_active' when the account may not write yet,
 *   or 'adult_needs_18' for an 18+ story by a writer under 18 (ADULT-18a)
 * Errors: throws when the database refuses the answers (a mistake the form should have caught)
 *   or can't be reached.
 */
export async function createStory(
  client: AppSupabaseClient,
  input: NewStoryInput,
): Promise<CreateStoryResult> {
  const { data, error } = await client.rpc('create_story', {
    title: input.title,
    blurb: input.blurb,
    language_code: input.languageCode,
    category_slug: input.categorySlug,
    tag_names: input.tags,
    cover: coverJsonFor(input.cover),
    story_id: input.storyId,
    labels: toLabelsJson(input),
  });
  if (error?.hint === RATING_TOO_HIGH_HINT) return { outcome: 'adult_needs_18' };
  if (error !== null) throw new Error(`Could not create the story: ${error.message}`);
  // The function answers JSON; read it back into the two shapes the screen knows.
  const answer = data as { outcome?: string; slug?: string } | null;
  if (answer?.outcome === 'ok' && typeof answer.slug === 'string') {
    return { outcome: 'ok', slug: answer.slug };
  }
  if (answer?.outcome === 'not_active') return { outcome: 'not_active' };
  throw new Error(`Unexpected answer from create_story: ${JSON.stringify(answer)}`);
}

/**
 * A drawn cover's design and colours from the writer's own story row, when every part is there.
 *
 * @param row - the cover columns of the stories row
 * @returns the drawn choice, or null for the other kinds (or a drawn cover missing a part)
 */
function drawnCoverOfRow(row: {
  cover_kind: StoredCoverKind;
  cover_design: string | null;
  cover_background: string | null;
  cover_accent: string | null;
}): MyStory['drawnCover'] {
  if (row.cover_kind !== 'drawn') return null;
  if (row.cover_design === null || row.cover_background === null || row.cover_accent === null) {
    return null;
  }
  return {
    design: row.cover_design as CoverDesignKey,
    background: row.cover_background as CoverColourKey,
    accent: row.cover_accent as CoverColourKey,
  };
}

/**
 * Reads the signed-in writer's own stories, newest first, deleted ones included (the screen
 * shows those under "Recently deleted" with undo).
 *
 * @param client - the shared Supabase client
 * @returns the stories with their tags and category
 * Errors: throws with Supabase's message when the database can't be reached.
 */
export async function fetchMyStories(client: AppSupabaseClient): Promise<MyStory[]> {
  const { data, error } = await client
    .from('stories')
    .select(
      'id, slug, title, blurb, language_code, cover_kind, cover_design, cover_background, cover_accent, cover_style, cover_title_font, cover_tall_path, first_published_at, created_at, completion_status, visibility, is_app_only, hidden_in_countries, set_in_countries, genre_slugs, mood_slugs, comments_enabled, comment_audience, comments_paused_until, quote_cards_enabled, picture_sharing_enabled, card_colour, deleted_at, rating, is_fan_fiction, is_parody, deals_with_abuse_or_coercion, content_note, ai_disclosure, rating_reasons, ai_undisclosed_labelled_at, categories(slug), story_tags(tags(name)), chapters(code, position, status)',
    )
    // A story in several languages shows once, as its original; its other languages are on its
    // Languages page (TRANSLATE-1c). A removed language still comes back, so "Recently deleted"
    // can offer to undo it.
    .or('edition_of_story_id.is.null,deleted_at.not.is.null')
    // Only live chapters, in order; the deleted ones wait for the purge (S1-E3-04 shows undo).
    .is('chapters.deleted_at', null)
    .order('position', { referencedTable: 'chapters', ascending: true })
    .order('created_at', { ascending: false });
  if (error !== null) throw new Error(`Could not read your stories: ${error.message}`);
  return data.map((row) => ({
    id: row.id,
    slug: row.slug,
    title: row.title,
    blurb: row.blurb,
    languageCode: row.language_code,
    categorySlug: row.categories.slug,
    tags: row.story_tags.map((link) => link.tags.name),
    coverKind: row.cover_kind,
    coverTallPath: row.cover_kind === 'upload' ? row.cover_tall_path : null,
    drawnCover: drawnCoverOfRow(row),
    coverStyle: row.cover_style,
    titleFont: row.cover_title_font,
    firstPublishedAt: row.first_published_at,
    createdAt: row.created_at,
    completionStatus: row.completion_status,
    visibility: row.visibility,
    isAppOnly: row.is_app_only,
    hiddenInCountries: row.hidden_in_countries,
    setInCountries: row.set_in_countries,
    genreSlugs: row.genre_slugs,
    moodSlugs: row.mood_slugs,
    commentsEnabled: row.comments_enabled,
    commentAudience: row.comment_audience === 'followers' ? 'followers' : 'everyone',
    commentsPausedUntil: row.comments_paused_until,
    quoteCardsEnabled: row.quote_cards_enabled,
    pictureSharingEnabled: row.picture_sharing_enabled,
    cardColour: row.card_colour,
    deletedAt: row.deleted_at,
    rating: row.rating,
    isFanFiction: row.is_fan_fiction,
    isParody: row.is_parody,
    dealsWithAbuseOrCoercion: row.deals_with_abuse_or_coercion,
    contentNote: row.content_note,
    aiDisclosure: row.ai_disclosure,
    ratingReasons: row.rating_reasons,
    aiUndisclosedLabelledAt: row.ai_undisclosed_labelled_at,
    chapters: row.chapters.map((chapter) => ({
      code: chapter.code,
      position: chapter.position,
      status: chapter.status,
    })),
  }));
}

/**
 * Reads an outcome the settings functions answer.
 *
 * @param data - the function's JSON answer
 * @returns 'ok', 'not_active' or 'not_found'
 * Errors: throws on anything else.
 */
function toSettingsOutcome(data: unknown): SettingsOutcome {
  const outcome = (data as { outcome?: string } | null)?.outcome;
  if (outcome === 'ok' || outcome === 'not_active' || outcome === 'not_found') return outcome;
  throw new Error(`Unexpected answer from the story settings: ${JSON.stringify(data)}`);
}

/**
 * Saves the part of the settings update_my_story() takes: everything but who can read the story,
 * the countries, the genres and the moods (updateMyStory() saves those after).
 *
 * @returns the outcome; 'adult_needs_18' for a new 18+ rating by a writer under 18 (ADULT-18a)
 * Errors: throws when the database refuses the answers or can't be reached.
 */
async function saveMainSettings(
  client: AppSupabaseClient,
  slug: string,
  settings: StorySettingsInput,
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('update_my_story', {
    story_slug: slug,
    changes: {
      title: settings.title,
      blurb: settings.blurb,
      language_code: settings.languageCode,
      category_slug: settings.categorySlug,
      tag_names: settings.tags,
      cover: coverJsonFor(settings.cover),
      completion_status: settings.completionStatus,
      comments_enabled: settings.commentsEnabled,
      comment_audience: settings.commentAudience,
      // CALM-8: sent only when the writer asked for a pause or its end; left out, it stays.
      ...(settings.commentPause === null ? {} : { comments_pause: settings.commentPause }),
      quote_cards_enabled: settings.quoteCardsEnabled,
      picture_sharing_enabled: settings.pictureSharingEnabled,
      card_colour: settings.cardColour,
      labels: toLabelsJson(settings),
    },
  });
  if (error?.hint === RATING_TOO_HIGH_HINT) return 'adult_needs_18';
  if (error !== null) throw new Error(`Could not save the story settings: ${error.message}`);
  return toSettingsOutcome(data);
}

/**
 * Saves the settings of the writer's own story (S1-E3-05).
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param settings - the checked answers (src/schemas/story.ts)
 * @returns the outcome
 * Errors: throws when the database refuses the answers or can't be reached.
 */
export async function updateMyStory(
  client: AppSupabaseClient,
  slug: string,
  settings: StorySettingsInput,
): Promise<SettingsOutcome> {
  const outcome = await saveMainSettings(client, slug, settings);
  // NEW-1: who can read it is saved by its own function, once the rest has saved.
  if (outcome !== 'ok') return outcome;
  const visibilityOutcome = await setMyStoryVisibility(client, slug, settings.visibility);
  // GAPS-15: then where it can be read, also by its own function.
  if (visibilityOutcome !== 'ok') return visibilityOutcome;
  const appOnlyOutcome = await setMyStoryAppOnly(client, slug, settings.isAppOnly);
  // COUNTRY-1: then the countries where it is hidden.
  if (appOnlyOutcome !== 'ok') return appOnlyOutcome;
  const hiddenOutcome = await setMyStoryHiddenCountries(client, slug, settings.hiddenInCountries);
  // CALM-9 (board D02): then the countries it is set in.
  if (hiddenOutcome !== 'ok') return hiddenOutcome;
  const setInOutcome = await setMyStorySetInCountries(client, slug, settings.setInCountries);
  // S1-E3-01: then the genres, after the rating, because an 18+ genre needs an 18+ story.
  if (setInOutcome !== 'ok') return setInOutcome;
  const genresOutcome = await setMyStoryGenres(client, slug, settings.genreSlugs);
  // MOODS-1: then the moods, the last of the labels.
  if (genresOutcome !== 'ok') return genresOutcome;
  return setMyStoryMoods(client, slug, settings.moodSlugs);
}

/**
 * Turns comments on or off for every chapter of the writer's own story, from the chapter
 * editor's Chapter settings (Robert, 13 Dec 2026: "an option to turn off the comments from here
 * directly"). update_my_story() keeps every key it isn't sent, so only comments_enabled changes;
 * who can comment and a pause stay as Story settings left them.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param isOn - true to let readers comment, false to turn comments off
 * @returns 'ok', 'not_active' or 'not_found'
 * Errors: throws when the database refuses the change or can't be reached.
 */
export async function setMyStoryCommentsOn(
  client: AppSupabaseClient,
  slug: string,
  isOn: boolean,
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('update_my_story', {
    story_slug: slug,
    changes: { comments_enabled: isOn },
  });
  if (error !== null) throw new Error(`Could not save the comments setting: ${error.message}`);
  return toSettingsOutcome(data);
}

/**
 * Saves the countries the writer's own story takes place in ("Set in"; CALM-9, board D02). The
 * database writes it to every edition of the story.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param countries - two-letter codes, at most five; an empty list clears it
 * @returns the outcome
 * Errors: throws when the database refuses a code or the count, or can't be reached.
 */
export async function setMyStorySetInCountries(
  client: AppSupabaseClient,
  slug: string,
  countries: string[],
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('set_my_story_set_in_countries', {
    story_slug: slug,
    countries,
  });
  if (error !== null)
    throw new Error(`Could not save the countries the story is set in: ${error.message}`);
  return toSettingsOutcome(data);
}

/**
 * Saves the writer's own story's genres (S1-E3-01). The database writes them to every edition
 * of the story and checks each against the genre list the writer may read.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param genreSlugs - genre slugs, at most three; an empty list clears them
 * @returns the outcome
 * Errors: throws when the database refuses a genre (an unknown one, a fourth, or an 18+ genre on
 *   a story that isn't rated 18+) or can't be reached.
 */
export async function setMyStoryGenres(
  client: AppSupabaseClient,
  slug: string,
  genreSlugs: string[],
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('set_my_story_genres', {
    story_slug: slug,
    wanted_genres: genreSlugs,
  });
  if (error !== null) throw new Error(`Could not save the story's genres: ${error.message}`);
  return toSettingsOutcome(data);
}

/**
 * Saves the new story answers create_story() doesn't take: who can read it (step 4 of the
 * wizard, NEW-1), "Set in" (step 2, CALM-9) and the genres (step 2, S1-E3-01), each only when
 * the writer changed it from the start (public, no countries, no genres), so a plain story makes
 * no extra calls. The genres go last: create_story() has saved the rating by then.
 *
 * @param client - the shared Supabase client
 * @param slug - the new story's address, from createStory()
 * @param input - the checked answers
 * @returns 'ok', or the first outcome that wasn't
 * Errors: throws when a save is refused or the database can't be reached.
 */
export async function saveNewStoryExtras(
  client: AppSupabaseClient,
  slug: string,
  input: Pick<NewStoryInput, 'visibility' | 'setInCountries' | 'genreSlugs' | 'moodSlugs'>,
): Promise<SettingsOutcome> {
  if (input.visibility !== 'public') {
    const visibilityOutcome = await setMyStoryVisibility(client, slug, input.visibility);
    if (visibilityOutcome !== 'ok') return visibilityOutcome;
  }
  if (input.setInCountries.length > 0) {
    const setInOutcome = await setMyStorySetInCountries(client, slug, input.setInCountries);
    if (setInOutcome !== 'ok') return setInOutcome;
  }
  if (input.genreSlugs.length > 0) {
    const genresOutcome = await setMyStoryGenres(client, slug, input.genreSlugs);
    if (genresOutcome !== 'ok') return genresOutcome;
  }
  // MOODS-1: the moods last, only when the writer ticked one.
  if (input.moodSlugs.length === 0) return 'ok';
  return setMyStoryMoods(client, slug, input.moodSlugs);
}

/**
 * Saves the countries where the writer's own story is hidden (bundle COUNTRY-1, board D07).
 * Readers whose connection is in one of them can't find or open it; the writer always can.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param countries - two-letter codes; an empty list shows the story everywhere
 * @returns the outcome
 * Errors: throws when the database refuses a code or can't be reached.
 */
export async function setMyStoryHiddenCountries(
  client: AppSupabaseClient,
  slug: string,
  countries: string[],
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('set_my_story_hidden_countries', {
    story_slug: slug,
    countries,
  });
  if (error !== null)
    throw new Error(`Could not save the countries where the story is hidden: ${error.message}`);
  return toSettingsOutcome(data);
}

/**
 * Saves who can read the writer's own story (NEW-1): public, unlisted or private.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param visibility - the writer's choice
 * @returns the outcome
 * Errors: throws when the database refuses the value or can't be reached.
 */
export async function setMyStoryVisibility(
  client: AppSupabaseClient,
  slug: string,
  visibility: StoryVisibility,
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('set_my_story_visibility', {
    story_slug: slug,
    wanted: visibility,
  });
  if (error?.hint === RATING_TOO_HIGH_HINT) return 'adult_needs_18';
  if (error !== null) throw new Error(`Could not save who can read the story: ${error.message}`);
  return toSettingsOutcome(data);
}

/**
 * Saves where the writer's own story can be read (S1-E3-08, GAPS-15): on the web and in the app
 * (false) or in the app only (true). It applies only once the 'app_only_stories' switch is on.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param isAppOnly - the writer's choice
 * @returns the outcome
 * Errors: throws when the database refuses the value or can't be reached.
 */
export async function setMyStoryAppOnly(
  client: AppSupabaseClient,
  slug: string,
  isAppOnly: boolean,
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('set_my_story_app_only', {
    story_slug: slug,
    wanted: isAppOnly,
  });
  if (error !== null)
    throw new Error(`Could not save where the story can be read: ${error.message}`);
  return toSettingsOutcome(data);
}

/** A cover look and a title font, as set_my_story_cover_look() takes them (CALM-4). */
export type CoverStyleValue = Database['public']['Enums']['cover_style'];
export type CoverTitleFontValue = Database['public']['Enums']['cover_title_font'];

/** What saving a cover look can answer: the settings outcomes, or a look that doesn't fit. */
export type CoverLookOutcome = SettingsOutcome | 'style_does_not_fit';

/**
 * Saves the look and title font of the writer's own cover (bundle CALM-4): Label, Big title or
 * Initial for a drawn cover, Picture or Custom for an upload; an automatic cover is always a
 * Label. It saves at once, on its own, like the visibility.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @param style - the look
 * @param titleFont - the title's font
 * @returns 'ok', 'not_active', 'not_found' or 'style_does_not_fit'
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function setMyStoryCoverLook(
  client: AppSupabaseClient,
  slug: string,
  style: CoverStyleValue,
  titleFont: CoverTitleFontValue,
): Promise<CoverLookOutcome> {
  const { data, error } = await client.rpc('set_my_story_cover_look', {
    story_slug: slug,
    style,
    title_font: titleFont,
  });
  // The database names a look that doesn't fit the cover with the hint style_does_not_fit.
  if (error !== null && error.hint === 'style_does_not_fit') return 'style_does_not_fit';
  if (error !== null) throw new Error(`Could not save the cover's look: ${error.message}`);
  const outcome = (data as { outcome?: string } | null)?.outcome;
  if (outcome === 'saved') return 'ok';
  if (outcome === 'not_active' || outcome === 'not_found') return outcome;
  throw new Error(`Unexpected answer from the cover look: ${JSON.stringify(data)}`);
}

/**
 * Hides the writer's own story at once; it can be undone for 30 days (S1-E3-05).
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @returns the outcome
 * Errors: throws when the database can't be reached.
 */
export async function deleteMyStory(
  client: AppSupabaseClient,
  slug: string,
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('delete_my_story', { story_slug: slug });
  if (error !== null) throw new Error(`Could not delete the story: ${error.message}`);
  return toSettingsOutcome(data);
}

/**
 * Undoes a deletion within 30 days (S1-E3-05).
 *
 * @param client - the shared Supabase client
 * @param slug - the story's public address
 * @returns the outcome; 'not_found' once the 30 days have passed
 * Errors: throws when the database can't be reached.
 */
export async function restoreMyStory(
  client: AppSupabaseClient,
  slug: string,
): Promise<SettingsOutcome> {
  const { data, error } = await client.rpc('restore_my_story', { story_slug: slug });
  if (error !== null) throw new Error(`Could not restore the story: ${error.message}`);
  return toSettingsOutcome(data);
}

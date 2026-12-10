/**
 * Reads and changes one story's plan in Story Atlas (stories S1-E17-01 to S1-E17-06).
 *
 * Who calls it: the hooks in src/features/atlas/hooks/.
 * What it calls next: Supabase.
 * - story_plan(): the at-a-glance page: the story's title, category and rating, the plan's own
 *   fields, its acts, the chapter numbers and the cast count (supabase/migrations/…_s1_e17_01_story_plans.sql),
 *   with the recent chapters' status and the recent characters' role and line (…_g10a_atlas_glance.sql).
 * - update_story_plan(): the plan's own fields, one change at a time (S1-E17-03, S1-E17-04); since
 *   NEWLOOK-8a-2 also what the target counts, the kind of poems and the added areas (board E38,
 *   …_newlook_8a2_poetry_plan.sql), which story_plan() answers with the lines written.
 * - update_my_story() (S1-E3-05): the title, genre and audience, which are the story's own, so a
 *   change in Story Atlas is the same change as in Story settings (S1-E17-03).
 * A plan is private: only its writer can read it (story_plans_select_own).
 */
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';
import type { StoryRating } from '@/schemas/story';

import type { PlanArea, PoemKind, TargetUnit } from '../lib/planAreas';

import type { CharacterRole } from './characters';
import type { PlanningStatus } from './chapterPlans';

/** Where the writer is with the story (S1-E17-03). */
export const writingStatuses = [
  'planning',
  'drafting',
  'revising',
  'editing',
  'finished',
  'on_hold',
] as const;
export type WritingStatus = (typeof writingStatuses)[number];

/** How the writer means to publish it (S1-E17-06). */
export const publishingRoutes = [
  'undecided',
  'serial_here',
  'complete_here',
  'here_and_elsewhere',
] as const;
export type PublishingRoute = (typeof publishingRoutes)[number];

/** The plan's own fields, as the page shows and changes them. */
export interface PlanFields {
  logline: string;
  seriesName: string;
  /** The target's number, in the unit below (the name is from when it counted only words). */
  wordTarget: number;
  /** What the target counts: words, poems or lines (NEWLOOK-8a-2, board E38). */
  targetUnit: TargetUnit;
  /** The kind of poems in a book of poems; '' when not said (board E38). */
  poemKind: PoemKind;
  /**
   * The areas the plan shows, in menu order (plan_areas()). Saving it sets the areas the writer
   * added, so "Add Characters and Relationships" saves these plus the new ones (board E38).
   */
  areas: PlanArea[];
  writingStatus: WritingStatus;
  publishingRoute: PublishingRoute;
  linkedProjectLabel: string;
  linkedProjectUrl: string;
}

/** One of the chapters edited most recently. */
export interface RecentChapter {
  code: string;
  position: number;
  title: string;
  editedAt: string;
  /** Draft, scheduled or published (G10a: "Published 30 Oct", "Scheduled for Thursday"). */
  status: 'draft' | 'scheduled' | 'published';
  scheduledFor: string | null;
  /** When it last went out; null for a chapter never published. */
  publishedAt: string | null;
  /** Idea to done (S1-E17-24); null while the chapter has no plan yet. */
  planningStatus: PlanningStatus | null;
}

/** One of the characters edited most recently, as the at-a-glance list shows them (G10a). */
export interface RecentCharacter {
  id: string;
  name: string;
  role: CharacterRole;
  /** The character in a line; empty when the writer hasn't written one. */
  summary: string;
}

/** Everything the at-a-glance page shows. */
export interface StoryPlanPage {
  story: { slug: string; title: string; categorySlug: string; rating: StoryRating };
  plan: PlanFields;
  acts: { position: number; name: string }[];
  chapters: {
    wordsWritten: number;
    /** The lines with words in the drafts (board E38: "154 lines"). */
    linesWritten: number;
    chapterCount: number;
    publishedCount: number;
    draftCount: number;
    scheduledCount: number;
    recent: RecentChapter[];
  };
  /** How many characters, and the five edited last (S1-E17-06, S1-E17-08, G10a). */
  cast: { count: number; recent: RecentCharacter[] };
}

/** The cache key of one story's plan. */
export const storyPlanQueryKey = (userId: string | null, slug: string) => [
  'story-plan',
  userId,
  slug,
];

/** The plan's fields as story_plan() answers them. */
interface PlanRow {
  logline: string;
  series_name: string;
  word_target: number;
  target_unit: TargetUnit;
  poem_kind: PoemKind;
  areas: PlanArea[];
  writing_status: WritingStatus;
  publishing_route: PublishingRoute;
  linked_project_label: string;
  linked_project_url: string;
}

/** What story_plan() answers for one of the caller's stories. */
interface StoryPlanRow {
  outcome: 'ok';
  story: { slug: string; title: string; category_slug: string; rating: StoryRating };
  plan: PlanRow;
  acts: { position: number; name: string }[];
  chapters: {
    words_written: number;
    lines_written: number;
    chapter_count: number;
    published_count: number;
    draft_count: number;
    scheduled_count: number;
    recent: {
      code: string;
      position: number;
      title: string;
      edited_at: string;
      status: RecentChapter['status'];
      scheduled_for: string | null;
      published_at: string | null;
      planning_status: PlanningStatus | null;
    }[];
  };
  cast: { count: number; recent: RecentCharacter[] };
}

/** The database's plan fields in the page's own names. */
function toPlanFields(row: PlanRow): PlanFields {
  return {
    logline: row.logline,
    seriesName: row.series_name,
    wordTarget: row.word_target,
    targetUnit: row.target_unit,
    poemKind: row.poem_kind,
    areas: row.areas,
    writingStatus: row.writing_status,
    publishingRoute: row.publishing_route,
    linkedProjectLabel: row.linked_project_label,
    linkedProjectUrl: row.linked_project_url,
  };
}

/** story_plan()'s answer in the page's own names. */
function toStoryPlanPage(row: StoryPlanRow): StoryPlanPage {
  return {
    story: {
      slug: row.story.slug,
      title: row.story.title,
      categorySlug: row.story.category_slug,
      rating: row.story.rating,
    },
    plan: toPlanFields(row.plan),
    acts: row.acts,
    chapters: {
      wordsWritten: row.chapters.words_written,
      linesWritten: row.chapters.lines_written,
      chapterCount: row.chapters.chapter_count,
      publishedCount: row.chapters.published_count,
      draftCount: row.chapters.draft_count,
      scheduledCount: row.chapters.scheduled_count,
      recent: row.chapters.recent.map((chapter) => ({
        code: chapter.code,
        position: chapter.position,
        title: chapter.title,
        editedAt: chapter.edited_at,
        status: chapter.status,
        scheduledFor: chapter.scheduled_for,
        publishedAt: chapter.published_at,
        planningStatus: chapter.planning_status,
      })),
    },
    cast: {
      count: row.cast.count,
      recent: row.cast.recent.map((character) => ({
        id: character.id,
        name: character.name,
        role: character.role,
        summary: character.summary,
      })),
    },
  };
}

/**
 * Reads one of the writer's story plans.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's address
 * @returns the page, or null when it isn't the writer's live story
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function fetchStoryPlan(
  client: AppSupabaseClient,
  slug: string,
): Promise<StoryPlanPage | null> {
  const { data, error } = await client.rpc('story_plan', { story_slug: slug });
  if (error !== null) throw new Error(`Could not read the story plan: ${error.message}`);
  const answer = data as { outcome?: string } | null;
  if (answer?.outcome === 'not_found') return null;
  if (answer?.outcome !== 'ok') {
    throw new Error(`Unexpected answer from story_plan: ${JSON.stringify(data)}`);
  }
  return toStoryPlanPage(answer as StoryPlanRow);
}

/** The database names of the plan's own fields. */
const planColumnNames: Record<keyof PlanFields, string> = {
  logline: 'logline',
  seriesName: 'series_name',
  wordTarget: 'word_target',
  targetUnit: 'target_unit',
  poemKind: 'poem_kind',
  areas: 'added_areas',
  writingStatus: 'writing_status',
  publishingRoute: 'publishing_route',
  linkedProjectLabel: 'linked_project_label',
  linkedProjectUrl: 'linked_project_url',
};

/**
 * Saves one of the plan's own fields (each field saves by itself, S1-E17 principles).
 *
 * @param client - the shared Supabase client
 * @param slug - the story's address
 * @param field - which field
 * @param value - its new value
 * Errors: throws when the database refuses the value (out of range, not a web address) or can't
 *   be reached, or when the story isn't the writer's.
 */
export async function savePlanField<Field extends keyof PlanFields>(
  client: AppSupabaseClient,
  slug: string,
  field: Field,
  value: PlanFields[Field],
): Promise<void> {
  const { data, error } = await client.rpc('update_story_plan', {
    story_slug: slug,
    changes: { [planColumnNames[field]]: value },
  });
  if (error !== null) throw new Error(`Could not save the plan: ${error.message}`);
  const outcome = (data as { outcome?: string } | null)?.outcome;
  if (outcome !== 'ok') throw new Error(`The plan was not saved: ${String(outcome)}`);
}

/** The story's own fields Story Atlas changes (S1-E17-03). */
export type StoryField = 'title' | 'categorySlug' | 'rating';

/** What update_my_story() takes for each of them. */
function storyChangesFor(field: StoryField, value: string): Json {
  if (field === 'title') return { title: value };
  if (field === 'categorySlug') return { category_slug: value };
  return { labels: { rating: value } };
}

/**
 * Saves the story's title, genre or audience, the same change as in Story settings (S1-E17-03).
 *
 * @param client - the shared Supabase client
 * @param slug - the story's address
 * @param field - title, categorySlug or rating
 * @param value - its new value
 * Errors: throws when the database refuses it (an empty title, a rating its labels don't allow)
 *   or when the account may not change stories right now.
 */
export async function saveStoryField(
  client: AppSupabaseClient,
  slug: string,
  field: StoryField,
  value: string,
): Promise<void> {
  const { data, error } = await client.rpc('update_my_story', {
    story_slug: slug,
    changes: storyChangesFor(field, value),
  });
  if (error !== null) throw new Error(`Could not save the story: ${error.message}`);
  const outcome = (data as { outcome?: string } | null)?.outcome;
  if (outcome !== 'ok') throw new Error(`The story was not saved: ${String(outcome)}`);
}

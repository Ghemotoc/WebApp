/**
 * Reads what readers can see of a story's plan (stories S1-E17-33 and S1-E17-35; bundle ATLAS,
 * part i).
 *
 * Who calls it: hooks/usePublicPlan.ts (the story page's links and the readers' pages) and
 * api/readerView.ts (the writer's "Preview as a reader", which answers in the same shape).
 * What it calls next: Supabase (supabase/migrations/…_s1_e17_32_public_plan.sql):
 * get_public_story_plan(), which checks the story's own read rules (a readable chapter, the
 * rating, blocks, moderation) and leaves out everything the writer kept private; and Storage for
 * each passed character picture (the atlas_images_select_public policy).
 */
import type {
  CoverColourKey,
  CoverDesignKey,
  DrawnCoverChoice,
} from '@/components/covers/coverDesigns';
import type { Json } from '@/lib/database.types';
import type { AppSupabaseClient } from '@/lib/supabase';
import { pictureViewsFromJson } from '@/features/pictures/api/pictures';

import type { BibleSectionPreset } from './bible';
import type {
  CharacterGender,
  CharacterRole,
  RelationshipKind,
  SheetKey,
  StoryCast,
} from './characters';
import { checkedAnswer } from './checkedAnswer';

/** The plan's areas a writer can make public, in the settings' order (S1-E17-32). */
export const planAreas = [
  'characters',
  'relationship_map',
  'family_tree',
  'bible',
  'timeline',
] as const;
export type PlanArea = (typeof planAreas)[number];

/** The chapter an item waits for, shown only in the writer's preview (S1-E17-35). */
export interface PlanGuard {
  code: string;
  position: number;
  title: string;
}

/** One world entry as readers see it. */
export interface PublicEntry {
  id: string;
  title: string;
  tags: string[];
  body: string;
  showFrom: PlanGuard | null;
  /** True for an entry the whole series shares ("From the series", PREMIUM-2d). */
  fromSeries: boolean;
}

/** The series a book belongs to, as readers see it (PREMIUM-2d). */
export interface ReaderSeries {
  slug: string;
  name: string;
}

/** One world section with its public entries. */
export interface PublicSection {
  id: string;
  /** One of the default sections, shown in the reader's language; null for the writer's own. */
  preset: BibleSectionPreset | null;
  name: string;
  entries: PublicEntry[];
}

/** One timeline event as readers see it. */
export interface PublicEvent {
  id: string;
  title: string;
  displayDate: string;
  description: string;
  showFrom: PlanGuard | null;
}

/** Everything readers see of one story's plan. */
export interface PublicPlan {
  /** The story's ID (never the writer's), used to draw the automatic cover (S1-E3-13). */
  storyId: string;
  storySlug: string;
  storyTitle: string;
  /** The cover for the band at the top (GAPS-4): its kind, and the drawn choice when there is one. */
  coverKind: 'automatic' | 'drawn' | 'upload';
  drawnCover: DrawnCoverChoice | null;
  /** The cover's look and title font (cover.style, cover.title_font; bundle CALM-4). */
  coverStyle?: string | null;
  titleFont?: string | null;
  /** The writer's pen name, else the username; a classic's real author. */
  writerName: string;
  /** The writer's username, for the byline's link to their profile; null for a classic. */
  writerHandle: string | null;
  areas: PlanArea[];
  /** The characters in the same shape as the writer's cast, so the map and tree draw them. */
  cast: StoryCast;
  /** The chapter each character and relationship waits for, by its ID (preview only). */
  itemGuards: Record<string, PlanGuard | null>;
  sections: PublicSection[];
  events: PublicEvent[];
  /** The readable chapters, for [[Name]] links to a chapter. */
  chapters: { code: string; title: string }[];
  /** The book's series, for "From the series · <name>"; null for a book in none (PREMIUM-2d). */
  series: ReaderSeries | null;
}

/** The cache key of a story's public plan. */
export const publicPlanQueryKey = (userId: string | null, slug: string) => [
  'public-story-plan',
  userId,
  slug,
];

/** One character as the database answers it. */
interface PublicCharacterRow {
  id: string;
  name: string;
  role: CharacterRole;
  gender: CharacterGender | null;
  sheet: Partial<Record<SheetKey, string>>;
  custom_values: Record<string, string>;
  first_appearance: string | null;
  picture: Json | null;
  picture_alt: string;
  show_from: PlanGuard | null;
  /** True for a series character (PREMIUM-2d). */
  from_series?: boolean;
}

/** The story's cover as the database answers it (the same shape as get_story_page()). */
interface PublicCoverRow {
  kind: 'automatic' | 'drawn' | 'upload';
  design: string | null;
  background: string | null;
  accent: string | null;
  /** CALM-4 (public_plan_json()). */
  style?: string | null;
  title_font?: string | null;
}

/** The answer of get_public_story_plan() and preview_story_plan(). */
export interface PublicPlanRow {
  story: {
    id: string;
    slug: string;
    title: string;
    cover: PublicCoverRow;
    writer_name: string;
    writer_handle: string | null;
  };
  areas: PlanArea[];
  characters: PublicCharacterRow[];
  fields: { id: string; name: string }[];
  relationships: {
    id: string;
    from: string;
    to: string;
    kind: RelationshipKind;
    custom_label: string;
    reverse_label: string;
    cousin_degree: number | null;
    cousin_removed: number | null;
    /** The chapter it waits for, in the writer's preview only (story 6.14). */
    show_from: PlanGuard | null;
  }[];
  sections: {
    id: string;
    preset: BibleSectionPreset | null;
    name: string;
    entries: (Omit<PublicEntry, 'showFrom' | 'fromSeries'> & {
      show_from: PlanGuard | null;
      from_series?: boolean;
    })[];
  }[];
  events: {
    id: string;
    title: string;
    display_date: string;
    description: string;
    show_from: PlanGuard | null;
  }[];
  chapters: { code: string; title: string }[];
  /** The book's series as readers see it (PREMIUM-2d). */
  series?: ReaderSeries | null;
}

/**
 * Turns the database's characters into the writer's cast shape, with a signed address for each
 * picture readers may see.
 *
 * @returns the cast and each character's guard
 */
async function castFrom(
  client: AppSupabaseClient,
  row: PublicPlanRow,
): Promise<{ cast: StoryCast; guards: Record<string, PlanGuard | null> }> {
  // Step 1: every picture at once, keyed by the character's ID.
  const pictureMap: Record<string, Json | null> = {};
  for (const character of row.characters) pictureMap[character.id] = character.picture;
  const pictures = await pictureViewsFromJson(client, pictureMap);
  // Step 2: each character, and the guard it waits for (only the preview has one); the
  // relationships below add theirs to the same map.
  const guards: Record<string, PlanGuard | null> = {};
  const characters = row.characters.map((character) => {
    guards[character.id] = character.show_from;
    return {
      id: character.id,
      name: character.name,
      role: character.role,
      gender: character.gender,
      sheet: character.sheet,
      customValues: character.custom_values,
      firstAppearance: character.first_appearance,
      picture: pictures[character.id] ?? null,
      pictureAlt: character.picture_alt,
      // The reader's "From the series · <name>" label (PREMIUM-2d).
      fromSeries: character.from_series === true,
      sharedWith: 0,
      // Readers' maps lay themselves out: the writer's card places stay private (G10b2).
    };
  });
  const cast: StoryCast = {
    // Readers never upload, so the picture folder isn't needed.
    storyId: '',
    storySlug: '',
    // The writer's series summary counts books; readers get the series' name on the plan instead.
    series: null,
    storyTitle: row.story.title,
    characters,
    // Readers see the shared details in one list, so a detail's place on the writer's sheet is
    // left out (GAPS-1).
    fields: row.fields.map((field) => ({
      id: field.id,
      name: field.name,
      isHidden: false,
      sheetGroup: null,
      ownGroup: null,
    })),
    chapters: [],
    relationships: row.relationships.map((link) => {
      // A relationship can wait for a chapter too (story 6.14); its mark sits beside it.
      guards[link.id] = link.show_from;
      return {
        id: link.id,
        fromId: link.from,
        toId: link.to,
        kind: link.kind,
        customLabel: link.custom_label,
        reverseLabel: link.reverse_label,
        cousinDegree: link.cousin_degree,
        cousinRemoved: link.cousin_removed,
        note: '',
        fromSeries: false,
      };
    }),
    // Readers' maps draw the categories' default colours; the writer's picks stay on their own
    // map (CALM-9, board E25 shows only the writer's map).
    relationshipColours: {},
  };
  return { cast, guards };
}

/**
 * The writer's drawn cover choice, when the story has one.
 *
 * @param cover - the answer's cover part
 * @returns the design and colours, or null for an automatic or uploaded cover
 */
function drawnCoverFrom(cover: PublicCoverRow): DrawnCoverChoice | null {
  if (cover.kind !== 'drawn') return null;
  if (cover.design === null || cover.background === null || cover.accent === null) return null;
  return {
    design: cover.design as CoverDesignKey,
    background: cover.background as CoverColourKey,
    accent: cover.accent as CoverColourKey,
  };
}

/**
 * Turns the database's answer into what the readers' pages draw.
 *
 * @param client - the shared Supabase client (for the pictures' signed addresses)
 * @param row - the answer of get_public_story_plan() or preview_story_plan()
 * @returns the public plan
 */
export async function publicPlanFrom(
  client: AppSupabaseClient,
  row: PublicPlanRow,
): Promise<PublicPlan> {
  const { cast, guards } = await castFrom(client, row);
  return {
    storyId: row.story.id,
    storySlug: row.story.slug,
    storyTitle: row.story.title,
    coverKind: row.story.cover.kind,
    drawnCover: drawnCoverFrom(row.story.cover),
    coverStyle: row.story.cover.style ?? null,
    titleFont: row.story.cover.title_font ?? null,
    writerName: row.story.writer_name,
    writerHandle: row.story.writer_handle ?? null,
    areas: row.areas,
    cast,
    itemGuards: guards,
    sections: row.sections.map((section) => ({
      id: section.id,
      preset: section.preset,
      name: section.name,
      entries: section.entries.map((entry) => ({
        id: entry.id,
        title: entry.title,
        tags: entry.tags,
        body: entry.body,
        showFrom: entry.show_from,
        fromSeries: entry.from_series === true,
      })),
    })),
    events: row.events.map((event) => ({
      id: event.id,
      title: event.title,
      displayDate: event.display_date,
      description: event.description,
      showFrom: event.show_from,
    })),
    chapters: row.chapters,
    series: row.series ?? null,
  };
}

/**
 * Reads a story's public plan, as readers see it.
 *
 * @param client - the shared Supabase client
 * @param slug - the story's address
 * @returns the public plan, or null when the caller may not read the story
 * Errors: throws when the database can't be reached or answers something unexpected.
 */
export async function fetchPublicPlan(
  client: AppSupabaseClient,
  slug: string,
): Promise<PublicPlan | null> {
  const answer = await client.rpc('get_public_story_plan', { story_slug: slug });
  const data = checkedAnswer(answer, 'read the public plan', ['ok', 'not_found']);
  if (data.outcome === 'not_found') return null;
  return publicPlanFrom(client, data as unknown as PublicPlanRow);
}

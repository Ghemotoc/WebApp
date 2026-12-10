/**
 * planAreas: the plan's areas and the words each category gives them (NEWLOOK-8a-2, board E38).
 *
 * Board E38's right column, "What a plan starts with": fiction starts with Characters,
 * Relationships, Story world and Storyline; poetry with Notes and Order of poems; plays with
 * Characters (the cast), Story world and Storyline; non-fiction with Notes, Storyline as the
 * outline, and Ideas. Which areas a plan shows comes from the database (plan_areas(): the
 * category's, the ones the writer added and any that holds something); this file only names them
 * and works out what "Add …" offers.
 * Who uses it: AtlasSectionNav, AddPlanAreasLink, PlanStartsWithCard and the poetry At a glance.
 */
import type { AtlasSection } from './atlasSections';

/** The areas a category can leave out, in menu order (story_plans.added_areas). */
export const planAreas = ['characters', 'relationships', 'world', 'storyline'] as const;
export type PlanArea = (typeof planAreas)[number];

/** What a plan's target counts (story_plans.target_unit). */
export const targetUnits = ['poems', 'lines', 'words'] as const;
export type TargetUnit = (typeof targetUnits)[number];

/** The kinds of poems a book of poems can hold (story_plans.poem_kind; '' = not said). */
export const poemKinds = [
  'free_verse',
  'rhyming',
  'sonnets',
  'short_forms',
  'prose_poems',
  'mixed',
] as const;
export type PoemKind = (typeof poemKinds)[number] | '';

/** The menu section that shows each area. */
const sectionOfArea: Record<PlanArea, AtlasSection> = {
  characters: 'characters',
  relationships: 'connections',
  world: 'bible',
  storyline: 'storyline',
};

/**
 * The area a menu section belongs to, or null for the sections every plan has (At a glance,
 * Ideas, Marketing, Readers).
 *
 * @param section - a menu section
 * @returns its area, or null
 */
export function areaOfSection(section: AtlasSection): PlanArea | null {
  const found = planAreas.find((area) => sectionOfArea[area] === section);
  return found ?? null;
}

/**
 * Whether the menu shows a section.
 *
 * @param section - a menu section
 * @param areas - the areas the plan shows, or undefined while they load (then every section shows,
 *   as before this change, so the menu doesn't jump for a novel)
 * @returns true when it shows
 */
export function isSectionShown(section: AtlasSection, areas: readonly PlanArea[] | undefined) {
  const area = areaOfSection(section);
  if (area === null || areas === undefined) return true;
  return areas.includes(area);
}

/**
 * The areas a plan doesn't show yet, the ones "Add Characters and Relationships" offers.
 * Story world and Storyline are in every category's start, so only Characters and Relationships
 * can be missing (board E38).
 *
 * @param areas - the areas the plan shows
 * @returns the missing ones, in menu order
 */
export function missingAreas(areas: readonly PlanArea[]): PlanArea[] {
  return planAreas.filter((area) => !areas.includes(area));
}

/**
 * The locale key of a section's name in the menu and on its page: Story world is "Notes" for
 * poetry and non-fiction, Storyline is "Order of poems" for poetry and "Outline" for non-fiction
 * (board E38's right column).
 *
 * @param section - a menu section
 * @param categorySlug - the story's category, or undefined while it loads
 * @returns the key under nav.
 */
export function sectionNameKey(section: AtlasSection, categorySlug: string | undefined): string {
  const isNotes = categorySlug === 'poetry' || categorySlug === 'nonfiction_essays';
  if (section === 'bible' && isNotes) return 'nav.notes';
  if (section === 'storyline' && categorySlug === 'poetry') return 'nav.orderOfPoems';
  if (section === 'storyline' && categorySlug === 'nonfiction_essays') return 'nav.outline';
  return `nav.${section}`;
}

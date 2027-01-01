/**
 * The landing page contract: the theme, the fixed blocks and their limits (story S1-E11-14;
 * bundle CONTESTS-13a1).
 *
 * Who uses it: the landing page store (src/features/landing-pages/api/landingPages.ts) parses
 * every version it reads with these schemas, the editor uses the limits for its counters, and the
 * public page draws each block from them. The database checks the same limits before publishing
 * (landing_block_field_rules() and landing_page_problems() in …_contests_a1_landing_pages.sql),
 * so the counter and the server agree.
 * Why fixed blocks: there is no free HTML, no script and no colour of the admin's own (criterion
 * 2). Part a2a adds pictures in the Hero and Text blocks and the Featured stories block; Remind me
 * arrives in part a2b; the sponsor block waits for sponsor campaigns (bundle 14). The page builder
 * (S1-E11-34, CMS-2b) adds picture and text, cards, steps, a quote and a call to action, and the
 * menu's families. LANDING-CTA (boards A10d to A10g) adds the hero's product picture (showcase and
 * its showcase_* words) and direct button, a quote's note, and two blocks a visitor can use before
 * joining: try_editor and first_chapter. PLANS-1 adds Plan cards and Plan table for the Plans page
 * (board A10b). S1-E11-92 adds the parts the product pages share (Plays is the first).
 */
import { z } from 'zod';

import { interfaceLanguages, type InterfaceLanguage } from './interfaceLanguages';

/** The three kinds of page (criterion 1). */
export const landingPageTypes = ['contest', 'campaign', 'information'] as const;
export type LandingPageType = (typeof landingPageTypes)[number];

/** The four brand themes (criterion 2; proposal: the pill palette's four main tints). */
export const landingThemes = ['plum', 'gold', 'sage', 'sky'] as const;
export type LandingTheme = (typeof landingThemes)[number];

/** The block kinds of this part, in the order the "Add a block" menu lists them. */
export const landingBlockKinds = [
  'hero',
  'text',
  'key_dates',
  'who_can_enter',
  'prize',
  'how_to_enter',
  'rules',
  'questions',
  'featured',
  'remind_me',
  // S1-E11-34 (CMS-2b): the page builder's new blocks.
  'picture_text',
  'cards',
  'steps',
  'quote',
  'call_to_action',
  // LANDING-CTA (boards A10d and A10e): try the editor, and read a first chapter now.
  'try_editor',
  'first_chapter',
  // PLANS-1 (board A10b): the plan cards and the plans side by side, for the Plans page.
  'plan_cards',
  'plan_table',
  // LANDING-FIX-1b (doc tab "Layout: one look per page", approved by Robert, 14 Dec 2026): each
  // landing page's own signature section.
  'three_ways',
  'story_shelves',
  'noticeboard',
  'timeline',
  'facts_table',
  // ABOUT-3 (About us rebuild, board v5.8 approved by Robert, 19 Dec 2026, 16:29 UTC): the About
  // us page's own sections. Each list is one line per item ("Title | words"), like the plan and
  // signature blocks; lib/aboutLines.ts reads them and landing_about_problems() checks them.
  'mission_values',
  'name_meanings',
  'founder_story',
  'person_facts',
  'big_numbers',
  'goal_cards',
  'journey',
  'icon_tiles',
  'help_band',
  // S1-E11-92 (Plays; the drawing of 23 Dec 2026): the parts the eight product pages share, four
  // tinted cards and the last band with the yarn, and the two boxes a visitor tries on Plays.
  'picture_cards',
  // S1-E20-22 (Where to post): short cards with an icon and, when staff want, links.
  'icon_cards',
  'closing',
  'try_play',
  'rename_cast',
  // S1-E11-100: "More to try", links to other public pages.
  'more_links',
  // S1-E11-93: a sample story's relationship map, drawn by Story Atlas itself.
  'atlas_map',
  // S1-E11-99 (Cookbooks): a recipe whose amounts follow the servings, the cook view, and a card
  // with what a how-to guide needs.
  'try_recipe',
  'cook_view',
  'guide_card',
  // S1-E11-97 (Story Atlas): the planner's five parts with a sample story, and what a reader sees
  // of a shared plan.
  'try_atlas',
  'plan_share',
  // S1-E11-94 (Read): a passage with the reader's own paper, letters and bookmark, the first words
  // of classics in their own languages, and the two rows of real stories apart from each other.
  'try_reader',
  'classics_languages',
  'trending_row',
  'completed_row',
  // S1-E11-95 (Together): lines of a story with what readers said about each, and two lists side
  // by side.
  'try_comments',
  'two_lists',
  // S1-E11-96 (Classes): a class space, class points to give and a certificate to change.
  'class_room',
  'class_points',
  'try_certificate',
  // S1-E11-98 (Book clubs): a space to name and color.
  'try_space',
] as const;
export type LandingBlockKind = (typeof landingBlockKinds)[number];

/**
 * The "Add a block" menu's families, in order, each with its blocks (S1-E11-34 criterion 1; the
 * idea of block families comes from Engage Grow Hub's builder, ideas only).
 */
export const landingBlockFamilies = [
  { family: 'top', kinds: ['hero'] },
  {
    family: 'words',
    // ABOUT-3: the About us page's founder story, mission and values, and the name's meanings.
    kinds: ['text', 'picture_text', 'quote', 'founder_story', 'mission_values', 'name_meanings'],
  },
  // LANDING-CTA: the two blocks a visitor can use before joining (boards A10d and A10e).
  {
    family: 'try',
    kinds: [
      'try_editor',
      'first_chapter',
      'three_ways',
      'try_play',
      'rename_cast',
      'atlas_map',
      'try_recipe',
      'cook_view',
      'try_atlas',
      'plan_share',
      'try_reader',
      'try_comments',
      'class_points',
      'try_certificate',
      'try_space',
    ],
  },
  {
    family: 'lists',
    kinds: [
      'cards',
      'picture_cards',
      'icon_cards',
      'guide_card',
      'steps',
      'questions',
      'timeline',
      'facts_table',
      'noticeboard',
      'two_lists',
      'class_room',
      // ABOUT-3: the About us page's lists.
      'person_facts',
      'big_numbers',
      'goal_cards',
      'journey',
      'icon_tiles',
    ],
  },
  { family: 'contest', kinds: ['key_dates', 'who_can_enter', 'prize', 'how_to_enter', 'rules'] },
  {
    family: 'stories',
    kinds: ['featured', 'story_shelves', 'trending_row', 'completed_row', 'classics_languages'],
  },
  { family: 'plans', kinds: ['plan_cards', 'plan_table'] },
  {
    family: 'ending',
    kinds: ['call_to_action', 'more_links', 'closing', 'remind_me', 'help_band'],
  },
] as const satisfies readonly { family: string; kinds: readonly LandingBlockKind[] }[];
export type LandingBlockFamily = (typeof landingBlockFamilies)[number]['family'];

/**
 * The two languages every page is written in (criterion 3): publishing needs both. The database checks
 * the same pair in landing_two_language_problems().
 */
export const landingRequiredLanguages = ['ro', 'en'] as const;

/**
 * A language a page may hold words in: any the site knows (S1-E18-21), so a new language needs no
 * change here. A page is read in one of the others only when it has every text in it; until then
 * its reader gets the English page (LOCALISE-2; landing_complete_languages() in the database).
 */
export type LandingLanguage = InterfaceLanguage;

/** The languages a page may have beside Romanian and English. */
export type LandingOtherLanguage = Exclude<LandingLanguage, 'ro' | 'en'>;
export const landingOtherLanguages = interfaceLanguages.filter(
  (language): language is LandingOtherLanguage => language !== 'ro' && language !== 'en',
);

/** The platform age groups who can enter (S1-E11-15). */
export const landingAgeGroups = ['13_to_15', '16_to_17', '18_and_over'] as const;
export type LandingAgeGroup = (typeof landingAgeGroups)[number];

/**
 * The text fields of each block kind with their limits and whether they are required. The same
 * table is landing_block_field_rules() in the database.
 */
export const landingFieldRules: Record<
  LandingBlockKind,
  readonly { field: string; longest: number; isRequired: boolean }[]
> = {
  hero: [
    { field: 'title', longest: 80, isRequired: true },
    { field: 'intro', longest: 300, isRequired: false },
    // BOOKS-A10 (board A10): the kicker above the title, the title's second line in violet and
    // the two buttons, for visitors ("Join for free") and for members ("Join writing month").
    { field: 'kicker', longest: 80, isRequired: false },
    { field: 'title_accent', longest: 80, isRequired: false },
    { field: 'button_label', longest: 40, isRequired: false },
    { field: 'member_button_label', longest: 40, isRequired: false },
    // NEWLOOK-3d (board A10): the note under the buttons, optional.
    { field: 'note', longest: 200, isRequired: false },
    // LANDING-CTA (boards A10d to A10g): the words inside the product picture beside the title.
    // Each is optional here; landing_block_extra_problems() asks for the description (the
    // picture's alt text) once a picture is picked (see landingShowcaseKinds).
    { field: 'showcase_alt', longest: 200, isRequired: false },
    { field: 'showcase_label', longest: 80, isRequired: false },
    { field: 'showcase_status', longest: 80, isRequired: false },
    { field: 'showcase_title', longest: 120, isRequired: false },
    { field: 'showcase_text', longest: 600, isRequired: false },
    { field: 'showcase_lines', longest: 600, isRequired: false },
    { field: 'showcase_meta', longest: 120, isRequired: false },
    // LANDING-FIX-1b (board A10gp): the facts beside the title, one a line, up to four.
    { field: 'facts', longest: 400, isRequired: false },
  ],
  text: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 4000, isRequired: true },
  ],
  key_dates: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'note', longest: 300, isRequired: false },
  ],
  who_can_enter: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 1000, isRequired: true },
  ],
  prize: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 1000, isRequired: true },
  ],
  how_to_enter: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 2000, isRequired: true },
  ],
  rules: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 1000, isRequired: false },
    { field: 'link_label', longest: 80, isRequired: true },
  ],
  questions: [
    { field: 'heading', longest: 80, isRequired: true },
    // S1-E11-97: a line under the contact address, such as a link to a Help page.
    { field: 'note', longest: 200, isRequired: false },
  ],
  featured: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'intro', longest: 300, isRequired: false },
  ],
  remind_me: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'intro', longest: 300, isRequired: false },
  ],
  picture_text: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 2000, isRequired: true },
  ],
  cards: [{ field: 'heading', longest: 80, isRequired: true }],
  steps: [{ field: 'heading', longest: 80, isRequired: true }],
  quote: [
    { field: 'quote', longest: 300, isRequired: true },
    { field: 'source', longest: 80, isRequired: false },
    // LANDING-CTA (boards A10d to A10g): the line beside the quote, optional.
    { field: 'note', longest: 200, isRequired: false },
  ],
  call_to_action: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'button_label', longest: 40, isRequired: true },
  ],
  // LANDING-CTA (board A10d): the small editor a visitor can type in, with nothing saved.
  try_editor: [
    { field: 'kicker', longest: 80, isRequired: false },
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'button_label', longest: 40, isRequired: true },
  ],
  // LANDING-CTA (board A10e): a first chapter picked at random, and "Another one".
  first_chapter: [
    { field: 'kicker', longest: 80, isRequired: false },
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'button_label', longest: 40, isRequired: true },
  ],
  // PLANS-1 (board A10b): one line per item; the format is in lib/planBlocks.ts and in the
  // migration …_plans_page_and_offer_banner.sql, which checks it before publishing.
  plan_cards: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'plans', longest: 3000, isRequired: true },
  ],
  plan_table: [
    { field: 'heading', longest: 80, isRequired: true },
    // S1-E20-14: the line above the table that says from when it holds.
    { field: 'intro', longest: 120, isRequired: false },
    { field: 'columns', longest: 400, isRequired: true },
    { field: 'rows', longest: 8000, isRequired: true },
    { field: 'note', longest: 300, isRequired: false },
  ],
  // LANDING-FIX-1b (board A10d): one paragraph shown three ways, in a notes app, in the editor and
  // published with a reader's note on one line. lib/signatureLines.ts reads
  // the lines; a meta line's middot parts it into left and right (S1-E11-93).
  three_ways: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 200, isRequired: false },
    { field: 'notes_label', longest: 60, isRequired: true },
    { field: 'notes_meta', longest: 40, isRequired: false },
    { field: 'editor_label', longest: 60, isRequired: true },
    { field: 'editor_title', longest: 120, isRequired: true },
    { field: 'published_label', longest: 60, isRequired: true },
    { field: 'published_title', longest: 120, isRequired: true },
    { field: 'passage', longest: 300, isRequired: true },
    { field: 'highlight', longest: 200, isRequired: false },
    { field: 'note_by', longest: 40, isRequired: false },
    { field: 'note', longest: 200, isRequired: false },
  ],
  // LANDING-FIX-1b (board A10e): Trending and Completed, the real shelves Discover shows.
  story_shelves: [{ field: 'heading', longest: 80, isRequired: false }],
  // LANDING-FIX-1b (board A10f): forums and spaces pinned side by side, then a few facts. One line
  // per pin ("Title | the line under it"); lib/noticeboard.ts reads them.
  noticeboard: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'forums_heading', longest: 120, isRequired: true },
    { field: 'forums', longest: 800, isRequired: true },
    { field: 'spaces_heading', longest: 120, isRequired: true },
    { field: 'spaces', longest: 800, isRequired: true },
    { field: 'facts', longest: 400, isRequired: false },
  ],
  // LANDING-FIX-1b (board A10g): a term week by week, and the facts a head teacher asks first.
  timeline: [{ field: 'heading', longest: 80, isRequired: true }],
  facts_table: [{ field: 'heading', longest: 80, isRequired: true }],
  // ABOUT-3 (About us, board v5.8): the line formats are in lib/aboutLines.ts and in
  // …about3_about_us_rebuild.sql, which checks them before publishing.
  mission_values: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'mission_label', longest: 40, isRequired: true },
    { field: 'mission', longest: 200, isRequired: true },
    { field: 'vision_label', longest: 40, isRequired: true },
    { field: 'vision', longest: 200, isRequired: true },
    { field: 'values', longest: 1200, isRequired: true },
  ],
  name_meanings: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'intro', longest: 300, isRequired: false },
    { field: 'meanings', longest: 1200, isRequired: true },
    { field: 'quote', longest: 200, isRequired: false },
  ],
  founder_story: [
    { field: 'quote', longest: 300, isRequired: true },
    { field: 'body', longest: 2000, isRequired: true },
    { field: 'name', longest: 40, isRequired: true },
    { field: 'role', longest: 40, isRequired: false },
    { field: 'photo_alt', longest: 200, isRequired: true },
  ],
  person_facts: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'statement', longest: 200, isRequired: false },
    { field: 'body', longest: 400, isRequired: false },
    { field: 'link_label', longest: 40, isRequired: false },
    { field: 'fact_lines', longest: 1500, isRequired: true },
  ],
  big_numbers: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'numbers', longest: 1200, isRequired: true },
    { field: 'body', longest: 600, isRequired: false },
    { field: 'sources', longest: 1200, isRequired: false },
  ],
  goal_cards: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'intro', longest: 300, isRequired: false },
    { field: 'goals', longest: 2500, isRequired: true },
    { field: 'note', longest: 200, isRequired: false },
    { field: 'link_label', longest: 40, isRequired: false },
  ],
  journey: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'intro', longest: 300, isRequired: false },
    { field: 'stops', longest: 3000, isRequired: true },
    { field: 'here_label', longest: 40, isRequired: false },
    { field: 'end_when', longest: 40, isRequired: false },
    { field: 'end_title', longest: 80, isRequired: false },
    { field: 'end_words', longest: 300, isRequired: false },
  ],
  icon_tiles: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'tiles', longest: 1500, isRequired: true },
  ],
  help_band: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 800, isRequired: false },
    { field: 'ways', longest: 2000, isRequired: true },
    { field: 'button_label', longest: 60, isRequired: false },
  ],
  // S1-E11-92: the parts of the product pages. The database keeps the same rows in
  // landing_tool_field_rules(), so a later page adds its kinds there and here only. The line
  // format of "cards" is in lib/pictureCardLines.ts and in landing_tool_problems().
  // S1-E20-22: a card is one line, "Title | words | icon | tint | link > /address ; …"
  // (lib/iconCardLines.ts).
  icon_cards: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 200, isRequired: false },
    { field: 'icon_lines', longest: 2000, isRequired: true },
  ],
  picture_cards: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'cards', longest: 2000, isRequired: true },
  ],
  closing: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'second_label', longest: 40, isRequired: false },
    // S1-E11-96: words here give the band its own main button, to the band's link.
    { field: 'button_label', longest: 40, isRequired: false },
  ],
  try_play: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'typed_label', longest: 60, isRequired: true },
    { field: 'readers_label', longest: 60, isRequired: true },
    { field: 'scene', longest: 600, isRequired: true },
  ],
  rename_cast: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'field_label', longest: 60, isRequired: true },
    { field: 'name', longest: 24, isRequired: true },
    { field: 'scene', longest: 600, isRequired: true },
  ],
  // S1-E11-100: the line format of "links" is in lib/moreLinkLines.ts and landing_tool_problems().
  more_links: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'links', longest: 800, isRequired: true },
  ],
  // S1-E11-93: the line formats are in lib/atlasSample.ts and landing_tool_problems().
  atlas_map: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'link_label', longest: 40, isRequired: true },
    { field: 'areas', longest: 400, isRequired: true },
    { field: 'people', longest: 1200, isRequired: true },
    { field: 'ties', longest: 1600, isRequired: true },
  ],
  // S1-E11-99: the line formats are in lib/recipeSample.ts and landing_tool_problems().
  try_recipe: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'serves', longest: 2, isRequired: true },
    { field: 'ingredients', longest: 800, isRequired: true },
    { field: 'recipe_steps', longest: 1200, isRequired: true },
  ],
  cook_view: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'recipe_steps', longest: 1200, isRequired: true },
  ],
  guide_card: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'title', longest: 80, isRequired: true },
    { field: 'parts', longest: 600, isRequired: true },
  ],
  // S1-E11-97: the line formats are in lib/planSample.ts, lib/atlasSample.ts and
  // landing_tool_problems().
  try_atlas: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'areas', longest: 400, isRequired: true },
    { field: 'cast_lines', longest: 800, isRequired: true },
    { field: 'sheet_role', longest: 80, isRequired: true },
    { field: 'sheet_lines', longest: 1200, isRequired: true },
    { field: 'people', longest: 1200, isRequired: true },
    { field: 'ties', longest: 1600, isRequired: true },
    { field: 'world_names', longest: 600, isRequired: true },
    { field: 'entry_text', longest: 800, isRequired: true },
    { field: 'rules_label', longest: 60, isRequired: true },
    { field: 'world_rules', longest: 600, isRequired: true },
    { field: 'act_chapters', longest: 1600, isRequired: true },
    { field: 'idea_lines', longest: 1200, isRequired: true },
  ],
  plan_share: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'reached_label', longest: 60, isRequired: true },
    { field: 'title', longest: 80, isRequired: true },
    { field: 'story_name', longest: 80, isRequired: true },
    { field: 'shared_cast', longest: 800, isRequired: true },
  ],
  // S1-E11-94: the line formats are in lib/readingSample.ts and landing_reading_sample_problems().
  try_reader: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'passage_lines', longest: 800, isRequired: true },
    { field: 'note', longest: 120, isRequired: true },
    { field: 'link_label', longest: 40, isRequired: true },
    { field: 'chapter_path', longest: 200, isRequired: true },
  ],
  classics_languages: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'link_label', longest: 40, isRequired: true },
    { field: 'classic_lines', longest: 1600, isRequired: true },
  ],
  trending_row: [{ field: 'heading', longest: 80, isRequired: true }],
  completed_row: [{ field: 'heading', longest: 80, isRequired: true }],
  // S1-E11-95: the line formats are in lib/talkLines.ts and landing_together_problems().
  // S1-E11-96: the line formats are in lib/classLines.ts and landing_class_problems().
  class_room: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'room_meta', longest: 80, isRequired: false },
    { field: 'task_title', longest: 80, isRequired: true },
    { field: 'task_due', longest: 60, isRequired: true },
    { field: 'task_reminder', longest: 80, isRequired: false },
    { field: 'student_lines', longest: 400, isRequired: true },
  ],
  class_points: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: true },
    { field: 'point_lines', longest: 400, isRequired: true },
  ],
  try_certificate: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: true },
    { field: 'person_name', longest: 40, isRequired: true },
    { field: 'programme_name', longest: 80, isRequired: true },
    { field: 'class_name', longest: 60, isRequired: true },
    { field: 'teacher_name', longest: 60, isRequired: true },
  ],
  // S1-E11-98: the line formats are in lib/spaceLines.ts and landing_space_problems().
  try_space: [
    { field: 'heading', longest: 60, isRequired: true },
    { field: 'owner_name', longest: 40, isRequired: true },
    { field: 'body', longest: 300, isRequired: true },
    { field: 'thread_lines', longest: 600, isRequired: true },
    { field: 'space_rules', longest: 400, isRequired: true },
  ],
  try_comments: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'talk_lines', longest: 1600, isRequired: true },
    { field: 'note', longest: 80, isRequired: true },
  ],
  two_lists: [
    { field: 'heading', longest: 80, isRequired: true },
    { field: 'body', longest: 300, isRequired: false },
    { field: 'left_title', longest: 80, isRequired: true },
    { field: 'left_intro', longest: 120, isRequired: false },
    { field: 'left_lines', longest: 800, isRequired: true },
    { field: 'left_link', longest: 120, isRequired: true },
    { field: 'right_title', longest: 80, isRequired: true },
    { field: 'right_intro', longest: 120, isRequired: false },
    { field: 'right_lines', longest: 800, isRequired: true },
    { field: 'right_link', longest: 120, isRequired: true },
  ],
};

/**
 * The product pictures a hero can show beside its title (LANDING-CTA; Robert, 12 Dec 2026: "show
 * the product so visitors see how it works"): the editor, the reader at night, a forum thread or a
 * class space, each a faithful drawing of our own screen with the words staff write in the
 * showcase_* fields. The same list is in landing_block_extra_problems().
 */
export const landingShowcaseKinds = [
  'editor',
  'reader',
  'forum',
  'class_space',
  // ABOUT-3 (About us hero, board v5.8): a wall of real story covers, shuffled on every visit.
  'cover_wall',
  // S1-E11-92 (product pages): no drawing, the page's own try box works inside the hero band.
  'tool',
  // S1-E20-22 (Where to post): the choice a writer makes when publishing, in a white card.
  'who_can_read',
  // S1-E20-14 (Plans page): no drawing, a white card with a few words beside the title.
  'words_card',
  // S1-E20-16 (Team up with us): no drawing of a screen, a ball of fluff beside the title.
  'fluff',
] as const;
export type LandingShowcaseKind = (typeof landingShowcaseKinds)[number];

/**
 * The tints a band may take, the same list as landing_tool_problems() (S1-E11-92): the hero of a
 * product page and its bands. Neighbouring bands never share one (Anna's drawing, 23 Dec 2026).
 */
export const landingTints = ['lilac', 'sky', 'yellow', 'pink', 'green'] as const;
export type LandingTint = (typeof landingTints)[number];

/** The blocks drawn on a tinted band whose tint staff pick. The hero has one with a try box. */
export const landingTintKinds: readonly LandingBlockKind[] = [
  'closing',
  'rename_cast',
  'atlas_map',
  // S1-E11-99.
  'cook_view',
  'guide_card',
  // S1-E11-97.
  'plan_share',
  // S1-E11-94.
  'classics_languages',
  // S1-E20-22: a facts table on a tint folds into rows on phones; without one it stays as it was.
  'facts_table',
];

/**
 * The pictures a closing band can show (S1-E11-93): the yarn unravelling, a sheet of paper, balls
 * of yarn or a ball of fluff. The same list is in landing_tool_problems().
 */
export const landingClosingPictures = ['unravel', 'paper', 'yarn', 'fluff'] as const;
export type LandingClosingPicture = (typeof landingClosingPictures)[number];

/** The blocks that may carry a picture, and the longest its alt text may be (part a2a). */
export const landingPictureKinds: readonly LandingBlockKind[] = ['hero', 'text', 'picture_text'];

/**
 * The links a block may carry: one of our pages ("/help/contest-rules", never "//" which a browser
 * reads as another site) or an https address. The same rule as landing_block_extra_problems() in
 * the database (S1-E11-34 break test: a draft's link is drawn in the staff preview before publish
 * checks it, so the page draws only links that pass). One of our pages may carry its filters
 * ("/discover/all/classics?category=plays", S1-E11-92); the database allows them on a closing band.
 */
export const landingLinkPattern = /^(\/([a-z0-9_-][a-z0-9/_-]*(\?[a-z0-9_=&-]+)?)?|https:\/\/\S+)$/;

/**
 * The address to draw for a block's link, or "#" when it isn't one we allow.
 *
 * @param link - the block's link as stored
 * @returns a safe href
 */
export function safeLandingLink(link: string | undefined): string {
  const trimmed = (link ?? '').trim();
  return landingLinkPattern.test(trimmed) ? trimmed : '#';
}

/**
 * The blocks that link somewhere: one of our pages or an https address. The hero's link is where
 * its buttons go, needed only when it has one (BOOKS-A10).
 */
export const landingLinkKinds: readonly LandingBlockKind[] = [
  'rules',
  'call_to_action',
  'hero',
  // ABOUT-3: Meet Robert's LinkedIn button and the UN goals' "About the goals" link.
  'person_facts',
  'goal_cards',
  // S1-E11-92: where the last band's quiet second button goes; needed only when it has one.
  'closing',
  // S1-E11-93: where "See the Story Atlas" goes.
  'atlas_map',
  // S1-E11-94: where "Explore classics" goes.
  'classics_languages',
];

/** The blocks made of a list of entries (a title and a few words each), and how many each holds. */
export const landingEntryCounts = {
  cards: { fewest: 2, most: 4 },
  steps: { fewest: 2, most: 6 },
  // LANDING-FIX-1b: a term's weeks (board A10g) and a facts table's rows.
  timeline: { fewest: 2, most: 6 },
  facts_table: { fewest: 2, most: 8 },
} as const;

/**
 * The line-by-line fields of LANDING-FIX-1b and how many lines each may hold: a hero's facts and
 * a noticeboard's pins and facts. The same limits are in landing_signature_problems().
 */
export const landingLineCounts: Record<string, { fewest: number; most: number }> = {
  forums: { fewest: 1, most: 6 },
  spaces: { fewest: 1, most: 6 },
  facts: { fewest: 0, most: 4 },
  // ABOUT-3 (About us, board v5.8): the same limits as landing_about_problems().
  values: { fewest: 3, most: 3 },
  meanings: { fewest: 2, most: 4 },
  fact_lines: { fewest: 1, most: 8 },
  numbers: { fewest: 2, most: 4 },
  sources: { fewest: 0, most: 6 },
  goals: { fewest: 1, most: 5 },
  stops: { fewest: 2, most: 10 },
  tiles: { fewest: 2, most: 4 },
  ways: { fewest: 1, most: 4 },
  // S1-E11-92 (landing_tool_problems()).
  cards: { fewest: 2, most: 6 },
  // S1-E20-22 (landing_icon_card_problems()).
  icon_lines: { fewest: 2, most: 4 },
  // S1-E11-93 (landing_tool_problems()).
  areas: { fewest: 2, most: 8 },
  people: { fewest: 2, most: 12 },
  ties: { fewest: 1, most: 20 },
  // S1-E11-99 (landing_tool_problems()).
  ingredients: { fewest: 1, most: 20 },
  recipe_steps: { fewest: 2, most: 12 },
  parts: { fewest: 1, most: 6 },
  // S1-E11-97 (landing_tool_problems()).
  cast_lines: { fewest: 1, most: 8 },
  sheet_lines: { fewest: 1, most: 8 },
  world_names: { fewest: 1, most: 10 },
  world_rules: { fewest: 1, most: 6 },
  act_chapters: { fewest: 1, most: 12 },
  idea_lines: { fewest: 1, most: 8 },
  shared_cast: { fewest: 2, most: 8 },
  // S1-E11-94 (landing_reading_sample_problems()).
  passage_lines: { fewest: 3, most: 8 },
  classic_lines: { fewest: 2, most: 6 },
  // S1-E11-95 (landing_together_problems()).
  talk_lines: { fewest: 2, most: 24 },
  left_lines: { fewest: 2, most: 6 },
  right_lines: { fewest: 2, most: 6 },
  // S1-E11-96 (landing_class_problems()).
  student_lines: { fewest: 2, most: 6 },
  point_lines: { fewest: 2, most: 5 },
};
export type LandingEntryKind = keyof typeof landingEntryCounts;

/** The limits of one card or step. */
export const landingEntryLimits = { title: 80, body: 300 } as const;
export const landingAltLongest = 200;

/** The most stories a Featured block picks by hand or shows (part a2a). */
export const landingMostFeatured = 12;

/** How a Featured block picks its stories. */
export const landingFeaturedModes = ['hand', 'tag'] as const;
export type LandingFeaturedMode = (typeof landingFeaturedModes)[number];

/** The limits of one question and its answer. */
export const landingQuestionLimits = { question: 200, answer: 1000 } as const;

/** The most blocks a page may hold. */
export const landingMostBlocks = 30;

/** One question and its answer, in one language. */
const questionItemSchema = z.object({ question: z.string(), answer: z.string() });

/** One card or step, in one language (S1-E11-34). */
const entryItemSchema = z.object({ title: z.string(), body: z.string() });
export type LandingEntry = z.infer<typeof entryItemSchema>;

/**
 * One language's words of a block: text fields by name, questions for a Questions block and
 * entries for Cards and Steps.
 */
const blockWordsSchema = z
  .object({
    items: z.array(questionItemSchema).optional(),
    entries: z.array(entryItemSchema).optional(),
  })
  .catchall(z.union([z.string(), z.array(questionItemSchema), z.array(entryItemSchema)]));
export type LandingBlockWords = z.infer<typeof blockWordsSchema>;

/** The words in every other language, each of which a block may leave out (S1-E18-21). */
const otherLanguagesWords = Object.fromEntries(
  landingOtherLanguages.map((language) => [language, blockWordsSchema.optional()]),
) as Record<LandingOtherLanguage, z.ZodOptional<typeof blockWordsSchema>>;

/** The key dates, shared by both languages (ISO dates, empty while not chosen). */
const keyDatesSchema = z.object({
  entries_open: z.string(),
  entries_close: z.string(),
  results: z.string(),
});

/** One block: its kind, its words in each language and the fields both languages share. */
export const landingBlockSchema = z.object({
  /** A stable key for the editor's list; never shown. */
  id: z.string(),
  kind: z.enum(landingBlockKinds),
  ro: blockWordsSchema,
  en: blockWordsSchema,
  ...otherLanguagesWords,
  /** key_dates only. */
  dates: keyDatesSchema.optional(),
  /** who_can_enter only. */
  age_groups: z.array(z.enum(landingAgeGroups)).optional(),
  /** rules and call_to_action: one of our pages ("/help/contest-rules") or an https address. */
  link: z.string().optional(),
  /** hero, text and picture_text: an uploaded picture; its alt text is "alt" in each language. */
  picture_id: z.string().optional(),
  /** featured only: by hand (story addresses) or by tag. */
  mode: z.enum(landingFeaturedModes).optional(),
  story_slugs: z.array(z.string()).optional(),
  tag: z.string().optional(),
  /** hero only: show the words every writer wrote this month (BOOKS-A10, board A10). */
  live_count: z.boolean().optional(),
  /** hero only: the product picture beside the title (LANDING-CTA, boards A10d to A10g). */
  showcase: z.enum(landingShowcaseKinds).optional(),
  /**
   * hero only: the button opens its link for visitors too, instead of Sign up first (LANDING-CTA:
   * "Start reading" opens Discover and "Write to us" opens Contact us).
   */
  button_direct: z.boolean().optional(),
  /**
   * call_to_action and closing: the live early-member offer line (Staff › Website › Offer banner) shows
   * above the button for visitors, and hides itself after its end date (LANDING-FIX-1a).
   */
  offer_line: z.boolean().optional(),
  /**
   * icon_cards only: the heading is read by screen readers and not drawn, for cards whose own
   * titles say enough (S1-E20-22).
   */
  heading_hidden: z.boolean().optional(),
  /** icon_cards only: every card stays open on phones instead of folding into a row (S1-E20-16). */
  cards_open: z.boolean().optional(),
  /** A hero with a try box, and the blocks in landingTintKinds: the band's tint (S1-E11-92). */
  tint: z.enum(landingTints).optional(),
  /** closing only: the band's picture; the unravelling yarn when left out (S1-E11-93). */
  closing_picture: z.enum(landingClosingPictures).optional(),
  /** closing only: no picture in the band, for a page whose hero already shows one (S1-E20-16). */
  picture_hidden: z.boolean().optional(),
  /** closing only: the quiet link alone, without the page's main button (S1-E20-16). */
  main_button_hidden: z.boolean().optional(),
  /**
   * facts_table and two_lists: the icon beside each row's label or each list's name, in order, with
   * commas between them ("tag, lock, globe"; S1-E20-25). The same in every language.
   */
  row_icons: z.string().optional(),
});
export type LandingBlock = z.infer<typeof landingBlockSchema>;

/**
 * A landing page's search fields in one language (S1-E11-38): empty fields use the hero's title
 * and introduction (server/landing-preview.ts). The limits match the website pages'
 * (pageSearchLimits) and landing_search_problems().
 */
const landingSearchWordsSchema = z.object({
  title: z.string().default(''),
  description: z.string().default(''),
});

/** The search fields in every other language, each of which a page may leave out (S1-E18-21). */
const otherLanguagesSearch = Object.fromEntries(
  landingOtherLanguages.map((language) => [language, landingSearchWordsSchema.optional()]),
) as Record<LandingOtherLanguage, z.ZodOptional<typeof landingSearchWordsSchema>>;

/** A landing page's search fields: the words in each language, and the "hide" switch. */
export const landingSearchSchema = z.object({
  hidden: z.boolean().default(false),
  ro: landingSearchWordsSchema.default({ title: '', description: '' }),
  en: landingSearchWordsSchema.default({ title: '', description: '' }),
  ...otherLanguagesSearch,
});
export type LandingSearch = z.infer<typeof landingSearchSchema>;

/** A version's content. */
export const landingContentSchema = z.object({
  theme: z.enum(landingThemes),
  blocks: z.array(landingBlockSchema),
  /** The search and share fields (S1-E11-38); optional, so older versions still read. */
  search: landingSearchSchema.optional(),
});
export type LandingContent = z.infer<typeof landingContentSchema>;

/** A picture as picture_state_json() describes it. */
const storedPictureSchema = z.object({
  state: z.string(),
  bucket: z.string().nullable(),
  path: z.string().nullable(),
});

/**
 * A Remind me block's state for the reader (landing_reminder_json(), part a2b): when entries open,
 * whether they are open already and whether this reader asked to be reminded.
 */
export const landingReminderSchema = z.object({
  opens_on: z.string().nullable(),
  is_open: z.boolean(),
  is_set: z.boolean(),
});
export type LandingReminder = z.infer<typeof landingReminderSchema>;

/**
 * One published contest result (contest_results_json(), contests part 13b2b): winner or finalist,
 * the writer's pen name only, and the story when the visitor may open it (S1-E11-15 criterion 8).
 */
export const landingResultSchema = z.object({
  placing: z.enum(['winner', 'finalist']),
  pen_name: z.string(),
  story: z.object({ slug: z.string(), title: z.string() }).nullable(),
});
export type LandingResult = z.infer<typeof landingResultSchema>;

/** The public read of /c/<slug> (landing_page()). */
export const publicLandingPageSchema = z.object({
  slug: z.string(),
  type: z.enum(landingPageTypes),
  state: z.enum(['live', 'ended']),
  show_from: z.string(),
  take_down_on: z.string().nullable(),
  /** The languages the page can be read in from start to end, today (S1-E18-21). */
  languages: z.array(z.string()).default(['en', 'ro']),
  /** The words in Romanian, in English and, when it is on that list, in the reader's language. */
  content: landingContentSchema,
  /** Part a2a: the pictures the visitor may see, by picture ID. */
  pictures: z.record(z.string(), storedPictureSchema).default({}),
  /** Part a2a: each Featured block's story cards (story_card_json()), by block ID. */
  featured: z.record(z.string(), z.array(z.record(z.string(), z.unknown()))).default({}),
  /** Part a2b: the Remind me state for this reader, or null when the page has no such block. */
  reminder: landingReminderSchema.nullable().default(null),
  /** Contests part b2b: the contest's published results, or null. */
  results: z.array(landingResultSchema).nullable().default(null),
});
export type PublicLandingPage = z.infer<typeof publicLandingPageSchema>;

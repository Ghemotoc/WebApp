/**
 * heroLook: which look a landing page's hero takes, and which block it draws inside itself
 * (bundle LANDING-FIX-1b; doc tab "Layout: one look per page", approved by Robert, 14 Dec 2026:
 * "the pages looked the same").
 *
 * Each landing page has its own hero, chosen by the product picture staff picked for it:
 *   editor       Write: the pink card tint, a narrow text column and the working try-it editor
 *                filling two thirds (board A10dp). The page's Try the editor block moves into it.
 *   reader       Read: the sky card tint, the text on top and a full-width page of reading paper
 *                with a random classic and a Night switch (board A10ep). The page's Read a first
 *                chapter block moves into it.
 *   forum        Together: the yellow card tint and the conversation drawn large (board A10fp).
 *   class_space  Classes: Isabelline, the class space in a laptop frame and the facts a head
 *                teacher needs beside the title (board A10gp).
 *   cover_wall   About us (ABOUT-3, board v5.8): the lilac band with a slowly drifting wall of real
 *                story covers, shuffled on every visit (CoverWallHero, a lazy chunk).
 *   tool         The product pages (S1-E11-92; Plays first): a tinted band with the title, the words
 *                and the button on top and the page's try box working under them (ToolHero, a lazy
 *                chunk). The page's first try box moves into it.
 *   who_can_read  Where to post (S1-E20-22): a tinted band with the words on the left and a white card
 *                with the choice a writer makes when publishing on the right (SideCardHero).
 *   words_card   The Plans page (S1-E20-14): a tinted band with the words on the left and, when staff
 *                wrote any, a white card with a few words on the right (WordsCardHero).
 *   fluff        Team up with us (S1-E20-16): a tinted band with the words on the left and a ball of
 *                fluff on the right (FluffHero).
 *   plain        Any other page (contests, campaigns): the older open hero of board A10.
 * Who calls it: LandingPageView (to leave the moved block out of the list) and LandingHero (to
 * draw it). What it calls: nothing.
 */
import type { LandingBlock, LandingBlockKind, LandingShowcaseKind } from '@/schemas/landingPages';

/** The hero looks. */
export type HeroLook = LandingShowcaseKind | 'plain';

/**
 * The look a hero takes from its product picture.
 *
 * @param hero - the hero block, or undefined
 * @returns the look
 */
export function heroLookOf(hero: LandingBlock | undefined): HeroLook {
  return hero?.showcase ?? 'plain';
}

/** The block kinds each look draws inside the hero, when the page has one. */
const partnerKinds: Partial<Record<HeroLook, readonly LandingBlockKind[]>> = {
  editor: ['try_editor'],
  reader: ['first_chapter'],
  // Each product page has its own try box; the story that builds the page adds its kind here.
  tool: [
    'try_play',
    'try_editor',
    'try_recipe',
    'try_atlas',
    'try_reader',
    'try_comments',
    'class_room',
    'try_space',
  ],
};

/**
 * The block the hero draws inside itself: the page's first Try the editor block for the editor
 * look, its first Read a first chapter block for the reader look, its first try box for a product
 * page, nothing otherwise.
 *
 * @param hero - the hero block, or undefined
 * @param blocks - every block of the page
 * @returns the block, or undefined
 */
export function heroPartnerOf(
  hero: LandingBlock | undefined,
  blocks: readonly LandingBlock[],
): LandingBlock | undefined {
  const wanted = partnerKinds[heroLookOf(hero)];
  if (wanted === undefined) return undefined;
  return blocks.find((block) => wanted.includes(block.kind));
}

/** The signature sections of LANDING-FIX-1b, drawn by SignatureBlocks.tsx. */
export const signatureKinds: readonly LandingBlockKind[] = [
  'three_ways',
  'story_shelves',
  'trending_row',
  'completed_row',
  'noticeboard',
  'timeline',
  'facts_table',
];

/**
 * Says whether a block kind is one of the signature sections.
 *
 * @param kind - the block's kind
 * @returns true for three ways, story shelves and rows, noticeboard, timeline and facts table
 */
export function isSignatureKind(kind: LandingBlockKind): boolean {
  return signatureKinds.includes(kind);
}

/**
 * The About us page's own sections (ABOUT-3, board v5.8), drawn by the lazy chunk
 * components/about/AboutBlockView.tsx so their code loads only on that page.
 */
export const aboutKinds: readonly LandingBlockKind[] = [
  'mission_values',
  'name_meanings',
  'founder_story',
  'person_facts',
  'big_numbers',
  'goal_cards',
  'journey',
  'icon_tiles',
  'help_band',
];

/**
 * Says whether a block kind is one of the About us page's sections.
 *
 * @param kind - the block's kind
 * @returns true for the nine ABOUT-3 kinds
 */
export function isAboutKind(kind: LandingBlockKind): boolean {
  return aboutKinds.includes(kind);
}

/**
 * The product pages' own blocks (S1-E11-92), drawn by the lazy chunk
 * components/tools/ToolBlockView.tsx so their code loads only on those pages.
 */
export const toolKinds: readonly LandingBlockKind[] = [
  'picture_cards',
  'icon_cards',
  'closing',
  'try_play',
  'rename_cast',
  'more_links',
  'atlas_map',
  'try_recipe',
  'cook_view',
  'guide_card',
  'try_atlas',
  'plan_share',
  'try_reader',
  'classics_languages',
  'try_comments',
  'two_lists',
  'class_room',
  'class_points',
  'try_certificate',
  'try_space',
];

/**
 * Says whether a block kind is one of the product pages' own.
 *
 * @param kind - the block's kind
 * @returns true for picture and icon cards, the closing band, the links to other pages, the Atlas map, the recipe
 *   blocks, the plan's sharing band, the classics in their languages, two lists, a class with its points and the try boxes
 */
export function isToolKind(kind: LandingBlockKind): boolean {
  return toolKinds.includes(kind);
}

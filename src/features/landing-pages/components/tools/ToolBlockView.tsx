/**
 * ToolBlockView: draws one of the product pages' own blocks by its kind (S1-E11-92). It is the
 * default export of a lazy chunk (LandingBlockView and ToolHero load it only on a page that has
 * such a block), so none of this code weighs on the other pages.
 * Who draws it: LandingBlockView and ToolHero, for kinds isToolKind() accepts. What it calls: one
 * component per kind.
 */
import type { ComponentType, ReactNode } from 'react';

import type { LandingBlock, LandingBlockKind, LandingLanguage } from '@/schemas/landingPages';

import { AtlasMapBlock } from './AtlasMapBlock';
import { ClassPointsBlock } from './ClassPointsBlock';
import { ClassRoomBlock } from './ClassRoomBlock';
import { ClassicsLanguagesBlock } from './ClassicsLanguagesBlock';
import { ClosingBlock } from './ClosingBlock';
import { CookViewBlock } from './CookViewBlock';
import { GuideCardBlock } from './GuideCardBlock';
import { IconCardsBlock } from './IconCardsBlock';
import { MoreLinksBlock } from './MoreLinksBlock';
import { PictureCardsBlock } from './PictureCardsBlock';
import { RenameCastBlock } from './RenameCastBlock';
import { PlanShareBlock } from './PlanShareBlock';
import { TryAtlasBlock } from './TryAtlasBlock';
import { TryCertificateBlock } from './TryCertificateBlock';
import { TryCommentsBlock } from './TryCommentsBlock';
import { TryEditorTool } from './TryEditorTool';
import { TryPlayBlock } from './TryPlayBlock';
import { TryReaderBlock } from './TryReaderBlock';
import { TryRecipeBlock } from './TryRecipeBlock';
import { TrySpaceBlock } from './TrySpaceBlock';
import { TwoListsBlock } from './TwoListsBlock';

/** What every block needs; only the closing band draws the main button. */
interface ToolBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
  joinButton?: ReactNode;
}

/** The component that draws each kind. */
const toolBlocks: Partial<Record<LandingBlockKind, ComponentType<ToolBlockProps>>> = {
  picture_cards: PictureCardsBlock,
  icon_cards: IconCardsBlock,
  closing: ClosingBlock,
  try_play: TryPlayBlock,
  rename_cast: RenameCastBlock,
  more_links: MoreLinksBlock,
  atlas_map: AtlasMapBlock,
  try_recipe: TryRecipeBlock,
  cook_view: CookViewBlock,
  guide_card: GuideCardBlock,
  try_atlas: TryAtlasBlock,
  plan_share: PlanShareBlock,
  try_reader: TryReaderBlock,
  classics_languages: ClassicsLanguagesBlock,
  try_comments: TryCommentsBlock,
  two_lists: TwoListsBlock,
  class_room: ClassRoomBlock,
  class_points: ClassPointsBlock,
  try_certificate: TryCertificateBlock,
  try_space: TrySpaceBlock,
  // Only inside a product page's hero (S1-E11-93); anywhere else it is TryEditorBlock.
  try_editor: TryEditorTool,
};

/**
 * Renders the block.
 *
 * @returns the block, or null for a kind that isn't one of these
 */
export default function ToolBlockView(props: ToolBlockProps) {
  const Block = toolBlocks[props.block.kind];
  if (Block === undefined) return null;
  return <Block {...props} />;
}

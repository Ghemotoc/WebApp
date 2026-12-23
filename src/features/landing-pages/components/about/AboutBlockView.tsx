/**
 * AboutBlockView: draws one of the About us page's nine sections (ABOUT-3, board v5.8) by its
 * kind. It is the default export of a lazy chunk (LandingBlockView loads it only on a page that
 * has an About section), so none of this code weighs on the other pages' first load.
 * Who draws it: LandingBlockView, for kinds isAboutKind() accepts. What it calls: one section
 * component per kind.
 */
import type { ComponentType } from 'react';

import type { LandingBlock, LandingBlockKind, LandingLanguage } from '@/schemas/landingPages';

import { BigNumbersBlock } from './BigNumbersBlock';
import { FounderStoryBlock } from './FounderStoryBlock';
import { GoalCardsBlock } from './GoalCardsBlock';
import { HelpBandBlock } from './HelpBandBlock';
import { IconTilesBlock } from './IconTilesBlock';
import { JourneyBlock } from './JourneyBlock';
import { MissionValuesBlock } from './MissionValuesBlock';
import { NameMeaningsBlock } from './NameMeaningsBlock';
import { PersonFactsBlock } from './PersonFactsBlock';

/** What every section needs: the block and the language the visitor reads. */
interface AboutBlockProps {
  block: LandingBlock;
  language: LandingLanguage;
}

/** The section that draws each About kind. */
const aboutSections: Partial<Record<LandingBlockKind, ComponentType<AboutBlockProps>>> = {
  mission_values: MissionValuesBlock,
  name_meanings: NameMeaningsBlock,
  founder_story: FounderStoryBlock,
  person_facts: PersonFactsBlock,
  big_numbers: BigNumbersBlock,
  goal_cards: GoalCardsBlock,
  journey: JourneyBlock,
  icon_tiles: IconTilesBlock,
  help_band: HelpBandBlock,
};

/**
 * Renders the section for the block's kind.
 *
 * @returns the section, or null for a kind that isn't an About section
 */
export default function AboutBlockView({ block, language }: AboutBlockProps) {
  const Section = aboutSections[block.kind];
  if (Section === undefined) return null;
  return <Section block={block} language={language} />;
}

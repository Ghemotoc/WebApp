/**
 * TryAtlasPanel: the open part of the sample plan (S1-E11-97), one of the five the Story Atlas
 * has. The parts come from the planner itself, so a change there shows here too.
 * Who shows it: TryAtlasBlock, as a lazy chunk (it brings Story Atlas's texts with it). What it
 * calls: PlanCharacters, AtlasMapSample (the real relationship map), PlanWorld, PlanStoryline and
 * PlanIdeas.
 */
import type { LandingBlock, LandingLanguage } from '@/schemas/landingPages';

import { wordsOf } from '../../../lib/blocks';
import AtlasMapSample from '../AtlasMapSample';

import { PlanCharacters } from './PlanCharacters';
import { PlanIdeas } from './PlanIdeas';
import { PlanStoryline } from './PlanStoryline';
import { PlanWorld } from './PlanWorld';

/** What the panel needs. */
interface TryAtlasPanelProps {
  block: LandingBlock;
  language: LandingLanguage;
  /** The open part's place: Characters, Relationships, Story world, Storyline, Ideas. */
  open: number;
}

/**
 * Renders the open part.
 *
 * @returns the part
 */
export default function TryAtlasPanel({ block, language, open }: TryAtlasPanelProps) {
  const words = (field: string) => wordsOf(block, language, field);
  if (open === 0) {
    return (
      <PlanCharacters
        cast={words('cast_lines')}
        role={words('sheet_role')}
        sheet={words('sheet_lines')}
      />
    );
  }
  if (open === 1) {
    return <AtlasMapSample sampleKey={block.id} people={words('people')} ties={words('ties')} />;
  }
  if (open === 2) {
    return (
      <PlanWorld
        names={words('world_names')}
        entry={words('entry_text')}
        rulesLabel={words('rules_label')}
        rules={words('world_rules')}
      />
    );
  }
  if (open === 3) return <PlanStoryline chapters={words('act_chapters')} />;
  return <PlanIdeas ideas={words('idea_lines')} />;
}

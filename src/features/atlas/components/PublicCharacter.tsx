/**
 * PublicCharacter: one character's public page (story S1-E17-33; user stories bundle 6, story
 * 6.18, board E37).
 *
 * The head (board E37, NEWLOOK-8b): the 104 px face, and beside it "Back to characters" as a text
 * link over the name and one quiet line with the role in bold, the age and the pronouns when the
 * writer opened them. Then each part of the sheet the
 * writer opened (Basics as a grid of facts, the longer parts as paragraphs) and the connections
 * to the other characters readers can see, each a link to that character's page. Inside and In
 * the story stay private unless the writer opened them; the database leaves closed parts out.
 * Read-only, with the shared Report button (rule 6; S1-E17-34), which the writer's preview leaves
 * out. Who uses it: PublicPlanView. What it calls: CharacterFace, MetaLine, PublicSheetSection,
 * PublicCharacterConnections, PlanGuardPill and ReportButton.
 */
import { Link } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';
import { ReportButton } from '@/features/reporting/components/ReportButton';

import { sheetGroups, type SheetGroup, type StoryCharacter } from '../api/characters';
import type { PublicPlan } from '../api/publicPlan';
import { withoutLinkBrackets } from '../lib/crossLinks';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { CharacterFace } from './CharacterFace';
import { CrossLinkText } from './CrossLinkText';
import { PlanGuardPill } from './PlanGuardPill';
import { PublicCharacterConnections } from './PublicCharacterConnections';
import { PublicSheetSection, type SheetFact } from './PublicSheetSection';
import { ReaderSeriesLabel } from './ReaderSeriesLabel';

/** What the page needs. */
export interface PublicCharacterProps {
  plan: PublicPlan;
  character: StoryCharacter;
  base: string;
  isPreview: boolean;
}

/** The writer's own opened fields and the first appearance, shown after Basics' own facts. */
function useExtraFacts(plan: PublicPlan, character: StoryCharacter): SheetFact[] {
  const { t } = useAtlasTranslation();
  // Step 1: the writer's own fields the database let through.
  const facts: SheetFact[] = plan.cast.fields
    .filter((field) => (character.customValues[field.id] ?? '').trim() !== '')
    .map((field) => ({
      key: field.id,
      label: field.name,
      value: <CrossLinkText text={character.customValues[field.id] ?? ''} />,
    }));
  // Step 2: the first appearance, as a link to that chapter.
  const chapter = plan.chapters.find((candidate) => candidate.code === character.firstAppearance);
  if (chapter !== undefined) {
    facts.push({
      key: 'first-appearance',
      label: t('characters.firstAppearance'),
      value: (
        <Link to={`/s/${plan.storySlug}/${chapter.code}`} className="text-link underline">
          {chapter.title}
        </Link>
      ),
    });
  }
  return facts;
}

/** The head: the face, and beside it the way back, the name and the quiet line under it. */
function CharacterHead({
  plan,
  character,
  base,
}: {
  plan: PublicPlan;
  character: StoryCharacter;
  base: string;
}) {
  const { t } = useAtlasTranslation();
  return (
    <div className="flex min-w-0 items-start gap-5">
      <CharacterFace
        id={character.id}
        name={character.name}
        character={character}
        size="large"
        alt={character.pictureAlt}
      />
      <div className="flex min-w-0 flex-col gap-1">
        <Link
          to={`${base}/characters`}
          className="inline-flex min-h-6 items-center self-start type-label font-semibold text-link underline underline-offset-2"
        >
          {t('publicPlan.character.back')}
        </Link>
        <h2
          id="atlas-public-character-heading"
          className="m-0 mt-1 font-heading type-h2 font-semibold wrap-anywhere text-ink-heading"
        >
          {character.name}
        </h2>
        <MetaLine
          facts={[
            { text: t(`characters.role.${character.role}`), kind: 'state' },
            { text: withoutLinkBrackets(character.sheet.age_or_born ?? '') },
            { text: character.sheet.pronouns ?? '' },
          ]}
        />
        <ReaderSeriesLabel series={plan.series} fromSeries={character.fromSeries} linksToSeries />
        <div className="self-start empty:hidden">
          <PlanGuardPill guard={plan.itemGuards[character.id]} />
        </div>
      </div>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the character's article
 */
export function PublicCharacter({ plan, character, base, isPreview }: PublicCharacterProps) {
  const extraFacts = useExtraFacts(plan, character);
  const groups = Object.keys(sheetGroups) as SheetGroup[];
  return (
    <article
      aria-labelledby="atlas-public-character-heading"
      className="flex min-w-0 flex-col gap-6"
    >
      <CharacterHead plan={plan} character={character} base={base} />
      {groups.map((group) => (
        <PublicSheetSection
          key={group}
          group={group}
          character={character}
          extraFacts={group === 'basics' ? extraFacts : []}
        />
      ))}
      <PublicCharacterConnections plan={plan} characterId={character.id} base={base} />
      {!isPreview && (
        <div className="self-start">
          <ReportButton
            itemType="atlas_item"
            itemReference={character.id}
            itemLabel={character.name}
          />
        </div>
      )}
    </article>
  );
}

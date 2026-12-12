/**
 * AtlasDownloadParts: "Parts" in "Download the Atlas" (story PREMIUM-3, board E43): Cast, Story
 * world, Ideas, Storyline, Chapter plans and the Marketing page, each ticked to start with.
 * Pressing Download PDF with none ticked says so here and puts the focus on the group (DoD: a
 * member form never greys out its button).
 * Who uses it: AtlasDownloadForm. What it calls: AtlasDownloadChoiceRow and FieldProblem.
 */
import { FieldProblem } from '@/components/ui/FieldProblem';

import { atlasPdfParts, type AtlasPdfPart } from '../lib/atlasPdfPlan';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { AtlasDownloadChoiceRow } from './AtlasDownloadChoiceRow';

/** The group's ID, so a missing tick can take the focus there. */
export const atlasDownloadPartsId = 'atlas-download-parts';

/** What the list needs. */
interface AtlasDownloadPartsProps {
  chosen: AtlasPdfPart[];
  onChange: (chosen: AtlasPdfPart[]) => void;
  /** "Tick at least one part." after pressing Download PDF with none ticked. */
  problem: string | null;
}

/** The list with one part ticked or unticked, in the dialog's order. */
function toggled(chosen: AtlasPdfPart[], part: AtlasPdfPart): AtlasPdfPart[] {
  const isChosen = chosen.includes(part);
  return atlasPdfParts.filter((each) => (each === part ? !isChosen : chosen.includes(each)));
}

/**
 * Renders the parts.
 *
 * @returns the group, labelled "Parts"
 */
export function AtlasDownloadParts({ chosen, onChange, problem }: AtlasDownloadPartsProps) {
  const { t } = useAtlasTranslation();
  const problemId = `${atlasDownloadPartsId}-problem`;
  return (
    <fieldset
      id={atlasDownloadPartsId}
      tabIndex={-1}
      aria-describedby={problem === null ? undefined : problemId}
      className="m-0 flex min-w-0 flex-col gap-3 border-0 p-0"
    >
      <legend className="mb-2 type-label font-semibold text-ink-heading">
        {t('download.parts')}
      </legend>
      <div className="grid min-w-0 gap-x-6 gap-y-3 min-[600px]:grid-cols-2">
        {atlasPdfParts.map((part) => (
          <AtlasDownloadChoiceRow
            key={part}
            id={`atlas-download-part-${part}`}
            type="checkbox"
            label={t(`download.part.${part}`)}
            note={t(`download.partNote.${part}`)}
            isChosen={chosen.includes(part)}
            onChange={() => onChange(toggled(chosen, part))}
          />
        ))}
      </div>
      <FieldProblem id={problemId} isShown={problem !== null}>
        {problem}
      </FieldProblem>
    </fieldset>
  );
}

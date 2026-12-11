/**
 * CriteriaList: a competition's criteria, for reading (bundle CLASS-POINTS, part 2; story
 * S1-E8-15 criterion 5; drawn as board G03-Class in bundle BOOKS-8, user story 8.3; cards since
 * NEWLOOK-10, kit `.clcrit`).
 *
 * What it shows (boards G03 and G08): the criteria as white cards side by side, three to a row on
 * a wide screen (two on a tablet, one on a phone): the label in bold, the points as a big figure
 * with the word "points" beside it, the description, and, once "What each criterion needs" is
 * open, what the work must have (the learning outcomes) under a hairline. Under them "Total 25
 * points" in bold. Pupils can read every criterion and outcome from the start of the competition
 * (Robert, 13 Nov 2026, 19:20 UTC); the outcomes sit one press away, as board G03 draws them.
 * Who shows it: ClassCompetitionCard, which holds the open or closed state, and
 * CompetitionPreview. What it calls: nothing.
 */
import type { Criterion } from '../api/classCompetitions';
import { useClassCompetitionsTranslation } from '../registerClassCompetitionsTranslations';

/** What the list needs. */
export interface CriteriaListProps {
  /** The criteria, in the teacher's order. */
  criteria: Criterion[];
  /** True while "What each criterion needs" is open. */
  showOutcomes: boolean;
  /** The list's id, for the toggle's aria-controls. */
  id: string;
}

/**
 * One criterion, as a white card.
 *
 * @returns the list item
 */
function CriterionItem({
  criterion,
  showOutcomes,
}: {
  criterion: Criterion;
  showOutcomes: boolean;
}) {
  const { t } = useClassCompetitionsTranslation();
  return (
    <li className="flex min-w-0 flex-col gap-1 rounded-field bg-paper p-4 text-ink">
      <p className="m-0 type-label font-semibold break-words text-ink-heading">{criterion.label}</p>
      {/* The figure big and the word small, read together as "10 points". */}
      <p className="m-0 flex items-baseline gap-2 type-meta text-ink-muted">
        <span className="type-title text-ink-heading">{criterion.maxPoints}</span>{' '}
        {t('criteria.pointsWord', { count: criterion.maxPoints })}
      </p>
      <p className="m-0 type-body break-words text-ink">{criterion.description}</p>
      {showOutcomes && (
        <ul
          aria-label={t('criteria.outcomesLabel', { label: criterion.label })}
          className="m-0 mt-2 flex list-disc flex-col gap-1 border-t border-hairline pt-3 pl-6 type-meta text-ink"
        >
          {criterion.outcomes.map((outcome, outcomeIndex) => (
            <li key={outcomeIndex}>{outcome}</li>
          ))}
        </ul>
      )}
    </li>
  );
}

/**
 * Renders the criteria and the total.
 *
 * @param props - see CriteriaListProps
 * @returns the cards and the total
 */
export function CriteriaList({ criteria, showOutcomes, id }: CriteriaListProps) {
  const { t } = useClassCompetitionsTranslation();
  const total = criteria.reduce((sum, criterion) => sum + criterion.maxPoints, 0);
  return (
    <div className="flex flex-col gap-4">
      <ul
        id={id}
        aria-label={t('criteria.heading')}
        className="m-0 grid list-none grid-cols-1 gap-3 p-0 min-[600px]:grid-cols-2 min-[1024px]:grid-cols-3"
      >
        {criteria.map((criterion, index) => (
          <CriterionItem
            key={criterion.id ?? index}
            criterion={criterion}
            showOutcomes={showOutcomes}
          />
        ))}
      </ul>
      <p className="m-0 max-w-none type-label font-semibold">
        {t('criteria.total', { count: total })}
      </p>
    </div>
  );
}

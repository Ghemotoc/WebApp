/**
 * PlanCharacters: the Characters part of the sample plan (S1-E11-97): the cast as Story Atlas lists
 * it, and the first character's page with its parts under Story Atlas's own names.
 * Who shows it: TryAtlasPanel. What it calls: PlanPersonRow, parsePlanPeople and parsePlanSheet.
 */
import { useAtlasTranslation } from '@/features/atlas/registerAtlasTranslations';
import { cn } from '@/lib/utils';

import { parsePlanPeople, parsePlanSheet } from '../../../lib/planSample';

import { PlanPersonRow } from './PlanPersonRow';

/** What the part needs: the block's lines. */
interface PlanCharactersProps {
  cast: string;
  /** The line under the open character's name: "Protagonist · tells 10 chapters". */
  role: string;
  sheet: string;
}

/**
 * Renders the part.
 *
 * @returns the cast and the open character's page
 */
export function PlanCharacters({ cast, role, sheet }: PlanCharactersProps) {
  const { t } = useAtlasTranslation();
  const people = parsePlanPeople(cast);
  const [openPerson] = people;
  return (
    <div className="grid min-w-0 gap-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.4fr)] lg:gap-10">
      {/* Step 1: the cast; the open one has the planner's own mark. */}
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {people.map((person, place) => (
          <li
            key={person.name}
            className={cn(
              'flex items-center gap-3 rounded-field px-3 py-2',
              place === 0 && 'bg-hero ring-2 ring-chip-on ring-inset',
            )}
          >
            <PlanPersonRow person={person} place={place} />
          </li>
        ))}
      </ul>
      {/* Step 2: the open character's page. */}
      {openPerson !== undefined && (
        <div className="flex min-w-0 flex-col gap-5 px-3 pb-3 lg:px-0">
          <div className="flex items-center gap-3">
            <PlanPersonRow person={{ name: openPerson.name, words: role }} place={0} />
          </div>
          <dl className="m-0 grid gap-5 sm:grid-cols-2">
            {parsePlanSheet(sheet).map((line) => (
              <div key={line.part} className="flex min-w-0 flex-col gap-1">
                <dt className="type-label font-semibold text-ink-heading">
                  {t(`characters.fields.${line.part}`)}
                </dt>
                <dd className="m-0 type-body wrap-anywhere text-ink">{line.words}</dd>
              </div>
            ))}
          </dl>
        </div>
      )}
    </div>
  );
}

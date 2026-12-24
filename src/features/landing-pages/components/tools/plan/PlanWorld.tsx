/**
 * PlanWorld: the Story world part of the sample plan (S1-E11-97): the entries, and the first one
 * open, its text in the story font as the planner shows an entry (BibleEntryView), with the rules
 * to keep under it.
 * Who shows it: TryAtlasPanel. What it calls: planLines.
 */
import { cn } from '@/lib/utils';

import { planLines } from '../../../lib/planBlocks';

/** What the part needs: the block's lines and words. */
interface PlanWorldProps {
  names: string;
  entry: string;
  rulesLabel: string;
  rules: string;
}

/**
 * Renders the part.
 *
 * @returns the entries' names and the open entry
 */
export function PlanWorld({ names, entry, rulesLabel, rules }: PlanWorldProps) {
  const entryNames = planLines(names);
  return (
    <div className="grid min-w-0 gap-6 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.6fr)] lg:gap-10">
      {/* Step 1: the entries; the open one has the planner's own mark. */}
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {entryNames.map((name, place) => (
          <li
            key={name}
            className={cn(
              'flex min-h-11 items-center rounded-field px-3 py-2 type-label font-semibold wrap-anywhere text-ink-heading',
              place === 0 && 'bg-hero ring-2 ring-chip-on ring-inset',
            )}
          >
            {name}
          </li>
        ))}
      </ul>
      {/* Step 2: the open entry. data-story-text marks the story's own type for the look check. */}
      <div className="flex min-w-0 flex-col gap-4 px-3 pb-3 lg:px-0">
        <h4 className="m-0 type-heading text-ink-heading">{entryNames[0]}</h4>
        <p data-story-text="" className="m-0 font-story type-long text-ink">
          {entry}
        </p>
        <div className="flex flex-col gap-2">
          <h5 className="m-0 font-body type-label font-semibold text-ink-heading">{rulesLabel}</h5>
          <ul className="m-0 flex list-disc flex-col gap-2 pl-5 type-body text-ink">
            {planLines(rules).map((rule) => (
              <li key={rule}>{rule}</li>
            ))}
          </ul>
        </div>
      </div>
    </div>
  );
}

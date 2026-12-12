/**
 * InboxFilters: the four filter buttons over the Inbox list: Everything, Messages, Notes and
 * Requests, each with its number (NEWLOOK-9a; board E11: "Everything 9", "Messages 3").
 *
 * As the board draws them (kit .ixf): 36 px buttons 8 px apart, 12 px corners, the control edge,
 * Inter 600 13/18; the pressed one in the selected colour (Revolver by day, violet at night) with
 * aria-pressed, so the choice never rests on colour alone. Pressing one changes the address
 * (?show=notes), so a link or the Back button brings the same view back.
 * Who shows it: InboxListColumn. What it calls: the onChoose it is given.
 */
import { cn } from '@/lib/utils';

import { inboxFilters, type InboxCounts, type InboxFilter } from '../lib/inboxItems';
import { useInboxTranslation } from '../registerInboxTranslations';

/** What the buttons need. */
export interface InboxFiltersProps {
  chosen: InboxFilter;
  counts: InboxCounts;
  onChoose: (filter: InboxFilter) => void;
}

/**
 * Renders the group of four buttons.
 *
 * @returns the group
 */
export function InboxFilters({ chosen, counts, onChoose }: InboxFiltersProps) {
  const { t } = useInboxTranslation();
  return (
    <div role="group" aria-label={t('filters.label')} className="flex flex-wrap gap-2">
      {inboxFilters.map((filter) => {
        const isChosen = filter === chosen;
        return (
          <button
            key={filter}
            type="button"
            aria-pressed={isChosen}
            onClick={() => onChoose(filter)}
            className={cn(
              'inline-flex h-9 cursor-pointer items-center gap-1 rounded-field border px-4 type-meta font-semibold',
              isChosen
                ? 'border-chip-on bg-chip-on text-chip-on-text'
                : 'border-control-border bg-(--field) text-ink-heading',
            )}
          >
            {t(`filters.${filter}`)} <span>{counts[filter]}</span>
          </button>
        );
      })}
    </div>
  );
}

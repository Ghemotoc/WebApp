/**
 * FilterPanel: a staff list's one "Filter and sort" button and the one panel it opens (story
 * S1-E11-45: "one search field, one Filter and sort button (one panel)").
 *
 * The button is a disclosure (aria-expanded and aria-controls); it says how many filters are on,
 * so a closed panel never hides that the list is narrowed. The panel starts open when a filter in
 * it is on (a shared link, or Back from a record), closed otherwise.
 * Who shows it: a staff list page, under its search field. What it calls: nothing but the props.
 */
import { useId, useState, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';

/** What the panel needs. */
export interface FilterPanelProps {
  /** The button's words: "Filter and sort", or "Filter" on a list with nothing to sort by. */
  label: string;
  /** How many filters in the panel are on now. */
  activeCount: number;
  /** The filters (and sort) themselves. */
  children: ReactNode;
}

/**
 * Renders the button and, when open, the panel.
 *
 * @returns the disclosure
 */
export function FilterPanel({ label, activeCount, children }: FilterPanelProps) {
  const { t } = useTranslation('staff');
  const panelId = useId();
  const [isOpen, setIsOpen] = useState(activeCount > 0);
  return (
    <div className="flex flex-col gap-3">
      <div>
        <Button
          variant="secondary"
          aria-expanded={isOpen}
          aria-controls={panelId}
          onClick={() => setIsOpen(!isOpen)}
        >
          {activeCount > 0 ? t('list.filterOn', { label, count: activeCount }) : label}
        </Button>
      </div>
      <div
        id={panelId}
        hidden={!isOpen}
        className="flex flex-wrap items-center gap-3 rounded-card border border-border bg-surface p-4"
      >
        {children}
      </div>
    </div>
  );
}

/**
 * PlanTabs: the names of the Story Atlas's parts with how many things each holds, as tabs
 * (S1-E11-97; Anna's drawing of 23 Dec 2026): a column beside the open part from 1024 px, a line
 * that scrolls by swipe under it. The look is AtlasMapBlock's list of the same parts.
 *
 * The WAI-ARIA tabs pattern (WCAG 2.2, 4.1.2 and 2.1.1): one tab in the Tab order; the arrow keys,
 * Home and End move between tabs and open them. The shared Tabs component has no counts and no
 * column, so this one is its own.
 * S1-E11-94 also uses it for the languages of the Read page's classics: no counts, always a line,
 * and each name in its own language.
 * Who shows it: TryAtlasBlock and ClassicsLanguagesBlock. What it calls: nothing; the caller draws the panel.
 */
import { useRef, type KeyboardEvent } from 'react';

import { cn } from '@/lib/utils';

/** One tab: its name, how many things it holds, and the name's language when it isn't the page's. */
interface PlanTab {
  name: string;
  count?: string;
  lang?: string;
}

/** What the tabs need. */
interface PlanTabsProps {
  /** Names the row for screen readers. */
  label: string;
  /** Joins the ids of the tabs and the panel, so each tab names its panel. */
  idPrefix: string;
  areas: readonly PlanTab[];
  /** The open part's place, from 0. */
  open: number;
  onOpen: (place: number) => void;
  /** True keeps the tabs in a line on a wide screen too. */
  isAlwaysRow?: boolean;
}

/**
 * Where a key press moves the choice. Both pairs of arrows work, because the tabs are a column on
 * a wide screen and a line on a narrow one.
 *
 * @returns the new tab's place, or null for a key that moves nothing
 */
function nextPlace(key: string, open: number, count: number): number | null {
  if (key === 'ArrowRight' || key === 'ArrowDown') return (open + 1) % count;
  if (key === 'ArrowLeft' || key === 'ArrowUp') return (open - 1 + count) % count;
  if (key === 'Home') return 0;
  if (key === 'End') return count - 1;
  return null;
}

/** How many things the part holds, in small quiet figures; nothing for a tab without a count. */
function TabCount({ count, isOpen }: { count: string | undefined; isOpen: boolean }) {
  if (count === undefined) return null;
  return (
    <span className={cn('type-meta', isOpen ? 'text-chip-on-text' : 'text-ink-muted')}>
      {count}
    </span>
  );
}

/**
 * Renders the tabs.
 *
 * @returns the tab list; the open one is filled and in bold, never told by colour alone
 */
export function PlanTabs({
  label,
  idPrefix,
  areas,
  open,
  onOpen,
  isAlwaysRow = false,
}: PlanTabsProps) {
  const buttons = useRef<(HTMLButtonElement | null)[]>([]);

  /** Opens another tab and moves the focus onto it, which also scrolls it into sight. */
  function handleKeyDown(event: KeyboardEvent<HTMLButtonElement>) {
    const place = nextPlace(event.key, open, areas.length);
    if (place === null) return;
    event.preventDefault();
    onOpen(place);
    buttons.current[place]?.focus();
  }

  return (
    <div
      role="tablist"
      aria-label={label}
      className={cn(
        'flex min-w-0 gap-1 overflow-x-auto rounded-field p-1',
        !isAlwaysRow && 'lg:flex-col',
      )}
    >
      {areas.map((area, place) => {
        const isOpen = place === open;
        return (
          <button
            key={area.name}
            ref={(element) => {
              buttons.current[place] = element;
            }}
            type="button"
            role="tab"
            lang={area.lang}
            id={`${idPrefix}-tab-${String(place)}`}
            aria-selected={isOpen}
            aria-controls={`${idPrefix}-panel`}
            tabIndex={isOpen ? 0 : -1}
            onClick={() => onOpen(place)}
            onKeyDown={handleKeyDown}
            className={cn(
              'flex min-h-11 shrink-0 items-center justify-between gap-3 rounded-field px-3 type-label whitespace-nowrap',
              isOpen
                ? 'bg-chip-on font-semibold text-chip-on-text'
                : 'font-normal text-ink hover:bg-tint',
            )}
          >
            {area.name}
            <TabCount count={area.count} isOpen={isOpen} />
          </button>
        );
      })}
    </div>
  );
}

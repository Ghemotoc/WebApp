/**
 * SettingsAnchorMenu: the side menu of a settings page that links to its boxes (kit `.setnav`;
 * boards D07 and F07): 44 px rows, the box in view on the selected fill.
 *
 * The box in view is the first one crossing the band from 96 px to 40% down the window; it is
 * marked aria-current="location" and shows by fill and weight, not colour alone (WCAG 1.4.1).
 * Who uses it: NewSpacePage (NEWLOOK-9b). Story settings (D07) has its own copy in
 * StorySettingsSide. What it calls: IntersectionObserver.
 */
import { useEffect, useState } from 'react';

import { cn } from '@/lib/utils';

/** One box the menu links to. */
export interface SettingsAnchor {
  id: string;
  label: string;
}

/**
 * Follows which box is in view.
 *
 * @param anchors - the boxes, in page order
 * @returns the id of the box in view
 */
function useBoxInView(anchors: SettingsAnchor[]): string {
  const [current, setCurrent] = useState<string>(anchors[0]?.id ?? '');
  const ids = anchors.map((anchor) => anchor.id).join(' ');
  useEffect(() => {
    // Step 1: watch each box; the first one in the band is the one in view.
    const observer = new IntersectionObserver(
      (entries) => {
        const first = entries.find((entry) => entry.isIntersecting);
        if (first !== undefined) setCurrent(first.target.id);
      },
      { rootMargin: '-96px 0px -60% 0px' },
    );
    for (const id of ids.split(' ')) {
      const element = document.getElementById(id);
      if (element !== null) observer.observe(element);
    }
    return () => observer.disconnect();
  }, [ids]);
  return current;
}

/**
 * Renders the menu.
 *
 * @param props.label - the menu's name for screen readers ("Create a space")
 * @param props.anchors - the boxes, in page order
 * @returns the navigation landmark
 */
export function SettingsAnchorMenu({
  label,
  anchors,
}: {
  label: string;
  anchors: SettingsAnchor[];
}) {
  const current = useBoxInView(anchors);
  return (
    <nav aria-label={label}>
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {anchors.map((anchor) => {
          const isCurrent = anchor.id === current;
          return (
            <li key={anchor.id}>
              <a
                href={`#${anchor.id}`}
                aria-current={isCurrent ? 'location' : undefined}
                className={cn(
                  'flex min-h-11 items-center rounded-field px-4 type-label no-underline',
                  isCurrent
                    ? 'bg-chip-on font-semibold text-chip-on-text'
                    : 'font-normal text-ink hover:bg-tint',
                )}
              >
                {anchor.label}
              </a>
            </li>
          );
        })}
      </ul>
    </nav>
  );
}

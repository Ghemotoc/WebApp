/**
 * StaffMenuRail: the staff side menu folded to a 64 px rail of line icons (story S1-E11-41,
 * criterion 4; the staff canvas Menu and S09Rail boards).
 *
 * Who uses it: StaffSideMenu, on wide screens (1024 px and up) when the person folded the menu.
 * How it works: one icon button per group the person may open, each with an accessible name ("Safety,
 * 37 waiting") and a tooltip with the group's name on hover and keyboard focus. Pressing a group
 * unfolds the menu with that group open, so its links are one press away; the last button unfolds
 * the menu. The tooltip closes with Escape without moving the focus (WCAG 2.2, 1.4.13; DoD tooltip
 * pattern), and it never holds the only copy of the name: the button's accessible name does.
 * What it calls: StaffMenuIcon, StaffMenuCountPill.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { StaffMenuIcon, type StaffMenuIconName } from '@/components/icons/StaffMenuIcon';

import type { StaffMenuCounts } from '../api/staffMenuCounts';
import type { StaffMenuGroup } from '../staffAreas';

import { StaffMenuCountPill } from './StaffMenuGroup';

/** One button on the rail. */
interface RailButtonProps {
  icon: StaffMenuIconName;
  label: string;
  accessibleName: string;
  onPress: () => void;
  children?: React.ReactNode;
}

/**
 * A 48 px icon button with its tooltip.
 *
 * @returns the button
 */
function RailButton({ icon, label, accessibleName, onPress, children }: RailButtonProps) {
  // Escape hides the tooltip until the pointer or the focus leaves (WCAG 1.4.13: dismissible).
  const [isTooltipDismissed, setIsTooltipDismissed] = useState(false);
  return (
    <div className="group relative">
      <button
        type="button"
        aria-label={accessibleName}
        onClick={onPress}
        onKeyDown={(event) => {
          if (event.key === 'Escape') setIsTooltipDismissed(true);
        }}
        // Coming back with the pointer or the focus shows the tooltip again.
        onMouseEnter={() => setIsTooltipDismissed(false)}
        onBlur={() => setIsTooltipDismissed(false)}
        className="relative grid size-12 place-items-center rounded-field text-ink hover:bg-tint"
      >
        <StaffMenuIcon name={icon} />
        {children}
      </button>
      {/* The tooltip: the name beside the icon, on hover and on keyboard focus. Its left padding
          joins it to the button, so the pointer can move onto it without it closing. */}
      <span
        aria-hidden="true"
        hidden={isTooltipDismissed}
        className="absolute top-1/2 left-full z-30 hidden -translate-y-1/2 pl-2 group-hover:block group-has-[:focus-visible]:block"
      >
        <span className="block rounded-field border border-border bg-surface-solid px-3 py-1 type-meta whitespace-nowrap text-ink-heading">
          {label}
        </span>
      </span>
    </div>
  );
}

/** What the rail needs. */
interface StaffMenuRailProps {
  groups: StaffMenuGroup[];
  counts: StaffMenuCounts;
  onOpenGroup: (group: StaffMenuGroup) => void;
  onUnfold: () => void;
}

/**
 * Renders the rail.
 *
 * @param props.groups - the groups the person may open, in menu order
 * @param props.counts - each group's number
 * @param props.onOpenGroup - unfolds the menu with that group open
 * @param props.onUnfold - unfolds the menu
 * @returns the icons in a column, 64 px wide
 */
export function StaffMenuRail({ groups, counts, onOpenGroup, onUnfold }: StaffMenuRailProps) {
  const { t } = useTranslation('staff');
  return (
    <div className="flex w-16 flex-col items-center gap-2 py-2">
      {groups.map((group) => {
        const name = t(`menuGroups.${group}`);
        const waiting = counts[group];
        // "Safety, 37 waiting. A removal order is open": the number and the warning in words.
        const parts = [name];
        if (waiting !== undefined) parts.push(t('menu.waiting', { count: waiting.count }));
        if (waiting?.isWarning === true) parts.push(t('menu.removalOrderOpen'));
        return (
          <RailButton
            key={group}
            icon={group}
            label={name}
            accessibleName={parts.join(', ')}
            onPress={() => onOpenGroup(group)}
          >
            {waiting !== undefined && (
              <span aria-hidden="true" className="absolute -top-1 -right-2">
                <StaffMenuCountPill waiting={waiting} />
              </span>
            )}
          </RailButton>
        );
      })}
      <div className="mt-4 border-t border-border pt-2">
        <RailButton
          icon="unfold"
          label={t('menu.unfold')}
          accessibleName={t('menu.unfold')}
          onPress={onUnfold}
        />
      </div>
    </div>
  );
}

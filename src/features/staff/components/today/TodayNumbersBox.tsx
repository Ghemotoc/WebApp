/**
 * TodayNumbersBox: the folding "Numbers" box on the Today page (story S1-E11-44, criterion 4).
 *
 * Who shows it: StaffHomePage. What it shows: StaffDashboardTiles (staff_dashboard()'s counts for
 * the areas the person may open), closed by default; whether it is open is remembered on this
 * device (lib/todayNumbersMemory.ts). A native details element, so it opens with Enter or Space
 * and screen readers say whether it is expanded.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { useSession } from '@/features/auth/hooks/useSession';

import { readNumbersOpen, writeNumbersOpen } from '../../lib/todayNumbersMemory';
import { StaffDashboardTiles } from '../StaffDashboardTiles';

/**
 * Renders the box.
 *
 * @returns the folding Numbers box
 */
export function TodayNumbersBox() {
  const { t } = useTranslation('staff');
  const { userId } = useSession();
  // Step 1: start as the person left it on this device (closed the first time).
  const [isOpen, setIsOpen] = useState(() => userId !== null && readNumbersOpen(userId));

  /** Step 2: remember each open or close the person makes. */
  function rememberToggle(event: React.SyntheticEvent<HTMLDetailsElement>) {
    const nowOpen = event.currentTarget.open;
    setIsOpen(nowOpen);
    if (userId !== null) writeNumbersOpen(userId, nowOpen);
  }

  return (
    <details
      open={isOpen}
      onToggle={rememberToggle}
      className="rounded-card border border-border bg-surface p-4"
    >
      <summary className="min-h-11 cursor-pointer content-center type-subheading text-ink-heading">
        {t('today.numbers')}
      </summary>
      {/* Step 3: the tiles only load once the box is open, so a closed box costs no read. */}
      {isOpen && (
        <div className="pt-4">
          <StaffDashboardTiles showHeading={false} />
        </div>
      )}
    </details>
  );
}

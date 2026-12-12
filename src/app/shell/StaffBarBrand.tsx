/**
 * StaffBarBrand: the emblem, the wordmark and the "Staff" tag at the start of the staff top bar
 * (board S01-StaffToday, NEWLOOK-14).
 *
 * Who uses it: StaffBar.
 * What it calls: BrandMark (LOGO-1: the logo on every platform) and the common locale's
 * staff.pill.
 */
import { useTranslation } from 'react-i18next';

import { BrandMark } from '@/features/branding/components/BrandMark';

/**
 * Renders the logo and the Staff tag.
 *
 * @returns the brand group
 */
export function StaffBarBrand() {
  const { t } = useTranslation();
  return (
    <span className="inline-flex min-h-11 items-center gap-3">
      {/* The emblem and the name, as in the public top bar. */}
      <span className="inline-flex type-subheading text-ink-heading">
        <BrandMark />
      </span>
      {/* The Staff tag: the strip's colour (Revolver by day, violet at night) on a 6 px rounded
          rectangle, so staff always know they are in the admin site (S01). */}
      <span className="inline-flex h-6 items-center rounded-cover bg-(--staff-strip) px-2 type-meta font-semibold text-(--on-staff-strip)">
        {t('staff.pill')}
      </span>
    </span>
  );
}

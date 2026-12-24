/**
 * WritingDaysSection: Staff › Hub › Writing days and milestones (NEWLOOK-3c; Robert, 5 Dec 2026,
 * 17:03 UTC: every community feature the boards show is staff-arrangeable). Four switches: the
 * writing days (Home's This week and the Writers' hub's Writing days box with the writing month),
 * Milestones this month, the reading goal (Home's This week and the Library, boards A01, C01) and
 * the tips for new members (board A16). The members' own numbers stay private: staff see no one's days.
 * Each row shows its switch's name and Shown or Hidden (SwitchRow, S1-E11-106).
 * Who shows it: StaffHubPage. What it calls: SwitchRow, useFeatureFlags (what is on now) and
 * useSetWritingFeatureShown (admin_set_writing_feature_shown(), logged with before and after).
 */
import { Notice } from '@/components/ui/Notice';
import { SwitchRow } from '@/components/ui/SwitchRow';
import { useFeatureFlags } from '@/features/flags/hooks/useFeatureFlags';

import { hubStaffFailureOf } from '../../api/hubStaffErrors';
import type { WritingFeature } from '../../api/writingDays';
import { useSetWritingFeatureShown } from '../../hooks/useWritingDays';
import { useHubTranslation } from '../../registerHubTranslations';

/** The switches, in the order the pages show them. */
const writingFeatures: WritingFeature[] = [
  'writing_days',
  'writing_milestones',
  'reading_goal',
  'member_tips',
];

/**
 * Renders the section.
 *
 * @returns the section
 */
export function WritingDaysSection() {
  const { t } = useHubTranslation();
  const { isOn } = useFeatureFlags();
  const change = useSetWritingFeatureShown();
  const failure = hubStaffFailureOf(change.error);
  return (
    <section aria-labelledby="staff-hub-writing-days" className="flex max-w-[720px] flex-col gap-4">
      <h2 id="staff-hub-writing-days" className="m-0 type-heading text-ink-heading">
        {t('hubStaff.writingDays.heading')}
      </h2>
      <p className="m-0 text-ink-muted">{t('hubStaff.writingDays.intro')}</p>
      <div className="flex flex-col divide-y divide-hairline">
        {writingFeatures.map((feature) => {
          const isShown = isOn(feature, true);
          return (
            <SwitchRow
              key={feature}
              label={t(`hubStaff.writingDays.switches.${feature}`)}
              stateWord={
                isShown ? t('hubStaff.writingDays.shown') : t('hubStaff.writingDays.hidden')
              }
              isOn={isShown}
              isDisabled={change.isPending}
              onToggle={() => change.mutate({ feature, turnOn: !isShown })}
            />
          );
        })}
      </div>
      <div aria-live="polite">
        {failure !== null && <Notice tone="error">{t(`hubStaff.failures.${failure}`)}</Notice>}
      </div>
    </section>
  );
}

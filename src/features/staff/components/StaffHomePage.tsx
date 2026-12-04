/**
 * StaffHomePage: /staff, the Today page (story S1-E11-44, STAFF-2; it replaces the DASH-1 front
 * page of area cards and tiles, staff redesign approved by Robert, 27 Nov 2026).
 *
 * Who shows it: the router, inside StaffLayout. What it shows, top to bottom: the title "Today";
 * for staff on the on-call rota, the newest shift note and the Shift note box (ShiftNoteBox,
 * S1-E11-50); any open removal order with its time left; the Needs you list of waiting items from the areas
 * the person can act on (StaffTodayList → staff_today()); the Numbers box, closed by default and
 * remembered (TodayNumbersBox → staff_dashboard()); and, for owners and anyone named in
 * picture_open_alert_handles, who opened uploaded pictures this week, in a closed folding box
 * (ADMIN-2e2a). The side menu lists every area, so the page has no area cards. An ended 12-hour
 * staff session never reaches this page: StaffLayout shows "Staff session ended" instead.
 */
import { useTranslation } from 'react-i18next';

import { PageContainer } from '@/components/ui/PageContainer';

import { PictureOpeningsPanel } from './PictureOpeningsPanel';
import { ShiftNoteBox } from './today/ShiftNoteBox';
import { StaffTodayList } from './today/StaffTodayList';
import { TodayNumbersBox } from './today/TodayNumbersBox';

/**
 * Renders the page.
 *
 * @returns the Today page
 */
export function StaffHomePage() {
  const { t } = useTranslation('staff');

  return (
    <PageContainer className="flex max-w-[960px] flex-col gap-6 pt-8 pb-8 lg:pt-6">
      <title>{t('today.documentTitle')}</title>
      <h1 className="m-0 type-title text-ink-heading">{t('today.heading')}</h1>
      {/* The hand-over from the last person on call comes first (S1-E11-50). */}
      <ShiftNoteBox />
      <StaffTodayList />
      <TodayNumbersBox />
      <PictureOpeningsPanel />
    </PageContainer>
  );
}

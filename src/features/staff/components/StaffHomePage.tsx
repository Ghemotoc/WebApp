/**
 * StaffHomePage: /staff, the Today page (story S1-E11-44, STAFF-2; it replaces the DASH-1 front
 * page of area cards and tiles, staff redesign approved by Robert, 27 Nov 2026).
 *
 * Who shows it: the router, inside StaffLayout. Drawn as board S01 (NEWLOOK-14). What it shows,
 * top to bottom: the title "Today" with the date and how many things wait (TodaySummaryLine);
 * how many safeguarding cases wait for someone else (SafeguardingWaitingLine, S1-E10-20);
 * for picture reviewers, suspected abuse images whose file is not deleted yet (UndeletedAbuseFiles,
 * S1-E10-28); for safeguarding staff, reversed decisions about such images that wait for a second
 * person or for the police to be told (OpenReversals, S1-E10-29), and how many old link pictures
 * are not deleted yet (WaitingLinkPictures, S1-E10-45);
 * any open removal order with its time left; the Needs you list of waiting items from the areas
 * the person can act on (StaffTodayList → staff_today()); the Numbers box, closed by default and
 * remembered (TodayNumbersBox → staff_dashboard()); and, for owners and anyone named in
 * picture_open_alert_handles, who opened uploaded pictures this week, in a closed folding box
 * (ADMIN-2e2a). The side menu lists every area, so the page has no area cards. An ended 12-hour
 * staff session never reaches this page: StaffLayout shows "Staff session ended" instead.
 */
import { useTranslation } from 'react-i18next';

import { PageContainer } from '@/components/ui/PageContainer';
import { OpenReversals } from '@/features/moderation/components/OpenReversals';
import { UndeletedAbuseFiles } from '@/features/moderation/components/UndeletedAbuseFiles';
import { WaitingLinkPictures } from '@/features/moderation/components/WaitingLinkPictures';

import { PictureOpeningsPanel } from './PictureOpeningsPanel';
import { SafeguardingWaitingLine } from './today/SafeguardingWaitingLine';
import { StaffTodayList } from './today/StaffTodayList';
import { TodayNumbersBox } from './today/TodayNumbersBox';
import { TodaySummaryLine } from './today/TodaySummaryLine';

/**
 * Renders the page.
 *
 * @returns the Today page
 */
export function StaffHomePage() {
  const { t } = useTranslation('staff');

  return (
    <PageContainer className="flex max-w-[1120px] flex-col gap-6 pt-8 pb-18">
      <title>{t('today.documentTitle')}</title>
      {/* The title and the line under it: the date and how many things wait (board S01). */}
      <header className="flex flex-col gap-2">
        <h1 className="m-0 type-title text-ink-heading">{t('today.heading')}</h1>
        <TodaySummaryLine />
      </header>
      <SafeguardingWaitingLine />
      <UndeletedAbuseFiles caseId={null} />
      <WaitingLinkPictures />
      <OpenReversals />
      <StaffTodayList />
      <TodayNumbersBox />
      <PictureOpeningsPanel />
    </PageContainer>
  );
}

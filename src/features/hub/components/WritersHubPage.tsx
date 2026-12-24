/**
 * WritersHubPage: the Writers' hub at /hub (user story 1.3; since NEWLOOK-3c board A03 of the
 * website new look, approved by Robert on 4 Dec 2026, 19:39 UTC; until 25 Nov 2026 /hub was also
 * the signed-in Home, which now lives at /, MemberHomePage).
 *
 * The same two columns as Home (board A01): the main column and a 400 px side column from
 * 1200 px, 48 px apart; one column below, the side cards after the main ones.
 * Main column, top to bottom: the small line with the day and the 48 px title (the page's one
 * h1); the prompt of the week as the sky block, with Write from this prompt as the page's one
 * main button (GAPS-12c); the campaign prompt in a smaller box while one runs (S1-E11-104);
 * Prompt picks, the three stories staff picked from a recent prompt
 * (the board's "Last Sunday's shelf", NEWLOOK-3c); Contests, the leading one in a box and the others as a list; a wide
 * banner below 1200 px (slot hub_wide); the seven-day learning path (GAPS-12g); the writing
 * guides as four cards; the live sessions (GAPS-12h); the calls for submissions (GAPS-12d).
 * Side column ("Writing tools"): the yellow Writing card (as on Home), Writing days with the
 * writing month (NEWLOOK-3c), this week's numbers (GAPS-12b), Milestones this month (NEWLOOK-3c;
 * they replace the month's badges of GAPS-12f, which board A03 no longer draws), the writer of
 * the week (GAPS-12e), the tools and the side box from 1200 px (slot hub_side). A member sees one
 * of the two adverts, never both, because side boxes are not drawn under 1200 px.
 * Signed out, it says to log in, as Notifications does.
 * Who shows it: the router, at /hub. What it calls: the Hub* sections below, HomeWritingCard,
 * PageAdSlot and useSession.
 */
import { Link } from 'react-router';

import { PageContainer } from '@/components/ui/PageContainer';
import { brand } from '@/config/brand';
import { PageAdSlot } from '@/features/ads/components/PageAdSlot';
import { useSession } from '@/features/auth/hooks/useSession';

import { formatHubDay } from '../lib/hubDates';
import { useHubTranslation } from '../registerHubTranslations';

import { HomeWritingCard } from './HomeWritingCard';
import { HubCalls } from './HubCalls';
import { HubCampaignPrompt } from './HubCampaignPrompt';
import { HubContests } from './HubContests';
import { HubGuideRows } from './HubGuideRows';
import { HubMilestones } from './HubMilestones';
import { HubPath } from './HubPath';
import { HubPrompt } from './HubPrompt';
import { HubPromptPicks } from './HubPromptPicks';
import { HubSessions } from './HubSessions';
import { HubSpotlight } from './HubSpotlight';
import { HubTools } from './HubTools';
import { HubWeek } from './HubWeek';
import { HubWritingDays } from './HubWritingDays';

/**
 * The top of the page: the place and the day in small capitals, then the title.
 *
 * @param props.now - today, passed in so tests can fix the date
 * @returns the header
 */
function HubHeader({ now }: { now: Date }) {
  const { t, i18n } = useHubTranslation();
  return (
    <header className="flex flex-col gap-2">
      <p className="eyebrow m-0">
        {t('hub.writersHub.place')} · {formatHubDay(now, i18n.language)}
      </p>
      <h1 id="hub-heading" className="m-0 type-title break-words lg:type-display">
        {t('hub.writersHub.titleFirst')} {t('hub.writersHub.titleSecond')}
      </h1>
    </header>
  );
}

/**
 * The main column: the prompts, contests, the path, guides, sessions and calls.
 *
 * @param props.now - the page's one "now"
 * @returns the column
 */
function MainColumn({ now }: { now: Date }) {
  return (
    <div className="flex min-w-0 flex-col gap-10">
      <HubHeader now={now} />
      <HubPrompt now={now} />
      <HubCampaignPrompt />
      <HubPromptPicks />
      <HubContests now={now} />
      {/* Board A03: below 1200 px the advert is a banner here instead of the side box
          (slot hub_wide; staff turn it off or book it in Sponsors › Placements). */}
      <PageAdSlot pageKey="hub" position={2} className="w-full min-[1200px]:hidden" />
      <HubPath />
      <HubGuideRows />
      <HubSessions />
      <HubCalls now={now} />
    </div>
  );
}

/**
 * The side column: writing, the numbers, the writer of the week, the tools and one advert.
 *
 * @returns the column
 */
function SideColumn() {
  const { t } = useHubTranslation();
  return (
    <aside aria-label={t('hub.writersHub.sideLabel')} className="flex min-w-0 flex-col gap-5">
      <HomeWritingCard />
      <HubWritingDays />
      <HubWeek />
      <HubMilestones />
      <HubSpotlight />
      <HubTools />
      {/* Board A03: the hub's side box (slot hub_side), hidden under 1200 px like every side box. */}
      <PageAdSlot pageKey="hub" position={1} isSpaceReserved={false} />
    </aside>
  );
}

/**
 * The hub for someone signed in.
 *
 * @returns the two columns
 */
function HubBody() {
  // One "now" for the whole page, so the day and the days left always agree.
  const now = new Date();
  return (
    <div className="grid gap-12 pt-8 pb-16 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <MainColumn now={now} />
      <SideColumn />
    </div>
  );
}

/**
 * Renders the page: the hub when signed in, a log-in line when not.
 *
 * @returns the page
 */
export function WritersHubPage() {
  const { t } = useHubTranslation();
  const { userId, isKnown } = useSession();
  return (
    <PageContainer>
      <title>{t('hub.documentTitle', { productName: brand.productName })}</title>
      {isKnown && userId === null && (
        <div className="flex flex-col gap-3 pt-12 pb-16">
          <h1 className="m-0 type-display">{t('hub.heading')}</h1>
          <p className="m-0 text-ink-muted">
            {t('hub.signedOut')}{' '}
            <Link to="/sign-in" className="text-link underline">
              {t('hub.logIn')}
            </Link>
          </p>
        </div>
      )}
      {userId !== null && <HubBody />}
    </PageContainer>
  );
}

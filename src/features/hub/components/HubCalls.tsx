/**
 * HubCalls: "Calls for submissions" on the Writers' hub (bundle G9 WRITING, GAPS-12d; since user
 * story 1.3 drawn as plain rows, board A03-WritersHub).
 *
 * Magazines and anthologies looking for writers, kept by staff. Each row: the call's title,
 * opening the organiser's page in a new tab, then "Paid" in bold when the call pays, its details
 * and the days left. Nothing here is an advert (story 1.3). Under the list, also while it is
 * empty, a link opens our own page on where to post (S1-E20-22).
 * Who shows it: WritersHubPage. What it calls: useHubCalls, hubDates and HubRows.
 */
import { Link } from 'react-router';

import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';
import { buttonClassName } from '@/components/ui/buttonStyles';
import type { MetaFact } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';

import type { SubmissionCall } from '../api/hubCalls';
import { useHubCalls } from '../hooks/useHubCalls';
import { daysUntilClose } from '../lib/hubDates';
import { useHubTranslation } from '../registerHubTranslations';

import { HubRows, type HubRow } from './HubRows';
import { HubEmptySection } from './HubEmptySection';

type Translate = ReturnType<typeof useHubTranslation>['t'];

/**
 * A call's facts: Paid first (as a state, in bold), its details, then the days left.
 *
 * @returns the facts
 */
function callFacts(call: SubmissionCall, now: Date, t: Translate, isRomanian: boolean) {
  const facts: MetaFact[] = [];
  if (call.isPaid) facts.push({ text: t('hub.calls.paid'), kind: 'state' });
  facts.push({ text: isRomanian ? call.detailsRo : call.detailsEn });
  const daysLeft = daysUntilClose(call.closesOn, now);
  facts.push({
    text:
      daysLeft === 0 ? t('hub.calls.closesToday') : t('hub.calls.closesIn', { count: daysLeft }),
  });
  return facts;
}

/**
 * The calls, or a quiet line while none is open.
 *
 * @param props.now - today, for the days left
 * @returns the section, or the empty section when there are no calls
 */
function CallList({ now }: { now: Date }) {
  const { t, i18n } = useHubTranslation();
  const { calls, loadFailed } = useHubCalls();
  if (loadFailed) return <Notice tone="error">{t('hub.calls.loadFailed')}</Notice>;
  // HUBMATCH-5: no call open; the section keeps its intro, then one quiet line.
  if (calls.length === 0) {
    return (
      <HubEmptySection
        headingId="hub-calls"
        heading={t('hub.calls.eyebrow')}
        intro={t('hub.calls.intro')}
        line={t('hub.calls.empty')}
      />
    );
  }
  const isRomanian = i18n.language === 'ro';
  const rows: HubRow[] = calls.map((call) => {
    const title = isRomanian ? call.titleRo : call.titleEn;
    return {
      key: call.id,
      title,
      href: call.linkUrl,
      outsideLabel: t('hub.calls.openLabel', { title }),
      facts: callFacts(call, now, t, isRomanian),
    };
  });
  return (
    <HubRows
      headingId="hub-calls"
      heading={t('hub.calls.eyebrow')}
      intro={t('hub.calls.intro')}
      rows={rows}
      footer={<p className="m-0 mt-2 type-meta text-ink-muted">{t('hub.calls.outsideNote')}</p>}
    />
  );
}

/**
 * Renders the calls with the link to the page on where to post under them.
 *
 * @param props.now - today, for the days left
 * @returns the calls and the link
 */
export function HubCalls({ now }: { now: Date }) {
  const { t } = usePromptLinksTranslation();
  return (
    <div className="flex flex-col items-start gap-2">
      <div className="w-full">
        <CallList now={now} />
      </div>
      <Link to="/c/where-to-post-your-writing" className={buttonClassName({ variant: 'text' })}>
        {t('whereToPost')}
      </Link>
    </div>
  );
}

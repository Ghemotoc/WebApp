/**
 * ModerationQueuePage: /staff/moderation, the report queue (story S1-E10-03a; architecture 1.8.4,
 * screen 8.2; the tiers decided 23 Oct 2026, Q5).
 *
 * Board (Moderation): "Report queue", the intro, the four tier cards, the filters and the list,
 * most urgent first. S1-E10-03b added the reason and claimed filters, the search and who claimed
 * each case; the picture and the claim itself are on the case page (S1-E10-05, S1-E10-03b).
 * Plain components, no doodles (staff screens).
 * Who shows it: the router, inside StaffLayout. The database refuses anyone outside moderation
 * staff (admin_moderation_queue()), and the page says so; a safeguarding case is left out for
 * staff without the permission (Q6), by the same function.
 * What it calls: useModerationQueue and useOpenCases → api/moderationQueue.ts. Since S1-E11-46 the
 * queue keys work here (staff hooks useQueueKeys and useQueueKeysSetting, QueueKeysDialog): J and
 * K move through the cases, Enter opens one, C claims it with "Claimed. Undo" (useQueueClaim), N
 * jumps to the next unclaimed case by deadline and ? lists the keys. Until the queue moves onto
 * the side panel (S1-E11-55a), Enter opens the case's own page. Since S1-E11-54 the view tabs
 * (Open, Claimed by me, then the person's own saved views; staff SavedViewTabs) sit above the
 * filters. WaitingCopies lists banned people's data copies that wait for a check (S1-E13-13).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';
import { Button } from '@/components/ui/Button';
import { PageContainer } from '@/components/ui/PageContainer';
import { WaitingCopies } from '@/features/data-requests/components/staff/WaitingCopies';
import { useOpenRecord } from '@/features/staff/hooks/useOpenRecord';
import { QueueKeysDialog } from '@/features/staff/components/list/QueueKeysDialog';
import { useQueueKeys } from '@/features/staff/hooks/useQueueKeys';
import { SavedViewTabs } from '@/features/staff/components/list/SavedViewTabs';
import { useQueueKeysSetting } from '@/features/staff/hooks/useQueueKeysSetting';

import { useModerationQueue, useOpenCases } from '../hooks/useModerationQueue';
import { nextUnclaimedCaseId, queueCaseListId, useQueueClaim } from '../hooks/useQueueClaim';
import { queueFiltersFromView, queueFiltersToView, sharedQueueViews } from '../lib/queueViews';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { CaseList } from './CaseList';
import { QueueCasePanel } from './QueueCasePanel';
import { DecisionEmailsPanel } from './DecisionEmailsPanel';
import { PublicNoticesPanel } from './PublicNoticesPanel';
import { QueueFilters } from './QueueFilters';
import { TierSummary } from './TierSummary';

/**
 * The queue keys and their dialog, with the button that opens it (WCAG 2.1.4: the keys can be
 * turned off there, and the dialog can be found without knowing a key).
 *
 * @param props.cases - the cases on screen
 * @returns the button, the dialog and any claim failure
 */
function QueueKeys({ cases }: { cases: ReturnType<typeof useModerationQueue>['cases'] }) {
  const { t } = useTranslation('staff');
  const { t: tModeration } = useTranslation('moderation');
  const [isDialogOpen, setIsDialogOpen] = useState(false);
  const setting = useQueueKeysSetting();
  const queueClaim = useQueueClaim(cases);
  // Step 1: the keys listen while they are on; inside the open dialog useQueueKeys ignores them.
  useQueueKeys({
    listId: queueCaseListId,
    isOn: setting.isOn,
    onClaim: queueClaim.claim,
    nextUnclaimedId: () => nextUnclaimedCaseId(cases),
    onHelp: () => setIsDialogOpen(true),
  });
  return (
    <div className="flex flex-col gap-3">
      <div>
        <Button variant="secondary" onClick={() => setIsDialogOpen(true)}>
          {t('list.keys.button')}
        </Button>
      </div>
      {/* Step 2: a claim the database refused, in plain words. */}
      {queueClaim.failure === 'refused' && (
        <Notice tone="error">{tModeration('claims.refused')}</Notice>
      )}
      {queueClaim.failure !== null && queueClaim.failure !== 'refused' && (
        <Notice tone="error">{tModeration(`failures.${queueClaim.failure}`)}</Notice>
      )}
      <QueueKeysDialog isOpen={isDialogOpen} onClose={() => setIsDialogOpen(false)} />
    </div>
  );
}

/**
 * The view tabs above the filters (S1-E11-54): Open and Claimed by me for everyone, then the
 * person's own saved views.
 *
 * @returns the views row
 */
function QueueViews({ queue }: { queue: ReturnType<typeof useModerationQueue> }) {
  const { t } = useTranslation('staff');
  const shared = sharedQueueViews({
    open: t('list.views.open'),
    claimedByMe: t('list.views.claimedByMe'),
  });
  return (
    <SavedViewTabs
      list="queue"
      sharedViews={shared}
      current={queueFiltersToView(queue.filters)}
      onApply={(filters) => queue.setFilters(queueFiltersFromView(filters))}
    />
  );
}

/**
 * What goes under the heading: a refusal, an error, or the summary, filters and list.
 *
 * @param props.queue - useModerationQueue's result
 * @returns the page's body
 */
function QueueBody({ queue }: { queue: ReturnType<typeof useModerationQueue> }) {
  const { t } = useTranslation('moderation');
  const openCases = useOpenCases();
  const opening = useOpenRecord();
  // The case in the side panel, if it is in the list; a stale ID in the address shows no panel.
  const openCase = queue.cases.find((theCase) => theCase.id === opening.openId) ?? null;
  if (queue.loadFailure === 'not_allowed') {
    return <p className="m-0 text-ink-muted">{t('queue.notAllowed')}</p>;
  }
  if (queue.loadFailure !== null) {
    return <Notice tone="error">{t(`failures.${queue.loadFailure}`)}</Notice>;
  }
  return (
    <>
      <TierSummary openCases={openCases} />
      <PublicNoticesPanel />
      <DecisionEmailsPanel />
      <WaitingCopies />
      <QueueViews queue={queue} />
      <QueueFilters filters={queue.filters} onChange={queue.setFilters} />
      <QueueKeys cases={queue.cases} />
      {/* Board S02: the table, with the open case's panel beside it from 1280 px. */}
      <div className="flex flex-col gap-6 xl:flex-row xl:items-start">
        <div className="min-w-0 flex-1">
          <CaseList
            cases={queue.cases}
            isLoading={queue.isLoading}
            openId={opening.openId}
            onOpen={opening.openRecord}
          />
        </div>
        {openCase !== null && <QueueCasePanel theCase={openCase} onClose={opening.closeRecord} />}
      </div>
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the Report queue screen
 */
export function ModerationQueuePage() {
  const { i18n } = useTranslation();
  registerModerationTranslations(i18n);
  const { t } = useTranslation('moderation');
  const queue = useModerationQueue();
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-6">
      <title>{t('queue.documentTitle')}</title>
      <div className="flex max-w-[720px] flex-col gap-2">
        <h1 className="m-0 font-heading type-title font-bold text-ink-heading">
          {t('queue.heading')}
        </h1>
        <p className="m-0 text-ink-muted">{t('queue.intro')}</p>
      </div>
      <QueueBody queue={queue} />
    </PageContainer>
  );
}

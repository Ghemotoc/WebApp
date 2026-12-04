/**
 * OnCallRotaPage: /staff/on-call, who is on call for removal orders now, the shifts ahead, the
 * gaps when nobody is, and (owners and admins) adding and removing shifts (story S1-E10-09;
 * Regulation (EU) 2021/784 art. 3(3); the founding team rotates on call, decided 16 Oct 2026,
 * late evening).
 *
 * The person on call when an order arrives is alerted first; if nobody acknowledges within
 * on_call_escalation_minutes (15), every staff member with the on-call permission is alerted.
 * With nobody on call, it goes to all of them at once. The phone alert itself is still a stub
 * that only logs (docs/mocks.md). Plain staff components, no doodles.
 * Who shows it: the router, inside StaffLayout; the menu shows it to roles with the on_call_rota
 * area. What it calls: useOnCallRota, and the staff settings pattern (SettingsGroup and
 * SettingsHistoryLink, S1-E11-49) for its three groups and its History link.
 */
import { useTranslation } from 'react-i18next';

import { Eyebrow } from '@/components/ui/Eyebrow';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';

import {
  SettingsGroup,
  SettingsHistoryLink,
} from '@/features/staff/components/settings/SettingsGroup';

import type { OnCallRota } from '../api/removalOrders';
import { useOnCallRota } from '../hooks/useOnCallRota';

import { registerModerationTranslations } from '../registerModerationTranslations';

import { AddShiftForm } from './AddShiftForm';
import { OnCallGapList, OnCallShiftList } from './OnCallShiftList';

/** What useOnCallRota gives the page. */
type OnCallRotaState = ReturnType<typeof useOnCallRota>;

/**
 * The one-line summary of the Shifts group while it is folded: who is on call now and how many
 * shifts are ahead.
 *
 * @returns the summary
 */
function useShiftsSummary(rotaData: OnCallRota): string {
  const { t } = useTranslation('moderation');
  const now =
    rotaData.onCallNowHandle === null
      ? t('onCall.summaryNobody')
      : t('onCall.onCallNow', { handle: rotaData.onCallNowHandle });
  return `${now} ${t('onCall.summaryShifts', { count: rotaData.shifts.length })}`;
}

/**
 * The rota on the staff settings pattern (S1-E11-49): the shifts, the gaps and Add a shift, each
 * a folding group with a summary.
 *
 * @returns the three groups
 */
function RotaGroups({ rotaData, rota }: { rotaData: OnCallRota; rota: OnCallRotaState }) {
  const { t } = useTranslation('moderation');
  const shiftsSummary = useShiftsSummary(rotaData);
  return (
    <div className="flex flex-col gap-6">
      <SettingsGroup title={t('onCall.shiftsHeading')} summary={shiftsSummary}>
        <OnCallShiftList rotaData={rotaData} rota={rota} />
      </SettingsGroup>
      <SettingsGroup
        title={t('onCall.gapsHeading')}
        summary={t('onCall.summaryGaps', { count: rotaData.gaps.length })}
      >
        <OnCallGapList rotaData={rotaData} />
      </SettingsGroup>
      {rotaData.canEdit && (
        <SettingsGroup title={t('onCall.addHeading')} summary={t('onCall.summaryAdd')}>
          <AddShiftForm rotaData={rotaData} rota={rota} />
        </SettingsGroup>
      )}
    </div>
  );
}

/**
 * The rota once it has loaded, or why it hasn't.
 *
 * @returns who is on call now and the groups, or a message
 */
function RotaBody({ rota }: { rota: OnCallRotaState }) {
  const { t } = useTranslation('moderation');
  if (rota.loadFailure === 'not_allowed')
    return <p className="m-0 text-ink-muted">{t('onCall.notAllowed')}</p>;
  if (rota.loadFailure !== null)
    return <Notice tone="error">{t(`failures.${rota.loadFailure}`)}</Notice>;
  if (rota.rota === null) return <p className="m-0 text-ink-muted">{t('onCall.loading')}</p>;
  const rotaData = rota.rota;
  return (
    <>
      <Notice tone={rotaData.onCallNowHandle === null ? 'error' : 'info'}>
        {rotaData.onCallNowHandle === null
          ? t('onCall.nobodyNow')
          : t('onCall.onCallNow', { handle: rotaData.onCallNowHandle })}
      </Notice>
      <RotaGroups rotaData={rotaData} rota={rota} />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the On call screen
 */
export function OnCallRotaPage() {
  const { i18n } = useTranslation();
  registerModerationTranslations(i18n);
  const { t } = useTranslation('moderation');
  const rota = useOnCallRota();
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-6">
      <title>{t('onCall.documentTitle')}</title>
      <div className="flex max-w-[720px] flex-col gap-2">
        <Eyebrow>{t('onCall.eyebrow')}</Eyebrow>
        <h1 className="m-0 font-heading type-title font-bold text-ink-heading">
          {t('onCall.heading')}
        </h1>
        <p className="m-0 text-ink-muted">{t('onCall.intro')}</p>
        {/* Every rota change asks for a reason and is kept in History (S1-E11-49 criterion 4). */}
        <SettingsHistoryLink actionPrefix="on_call.">{t('onCall.historyLink')}</SettingsHistoryLink>
      </div>
      <RotaBody rota={rota} />
    </PageContainer>
  );
}

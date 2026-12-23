/**
 * StaffDataRequestPage: /staff/data-requests/:requestId, one data request (bundle ADMIN-2, part
 * c1; story S1-E11-09; screen 8.12): its facts, then, while it is open, the identity check, the
 * copy (part c2), more time and closing. A closed request still shows the copy's files while they
 * last, and which copies were sent.
 *
 * Who shows it: the router, inside StaffLayout; the list links here. The database refuses anyone
 * but owner, admin and support (admin_data_request()), and the page says so.
 * What it calls: useStaffDataRequest → api/dataRequests.ts, and for a banned person's deletion
 * useBannedDeletion → api/bannedDeletion.ts (S1-E13-11). Plain components, no doodles.
 */
import { Link, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';

import type { DataRequest, DataRequestDetail } from '../../api/dataRequests';
import { useBannedDeletion } from '../../hooks/useBannedDeletion';
import { useStaffDataRequest } from '../../hooks/useStaffDataRequests';
import { useDataRequestsTranslation } from '../../registerDataRequestsTranslations';

import { DataRequestBannedDeletion } from './DataRequestBannedDeletion';
import { DataRequestCloseForm } from './DataRequestCloseForm';
import { DataRequestCopyPanel } from './DataRequestCopyPanel';
import { DataRequestDetails } from './DataRequestDetails';
import { DataRequestExtendForm } from './DataRequestExtendForm';
import { DataRequestIdentityPanel } from './DataRequestIdentityPanel';
import { DataRequestSection } from './DataRequestSection';
import { errorShownByHook } from '@/lib/errorShownByHook';

/** useStaffDataRequest's result, passed down once. */
type OneRequest = ReturnType<typeof useStaffDataRequest>;

/**
 * Whether a request gets a copy at all: one for a copy of the data or to move it (GDPR art. 15
 * and 20).
 *
 * @returns true for copy and move
 */
function asksForACopy(request: DataRequest): boolean {
  return request.requestType === 'copy' || request.requestType === 'move';
}

/** What the panels of an open request need. */
interface OpenRequestActionsProps {
  one: OneRequest;
  request: DataRequestDetail;
  /** The deletion a banned person asked for; empty for every other request (S1-E13-11). */
  banned: ReturnType<typeof useBannedDeletion>;
}

/**
 * The panels for an open request: the identity check, the copy or a banned person's deletion, more
 * time and closing.
 *
 * @returns the panels
 */
function OpenRequestActions({ one, request, banned }: OpenRequestActionsProps) {
  // A banned person can't log in to confirm, so their own letter is the check (S1-E13-11). A parent
  // still answers by email.
  const needsIdentityPanel = request.goesToParent || banned.deletion === null;
  return (
    <>
      {needsIdentityPanel && !banned.isLoading && (
        <DataRequestIdentityPanel
          request={request}
          isActing={one.isActing}
          onAsk={() => void one.act({ kind: 'ask' }).catch(errorShownByHook)}
          onAskParent={() => void one.act({ kind: 'askParent' }).catch(errorShownByHook)}
        />
      )}
      {asksForACopy(request) && <DataRequestCopyPanel request={request} />}
      <DataRequestExtendForm
        request={request}
        isActing={one.isActing}
        onExtend={(extraMonths, reason) => one.act({ kind: 'extend', extraMonths, reason })}
      />
      <DataRequestCloseForm
        isActing={one.isActing}
        onClose={(outcome) => one.act({ kind: 'close', outcome })}
      />
    </>
  );
}

/**
 * A closed request: that it can't be changed, and the copy's files while they last.
 *
 * @returns the note and the files
 */
function ClosedRequest({ request }: { request: DataRequestDetail }) {
  const { t } = useDataRequestsTranslation();
  return (
    <>
      <p className="m-0 text-ink-muted">{t('page.closedNote')}</p>
      {asksForACopy(request) && <DataRequestCopyPanel request={request} />}
    </>
  );
}

/**
 * The request and its panels, or why it can't be shown.
 *
 * @returns the page's body
 */
function RequestBody({ one }: { one: OneRequest }) {
  const { t } = useDataRequestsTranslation();
  const banned = useBannedDeletion(one.request?.id ?? '', one.request?.requestType === 'delete');
  if (one.loadFailure === 'not_allowed') {
    return <p className="m-0 text-ink-muted">{t('staff.notAllowed')}</p>;
  }
  if (one.loadFailure !== null) {
    return <Notice tone="error">{t(`failures.${one.loadFailure}`)}</Notice>;
  }
  const request = one.request;
  if (request === null) return null;
  return (
    <>
      {request.isUnder16 && <Notice tone="info">{t('page.under16')}</Notice>}
      {one.actionFailure !== null && (
        <Notice tone="error">{t(`failures.${one.actionFailure}`)}</Notice>
      )}
      <DataRequestSection id="data-request-details" heading={t('page.detailsHeading')}>
        <DataRequestDetails request={request} />
      </DataRequestSection>
      {/* Also on a closed request: a planned deletion can still be stopped. */}
      <DataRequestBannedDeletion state={banned} />
      {request.isOpen ? (
        <OpenRequestActions one={one} request={request} banned={banned} />
      ) : (
        <ClosedRequest request={request} />
      )}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the data request screen
 */
export function StaffDataRequestPage() {
  const { t } = useDataRequestsTranslation();
  const { requestId = '' } = useParams();
  const one = useStaffDataRequest(requestId);
  const reference = one.request?.reference ?? '';
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-8">
      <title>{t('page.documentTitle', { reference })}</title>
      <Link to="/staff/data-requests" className="self-start text-link underline">
        {t('page.back')}
      </Link>
      <div className="flex max-w-[720px] flex-col gap-2">
        <h1 className="m-0 type-title text-ink-heading">{t('page.heading', { reference })}</h1>
      </div>
      <div className="flex max-w-[720px] flex-col gap-6">
        <RequestBody one={one} />
      </div>
    </PageContainer>
  );
}

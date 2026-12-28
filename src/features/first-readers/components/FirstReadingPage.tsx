/**
 * FirstReadingPage: /inbox/first-readers/:itemId, a chapter someone shared before it is published
 * (story S1-E3-24, board D21d).
 *
 * The database says what this reader may see each time the page opens: the request, the chapter,
 * or that it is closed. Someone else's item and one that never existed look the same.
 * Who shows it: the router; the Inbox's row and the notification lead here. What it calls:
 * useFirstReading, then FirstReaderRequest, SharedChapterReading or ClosedReading.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { useInboxTranslation } from '@/features/inbox/registerInboxTranslations';
import type { ChapterUnit } from '@/lib/chapter-kinds';

import type { FirstReading } from '../api/firstReading';
import { leaveIfReported, useFirstReading, type FirstReadingState } from '../hooks/useFirstReading';
import { useFirstReadingTranslation } from '../registerFirstReadingTranslations';

import { ClosedReading } from './ClosedReading';
import { FirstReaderRequest } from './FirstReaderRequest';
import { ReportOrBlock } from './ReportOrBlock';
import { SharedChapterReading } from './SharedChapterReading';

/** Back to the Inbox, over everything but the open chapter, which has it in its bar. */
function BackToInbox() {
  const inbox = useInboxTranslation();
  return (
    <Link to="/inbox" className="w-fit text-link underline">
      {inbox.t('panel.back')}
    </Link>
  );
}

/** The item in the state it is in now. */
function ItemInItsState({ item, state }: { item: FirstReading; state: FirstReadingState }) {
  const navigate = useNavigate();
  // Remembered from the first drawing: a chapter that closes while it is open moves the focus.
  const [stateAtFirst] = useState(item.state);
  const backToInbox = () => void navigate('/inbox', { state: { focusTitle: true } });
  const unit: ChapterUnit = item.copy?.layout === 'poem' ? 'poem' : 'chapter';
  if (item.state === 'open' && item.copy !== null) {
    return <SharedChapterReading item={item} copy={item.copy} state={state} unit={unit} />;
  }
  return (
    <div className="flex flex-col gap-6 pt-3">
      <BackToInbox />
      {item.state === 'asked' ? (
        <>
          <FirstReaderRequest
            item={item}
            state={state}
            headingLevel="h1"
            onRead={() => undefined}
            onDeclined={backToInbox}
          />
          <ReportOrBlock
            writer={item.writer}
            copyId={item.reportCopyId}
            unit={unit}
            onReportClosed={() => void leaveIfReported(state, backToInbox)}
          />
        </>
      ) : (
        <ClosedReading
          item={item}
          state={state}
          unit={unit}
          hasJustClosed={stateAtFirst === 'open'}
        />
      )}
    </div>
  );
}

/** What shows when there is no item to show: loading, signed out, a failure or not found. */
function NoItem({ state, itemId }: { state: FirstReadingState; itemId: string }) {
  const { t } = useFirstReadingTranslation();
  const reading = useTranslation('reading');
  const inbox = useInboxTranslation();
  if (!state.isKnown) return <PagePlaceholder shape="reader" isInsidePage />;
  return (
    <div className="flex flex-col gap-6 pt-3">
      <h1 className="page-title">{t('request.kind')}</h1>
      {!state.isSignedIn && (
        <p className="m-0 type-body text-ink">
          <Link
            to={`/sign-in?next=/inbox/first-readers/${encodeURIComponent(itemId)}`}
            className="text-link underline"
          >
            {inbox.t('logIn')}
          </Link>
        </p>
      )}
      {state.isSignedIn && state.loadFailed && (
        <Notice tone="error">{reading.t('reader.loadFailed')}</Notice>
      )}
      {state.isSignedIn && !state.loadFailed && (
        <p className="m-0 type-body text-ink">{t('request.closed')}</p>
      )}
      {state.isSignedIn && <BackToInbox />}
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the page for what the address names
 */
export function FirstReadingPage() {
  const { itemId = '' } = useParams();
  const state = useFirstReading(itemId);
  const { t } = useFirstReadingTranslation();
  const { item } = state;
  return (
    <PageContainer className="tmc-rise flex flex-col pt-3 pb-12 lg:pt-6">
      <title>{item?.storyTitle ?? t('request.kind')}</title>
      {item === null ? (
        <NoItem state={state} itemId={itemId} />
      ) : (
        <ItemInItsState key={item.id} item={item} state={state} />
      )}
    </PageContainer>
  );
}

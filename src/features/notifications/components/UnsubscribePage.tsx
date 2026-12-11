/**
 * UnsubscribePage: /unsubscribe?key=…, the page behind the link at the foot of every optional
 * notification email (story S1-E7-02; criterion 2).
 *
 * Why a button and not at once: mail scanners open links to check them, so opening the page
 * changes nothing; one press stops the emails. Mail apps that support it use the email's
 * List-Unsubscribe header instead, which needs no page (POST /api/unsubscribe, RFC 8058).
 * It works signed out: the key in the link says whose emails stop. Account, safety and legal
 * emails always arrive. Drawn as board J28 (NEWLOOK-12b): the joining band with "Fewer emails."
 * and a lead at the left, and a card at the right with the heading, what stops, the wide button
 * and what still arrives; once pressed, the card says "Done" (JoinState) with Open Settings.
 * Who shows it: the router. What it calls: api/emailSettings.ts → unsubscribe_from_emails().
 */
import { useMutation } from '@tanstack/react-query';
import { Link, useSearchParams } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { JoinState } from '@/components/ui/JoinState';
import { Notice } from '@/components/ui/Notice';
import { requireClient } from '@/features/account/hooks/useMyNames';

import { unsubscribeFromEmails } from '../api/emailSettings';
import { useNotificationsTranslation } from '../registerNotificationsTranslations';

/** Stops the emails for the key in the link. */
function useUnsubscribe() {
  return useMutation({
    mutationFn: async (unsubscribeKey: string) =>
      unsubscribeFromEmails(await requireClient(), unsubscribeKey),
  });
}

/**
 * The card once the emails stopped: "Done" and the way back to Settings.
 *
 * @returns the done state
 */
function UnsubscribeDone() {
  const { t } = useNotificationsTranslation();
  return (
    <>
      <JoinState
        isDone
        icon="check"
        title={t('unsubscribe.doneTitle')}
        text={t('unsubscribe.done')}
      />
      <Link
        to="/settings#notifications"
        className={buttonClassName({ variant: 'secondary' }, 'w-fit')}
      >
        {t('unsubscribe.settingsLink')}
      </Link>
    </>
  );
}

/**
 * The card before the press: what stops, the button, what still arrives, and any problem.
 *
 * @param props.unsubscribeKey - the key from the link
 * @param props.result - the press's state
 * @returns the card's content
 */
function UnsubscribeAsk({
  unsubscribeKey,
  result,
}: {
  unsubscribeKey: string;
  result: ReturnType<typeof useUnsubscribe>;
}) {
  const { t } = useNotificationsTranslation();
  // A link without its key can't stop anything: say so instead of showing the button.
  if (unsubscribeKey === '') return <Notice tone="error">{t('unsubscribe.missingKey')}</Notice>;
  return (
    <>
      <Button
        size="hero"
        className="w-full"
        disabled={result.isPending}
        onClick={() => result.mutate(unsubscribeKey)}
      >
        {result.isPending ? t('unsubscribe.working') : t('unsubscribe.button')}
      </Button>
      <p className="m-0 type-meta text-ink-muted">{t('unsubscribe.stillArrive')}</p>
      {result.isError && <Notice tone="error">{t('unsubscribe.failed')}</Notice>}
      {result.data === false && <Notice tone="error">{t('unsubscribe.unknown')}</Notice>}
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the unsubscribe page
 */
export function UnsubscribePage() {
  const { t } = useNotificationsTranslation();
  const [searchParams] = useSearchParams();
  const unsubscribeKey = searchParams.get('key') ?? '';
  const result = useUnsubscribe();
  const isDone = result.data === true;
  const card = (
    <>
      <h2 id="unsubscribe-heading" className="m-0 type-title text-ink-heading">
        {t('unsubscribe.heading')}
      </h2>
      {!isDone && <p className="m-0 type-body text-ink">{t('unsubscribe.intro')}</p>}
      {/* A polite live region, so a screen reader hears the answer after the press. */}
      <div aria-live="polite" className="flex flex-col gap-5">
        {isDone ? (
          <UnsubscribeDone />
        ) : (
          <UnsubscribeAsk unsubscribeKey={unsubscribeKey} result={result} />
        )}
      </div>
    </>
  );
  return (
    <>
      <title>{t('unsubscribe.documentTitle')}</title>
      <JoinBand
        intro={
          <JoinBandTitle
            lines={[t('unsubscribe.titleLine1'), t('unsubscribe.titleLine2')]}
            lead={t('unsubscribe.lead')}
          />
        }
        card={card}
        cardLabel={t('unsubscribe.heading')}
      />
    </>
  );
}

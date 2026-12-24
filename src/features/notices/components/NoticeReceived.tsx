/**
 * NoticeReceived: "Report received", with the reference, the time of receipt and where the
 * receipt went (story S1-E10-02; DSA art. 16(4): confirmation of receipt; Regulation (EU)
 * 2021/784 art. 15: an order's time of receipt).
 *
 * It takes the form's place in JoinBand's card (board J11, NEWLOOK-12b), its heading in the
 * card title's size. Focus moves to its heading when it appears, so a screen reader reads the
 * reference at once.
 * Who shows it: NoticePage, after a send. What it calls: nothing.
 */
import { useEffect, useRef } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { brand } from '@/config/brand';
import type { NoticeRequest, NoticeResponse } from '@/schemas/notice';
import type { InterfaceLanguage } from '@/schemas/interfaceLanguages';
import { dateLocaleFor } from '@/lib/romania-time';

/** What the panel needs. */
export interface NoticeReceivedProps {
  sent: NoticeRequest;
  answer: NoticeResponse;
  language: InterfaceLanguage;
  onAgain: () => void;
}

/**
 * The time of receipt on the sender's own clock (Robert, 20 Nov 2026, 18:19 UTC: every time
 * the app shows is in local time; the acknowledgement email still writes it as the server sends it).
 *
 * @param isoTime - the server's time of receipt
 * @param language - the page's language
 * @returns for example "25 October 2026, 11:00:00"
 */
function receiptTime(isoTime: string, language: InterfaceLanguage): string {
  return new Intl.DateTimeFormat(dateLocaleFor(language), {
    dateStyle: 'long',
    timeStyle: 'medium',
  }).format(new Date(isoTime));
}

/**
 * The line about the receipt email: sent, not sent, or no email given.
 *
 * @returns the key in notices.json and its values
 */
function receiptLine(
  sent: NoticeRequest,
  answer: NoticeResponse,
): [string, Record<string, string>] {
  if (sent.notifierEmail === undefined) return ['received.noEmail', {}];
  if (!answer.acknowledged) {
    // The email failed, or the address is past its limit (S1-E10-19): the page is the receipt, and
    // it says how else to reach us (DSA art. 16).
    return ['received.unsent', { supportEmail: brand.supportEmail }];
  }
  return ['received.emailed', { email: sent.notifierEmail }];
}

/**
 * Renders the panel.
 *
 * @returns the confirmation with the reference and the two ways on
 */
export function NoticeReceived({ sent, answer, language, onAgain }: NoticeReceivedProps) {
  const { t } = useTranslation('notices');
  const headingRef = useRef<HTMLHeadingElement>(null);
  useEffect(() => headingRef.current?.focus(), []);
  const time = receiptTime(answer.receivedAt, language);
  const isOrder = sent.kind === 'removal_order';
  const [lineKey, lineValues] = receiptLine(sent, answer);
  return (
    <section aria-labelledby="notice-received-heading" className="flex flex-col gap-4">
      <h2
        id="notice-received-heading"
        ref={headingRef}
        tabIndex={-1}
        className="m-0 type-title text-ink-heading"
      >
        {t('received.heading')}
      </h2>
      <p className="m-0 text-ink-muted">
        {t(isOrder ? 'received.orderBody' : 'received.body', {
          reference: answer.reference,
          time,
        })}
      </p>
      <p className="m-0 text-ink-muted">{t(lineKey, lineValues)}</p>
      <div className="flex flex-wrap gap-3">
        <Button variant="secondary" onClick={onAgain}>
          {t('received.again')}
        </Button>
        <Link to="/" className="inline-flex min-h-11 items-center text-link underline">
          {t('received.home', { productName: brand.productName })}
        </Link>
      </div>
    </section>
  );
}

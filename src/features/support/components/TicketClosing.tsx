/**
 * TicketClosing: under a support ticket's answer box, "Close ticket" with the reason it ended, or
 * on a closed ticket that reason and "Open again" (story S1-E11-115).
 *
 * Closed is the one final state (Robert, 25 Dec 2026: "solved and closed should become combined.
 * Maybe add a reason for how it was solved"). "Solved" is chosen from the start, so closing takes
 * one press. The member sees "Closed", never the reason. A merged ticket can't be opened again:
 * its messages live in the one that stayed, and the database refuses it too.
 * The label says "Reason for closing", because the page has another Reason, for a report.
 * Who shows it: StaffSupportTicketPage. What it calls: the onSave it is given (useStaffTicket).
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';

import {
  ticketCloseReasons,
  type StaffTicket,
  type TicketChanges,
  type TicketCloseReason,
} from '../api/staffSupportTickets';
import { useSupportTranslation } from '../registerSupportTranslations';

/** What the part needs. */
export interface TicketClosingProps {
  ticket: StaffTicket;
  isBusy: boolean;
  onSave: (changes: TicketChanges) => Promise<unknown>;
}

/** What each of the two states of the part needs. */
interface ClosingStateProps {
  isBusy: boolean;
  onSave: (changes: TicketChanges) => void;
}

/**
 * An open ticket: the reason and the button.
 *
 * @returns the drop-down and "Close ticket"
 */
function CloseTicket({ isBusy, onSave }: ClosingStateProps) {
  const { t } = useSupportTranslation();
  const [reason, setReason] = useState<TicketCloseReason>('solved');
  return (
    <>
      <Select
        id="ticket-close-reason"
        label={t('staff.closing.reason')}
        isLabelVisible
        placement="form"
        value={reason}
        onChange={(value) => setReason(value as TicketCloseReason)}
        options={ticketCloseReasons.map((value) => ({
          value,
          label: t(`staff.closing.reasons.${value}`),
        }))}
      />
      <Button
        variant="secondary"
        className="w-fit"
        disabled={isBusy}
        onClick={() => onSave({ status: 'closed', closeReason: reason })}
      >
        {t('staff.closing.close')}
      </Button>
    </>
  );
}

/**
 * A closed ticket: how it ended, and "Open again" unless it was merged.
 *
 * @returns the line and the button
 */
function ClosedTicket({ ticket, isBusy, onSave }: ClosingStateProps & { ticket: StaffTicket }) {
  const { t } = useSupportTranslation();
  return (
    <>
      {ticket.closeReason !== null && (
        <p className="m-0 type-body text-ink">
          {t('staff.closing.closedAs', {
            reason: t(`staff.closing.reasons.${ticket.closeReason}`),
          })}
        </p>
      )}
      {ticket.mergedInto === null && (
        <Button
          variant="secondary"
          className="w-fit"
          disabled={isBusy}
          onClick={() => onSave({ status: 'open' })}
        >
          {t('staff.closing.reopen')}
        </Button>
      )}
    </>
  );
}

/**
 * Renders the part that fits the ticket's state, and says when a change didn't work.
 *
 * @returns the section
 */
export function TicketClosing({ ticket, isBusy, onSave }: TicketClosingProps) {
  const { t } = useSupportTranslation();
  const [hasFailed, setHasFailed] = useState(false);
  const isClosed = ticket.status === 'closed';

  /** Sends the change; the page reads the ticket again once it worked. */
  function save(changes: TicketChanges) {
    setHasFailed(false);
    onSave(changes).catch(() => setHasFailed(true));
  }

  return (
    <section
      aria-labelledby="ticket-closing-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-4"
    >
      <h2
        id="ticket-closing-heading"
        className="m-0 font-heading type-subheading font-bold text-ink-heading"
      >
        {t(isClosed ? 'statuses.closed' : 'staff.closing.heading')}
      </h2>
      {isClosed ? (
        <ClosedTicket ticket={ticket} isBusy={isBusy} onSave={save} />
      ) : (
        <CloseTicket isBusy={isBusy} onSave={save} />
      )}
      <div aria-live="polite">
        {hasFailed && <Notice tone="error">{t('staff.closing.failed')}</Notice>}
      </div>
    </section>
  );
}

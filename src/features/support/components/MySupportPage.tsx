/**
 * MySupportPage: /support, "Support requests" (story S1-E11-13 criterion 2; bundle ADMIN-2h1;
 * user stories bundle 10, board J15).
 *
 * Since NEWLOOK-12b it is board J15 inside Settings' frame (SupportFrame: "Settings" and the menu
 * at the side, Account open; the trail "Settings / Account / Support requests"): the title with
 * "Ask for help" beside it, one meta line, then the person's requests as rows in one Isabelline
 * box (the subject, one meta line with the state in bold, the request number and the last update,
 * and a quiet Open at the end), and under the box the note that sends anyone who wants to report
 * something to the report form instead. Signed-out visitors are asked to log in, or to use
 * Contact us.
 * Who shows it: the router; Settings › Account links here. What it calls: useMyTickets,
 * ticketStatusPill, dayAndTime.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { SettingsPageHead } from '@/components/ui/SettingsPageHead';
import { useSession } from '@/features/auth/hooks/useSession';
import { dayAndTime } from '@/lib/dayAndTime';

import type { MyTicketSummary } from '../api/supportTickets';
import { useMyTickets } from '../hooks/useMySupport';
import { ticketStatusPill } from '../lib/ticketStatusPill';
import { useSupportTranslation } from '../registerSupportTranslations';

import { ReportInsteadCard } from './ReportInsteadCard';
import { SignedOutLine } from './SignedOutLine';
import { SupportFrame } from './SupportFrame';

/**
 * One request in the box (kit `.setrow`): the subject and its meta line, then a quiet Open whose
 * name says which request it opens.
 *
 * @returns a list item
 */
function TicketRow({ ticket }: { ticket: MyTicketSummary }) {
  const { t, i18n } = useSupportTranslation();
  // Step 1: the state in words ("We answered" when the team wrote last).
  const pill = ticketStatusPill(ticket.status, ticket.teamRepliedLast);
  return (
    <li className="flex flex-wrap items-center gap-x-6 gap-y-2 border-t border-hairline py-4">
      <div className="flex min-w-0 flex-[999_1_240px] flex-col gap-1">
        <p className="m-0 font-semibold break-words text-ink-heading">{ticket.subject}</p>
        {/* Step 2: the meta line, the state first and bold. */}
        <MetaLine
          facts={[
            { text: t(`list.states.${pill.state}`), kind: 'state' },
            { text: t('list.requestNumber', { number: ticket.number }) },
            { text: dayAndTime(ticket.lastMessageAt, i18n.language) },
          ]}
        />
      </div>
      {/* Step 3: Open, named with the subject so a screen reader tells the rows apart. */}
      <Link
        to={`/support/${String(ticket.number)}`}
        aria-label={t('list.openRequest', { subject: ticket.subject })}
        className={buttonClassName({ variant: 'secondary' })}
      >
        {t('list.open')}
      </Link>
    </li>
  );
}

/**
 * The requests of a signed-in person, in one box.
 *
 * @returns the box with the list, a wait, the empty line or an error
 */
function SignedInList() {
  const { t } = useSupportTranslation();
  const tickets = useMyTickets(true);
  if (tickets.isError) return <Notice tone="error">{t('list.loadFailed')}</Notice>;
  if (tickets.isPending) return <PagePlaceholder shape="people" isInsidePage />;
  return (
    <section
      aria-label={t('list.title')}
      className="flex min-w-0 flex-col rounded-card bg-surface px-6 py-2"
    >
      {tickets.data.length === 0 ? (
        <p className="m-0 py-4 text-ink-muted">{t('list.empty')}</p>
      ) : (
        <ul className="m-0 list-none p-0 [&>li:first-child]:border-t-0">
          {tickets.data.map((ticket) => (
            <TicketRow key={ticket.number} ticket={ticket} />
          ))}
        </ul>
      )}
    </section>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function MySupportPage() {
  const { t } = useSupportTranslation();
  const { userId, isKnown } = useSession();
  const isSignedIn = isKnown && userId !== null;
  // "Ask for help", the page's one main button, beside the title once signed in.
  const askForHelp = isSignedIn ? (
    <Link to="/support/new" className={buttonClassName({ variant: 'primary' })}>
      {t('list.write')}
    </Link>
  ) : undefined;
  return (
    <SupportFrame documentTitle={t('list.documentTitle')}>
      <SettingsPageHead title={t('list.title')} action={askForHelp}>
        <p className="m-0 type-meta text-ink-muted">{t('list.intro')}</p>
      </SettingsPageHead>
      {isKnown && userId === null && <SignedOutLine />}
      {isSignedIn && <SignedInList />}
      <ReportInsteadCard />
    </SupportFrame>
  );
}

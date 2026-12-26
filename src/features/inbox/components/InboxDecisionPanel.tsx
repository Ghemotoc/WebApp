/**
 * InboxDecisionPanel: a decision about the reader's post, open in the panel beside the Inbox list
 * (NEWLOOK-9a; board E17-InboxDecision, approved by Robert, 10 Dec 2026, 22:07 UTC).
 *
 * As the board draws it: a shield and "Decision about a comment" on the box colour, "From the
 * moderation team · always sent", then four label rows (On, Decision, Why, Decided by), then
 * "Think it's wrong?" with "Ask for another look" as the main button and "Reports and decisions"
 * (/my-reports) beside it. The words come from the decision's statement of reasons (DSA art. 17),
 * the same words as the decision email and /my-reports; the other person and any reporter are
 * never named. Asking for another look opens the appeal form in place (DSA art. 20; S1-E10-07).
 * Opening an unread decision marks it read. Decisions can't be switched off.
 * Who shows it: InboxPanel. What it calls: useMyReportsAndDecisions (the reader's own statements),
 * the statement words in features/statements and AppealState and AppealForm.
 */
import { useEffect, useEffectEvent, useState } from 'react';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { LabelRows } from '@/components/ui/LabelRows';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { ActionIcon } from '@/components/icons/ActionIcon';
import type { AppNotification } from '@/features/notifications/api/notifications';
import type { StatementOfReasons } from '@/features/statements/api/statements';
import { AppealForm, AppealState } from '@/features/statements/components/AppealSection';
import { useMyReportsAndDecisions } from '@/features/statements/hooks/useMyReportsAndDecisions';
import {
  earlierTextSentence,
  readableDate,
  ruleText,
  whatWeDidText,
} from '@/features/statements/lib/statementText';
import { useStatementsTranslation } from '@/features/statements/registerStatementsTranslations';

import { useInboxTranslation } from '../registerInboxTranslations';

/** The kinds of post the panel's title names; anything else is "a post". */
const namedItemTypes = [
  'comment',
  'story',
  'chapter',
  'forum_post',
  'forum_thread',
  'message',
  'profile',
  'picture',
] as const;

/**
 * The title's key: the kind of post the decision was about, or the account for a decision about
 * the account itself (a warning or a suspension from the account page).
 *
 * @param itemType - the reported item's type, or null
 * @returns the key under decision.titles
 */
function titleKeyFor(itemType: string | null): string {
  if (itemType === null) return 'account';
  const named = namedItemTypes.find((type) => type === itemType);
  return named ?? 'other';
}

/**
 * The panel's header on the box colour: the shield, what the decision was about and who sent it.
 *
 * @returns the header
 */
function DecisionHeader({ itemType }: { itemType: string | null }) {
  const { t } = useInboxTranslation();
  return (
    <header className="flex min-h-20 items-center gap-3 bg-surface px-6 py-3">
      <span className="text-ink-heading">
        <ActionIcon name="shield" size={22} />
      </span>
      <div className="flex min-w-0 flex-1 flex-col">
        <h2 id="inbox-panel-heading" className="m-0 type-label text-ink-heading">
          {t(`decision.titles.${titleKeyFor(itemType)}`)}
        </h2>
        <p className="m-0 type-meta">{t('decision.from')}</p>
      </div>
    </header>
  );
}

/**
 * The four label rows: On, Decision, Why (the moderator's words and the rule) and Decided by.
 *
 * @returns the rows
 */
function DecisionFacts({ statement }: { statement: StatementOfReasons }) {
  const { t } = useInboxTranslation();
  const statements = useStatementsTranslation();
  const language = statements.i18n.language;
  const earlierText = earlierTextSentence(statement, statements.t, language);
  const why = (
    <>
      <span className="block">{statement.facts ?? statements.t('decisions.noFacts')}</span>
      {earlierText !== null && <span className="block whitespace-pre-line">{earlierText}</span>}
      <span className="block">{ruleText(statement, statements.t)}</span>
    </>
  );
  const rows = [
    { label: t('decision.decision'), value: whatWeDidText(statement, statements.t, language) },
    { label: t('decision.why'), value: why },
    {
      label: t('decision.decidedBy'),
      value: t('decision.byPerson', { date: readableDate(statement.issuedAt, language) }),
    },
  ];
  // The item's few words ("Comment on The Salt Mine Choir, chapter 9") come first when there are any.
  if (statement.itemSummary !== null) {
    rows.unshift({ label: t('decision.on'), value: statement.itemSummary });
  }
  return <LabelRows rows={rows} />;
}

/**
 * "Think it's wrong?": the main button opens the appeal form in place; Reports and decisions
 * holds the history. Once an appeal is open or the six months have passed, the state says so.
 *
 * @returns the block
 */
function DecisionNext({ statement }: { statement: StatementOfReasons }) {
  const { t } = useInboxTranslation();
  const statements = useStatementsTranslation();
  const [isFormOpen, setIsFormOpen] = useState(false);
  const historyLink = (
    <Link
      to={`/my-reports#${encodeURIComponent(statement.reference)}`}
      className={buttonClassName({ variant: 'secondary' })}
    >
      {t('decision.history')}
    </Link>
  );
  // Step 1: the form, opened in place by "Ask for another look".
  if (statement.canAppeal && isFormOpen) {
    return <AppealForm statement={statement} onCancel={() => setIsFormOpen(false)} />;
  }
  return (
    <div className="flex flex-col gap-4">
      <AppealState statement={statement} />
      {statement.canAppeal && (
        <div className="flex flex-col gap-2">
          <p className="m-0 type-label font-semibold text-ink-heading">{t('decision.wrong')}</p>
          <p className="m-0 type-body text-ink">{t('decision.howToAsk')}</p>
        </div>
      )}
      {!statement.canChallenge && (
        <p className="m-0 type-body text-ink-muted">
          {statements.t('appeals.ended', {
            date: readableDate(statement.appealUntil, statements.i18n.language),
          })}
        </p>
      )}
      <ButtonRow>
        {statement.canAppeal && (
          <Button onClick={() => setIsFormOpen(true)}>{t('decision.ask')}</Button>
        )}
        {historyLink}
      </ButtonRow>
    </div>
  );
}

/**
 * The panel's body: grey shapes while the statements load, the decision once found, or a line
 * pointing to Reports and decisions when it can't be read here.
 *
 * @returns the body
 */
function DecisionBody({ reference }: { reference: string | null }) {
  const { t } = useInboxTranslation();
  const decisions = useMyReportsAndDecisions(true);
  if (decisions.isLoading) return <PagePlaceholder shape="text" isInsidePage />;
  const statement =
    decisions.statements.find((candidate) => candidate.reference === reference) ?? null;
  if (statement === null) {
    return (
      <p className="m-0 type-body text-ink">
        {decisions.loadFailed ? t('decision.loadFailed') : t('decision.notFound')}{' '}
        <Link to="/my-reports" className="text-link underline">
          {t('decision.history')}
        </Link>
      </p>
    );
  }
  return (
    <>
      <DecisionFacts statement={statement} />
      <DecisionNext statement={statement} />
    </>
  );
}

/**
 * Renders the decision.
 *
 * @param props.notification - a moderation_decision note
 * @param props.onOpen - marks the note read
 * @returns the header and the decision
 */
export function InboxDecisionPanel(props: {
  notification: AppNotification;
  onOpen: (notificationId: string) => void;
}) {
  const { notification, onOpen } = props;
  // Step 1: opening an unread decision marks it read, once (an effect event, as in the note panel).
  const markOnce = useEffectEvent(() => {
    if (!notification.isRead) onOpen(notification.id);
  });
  useEffect(() => {
    markOnce();
  }, [notification.id]);
  return (
    <>
      <DecisionHeader itemType={notification.item?.itemType ?? null} />
      <div className="flex flex-1 flex-col gap-6 p-6">
        <DecisionBody reference={notification.statement?.reference ?? null} />
      </div>
    </>
  );
}

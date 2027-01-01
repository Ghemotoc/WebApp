/**
 * CasePage: /staff/moderation/cases/:caseId, one case: what was reported, the reports, the
 * decisions, the decision form, and (S1-E10-06) the account's sanctions, the pause and restore
 * actions (story S1-E10-03a; architecture 1.8.4, screen 8.3).
 *
 * Board (ModCase): "Case R-2318", the tier and deadline pills, the reason, the summary line, the
 * reported content and the reporter's note, the Decision panel; the statement of reasons sent
 * (S1-E10-04), the removal-order timeline and Emergency disable (S1-E10-09), and the safeguarding
 * checklist, contacts, evidence pack and referrals, or "Move to safeguarding" (S1-E10-10); who
 * has claimed the case (S1-E10-03b, ClaimControl) and, for a picture-check case, the picture and
 * what was flagged (S1-E10-05, CasePicturePanel); for a music or video card, its link (S1-E3-10,
 * CaseEmbedPanel); for a private message, it and up to 20 messages before it (S1-E9-02,
 * CaseMessagePanel); for a profile, the accounts linked as a possible returning user (ADMIN-2f2,
 * CaseAccountLinks). Not yet: the records panel and the reporter panel. Plain components, no doodles.
 * Since S1-E11-48 it uses the staff RecordPage: the title with its state, folding sections on the
 * left (Reported content, Reporter's note, Decide, Case history open; Account history and the
 * statement closed until opened, remembered per moderator) and the "What you can do" box on the
 * right with Claim and Move to safeguarding.
 * On an open picture case the Decide section also offers "Sexual image of a minor"
 * (OpenPictureDecision, S1-E10-18). While a suspected abuse image's file is not deleted yet,
 * UndeletedAbuseFiles says so at the top (S1-E10-28).
 * Reported content also has the Translate button and "I read this in Firefox" (CaseTranslationPanel), and
 * Decide says when a ban waits for a second yes (BanHoldNotice, S1-E18-04). They show nothing while
 * case_translation and reports_read_in_firefox (S1-E18-22) are both off.
 * Who shows it: the router, inside StaffLayout. The database refuses anyone outside moderation
 * staff, and hides a safeguarding case from staff without the permission (Q6): to them the page
 * says there is no case here.
 * Reported content opens with the text as it was when it was reported (CaseKeptTextPanel, S1-E10-40), once
 * the case keeps one; Decide then asks which text the decision is about.
 * What it calls: useCase → api/moderationQueue.ts.
 */
import type { TFunction } from 'i18next';
import { useTranslation } from 'react-i18next';
import { Link, useParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { RecordPage, type RecordSection } from '@/features/staff/components/record/RecordPage';

import type { QueueCase } from '../api/moderationQueue';
import { useAbuseImageStep } from '../hooks/useAbuseImageStep';
import { useCase } from '../hooks/useCase';
import { useCaseKeptText, type CaseKeptTextState } from '../hooks/useCaseKeptText';
import { useCaseTranslation, type CaseTranslation } from '../hooks/useCaseTranslation';
import { useSanctions } from '../hooks/useSanctions';
import { quotableTextOf } from '../lib/keptText';
import { registerModerationTranslations } from '../registerModerationTranslations';

import { AbuseImageDoneNotice } from './AbuseImageDoneNotice';
import { AccountSanctions } from './AccountSanctions';
import { BanHoldNotice } from './BanHoldNotice';
import { CaseAccountLinks } from './CaseAccountLinks';
import { CaseDecisions } from './CaseDecisions';
import { CaseNotices } from './CaseNotices';
import { CaseEmbedPanel } from './CaseEmbedPanel';
import { CaseKeptTextPanel } from './CaseKeptTextPanel';
import { CaseMessagePanel } from './CaseMessagePanel';
import { CasePicturePanel } from './CasePicturePanel';
import { CaseSharedDraftPanel } from './CaseSharedDraftPanel';
import { ClaimControl } from './ClaimControl';
import { CaseReports } from './CaseReports';
import { CaseSignals } from './CaseSignals';
import { CaseStatements } from './CaseStatements';
import { CaseTranslationPanel } from './CaseTranslationPanel';
import { DeadlineLabel } from './DeadlineLabel';
import { DecisionForm } from './DecisionForm';
import { ModeratedItemNotice } from './ModeratedItemNotice';
import { MoveToSafeguarding } from './MoveToSafeguarding';
import { OpenPictureDecision } from './OpenPictureDecision';
import { RemovalOrderPanel } from './RemovalOrderPanel';
import { SafeguardingPanel } from './SafeguardingPanel';
import { TierPill } from './TierPill';
import { UndeletedAbuseFiles } from './UndeletedAbuseFiles';
import { dateLocaleFor } from '../../../lib/romania-time';

/**
 * The one-line summary under the heading: what, how many reports, when it was received.
 *
 * @param theCase - the case
 * @param t - the moderation translator
 * @param language - the page's language
 * @returns the sentence
 */
function summaryText(theCase: QueueCase, t: TFunction<'moderation'>, language: string): string {
  const when = new Intl.DateTimeFormat(dateLocaleFor(language), {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(new Date(theCase.receivedAt));
  if (theCase.source === 'authority_order') {
    return t('case.summaryOrder', { what: theCase.itemSummary, when });
  }
  if (theCase.source === 'picture_check') {
    return t('case.summaryPicture', { what: theCase.itemSummary, when });
  }
  if (theCase.source === 'returning_user') {
    return t('case.summaryReturning', { what: theCase.itemSummary, when });
  }
  return t('case.summary', { what: theCase.itemSummary, count: theCase.reportCount, when });
}

/**
 * The pills and signals under the title: tier, deadline and what the automated checks found.
 *
 * @returns the intro
 */
function CaseIntro({ theCase }: { theCase: QueueCase }) {
  return (
    <div className="flex flex-col gap-3">
      <div className="flex flex-wrap items-center gap-2">
        <TierPill tier={theCase.tier} />
        <DeadlineLabel theCase={theCase} />
      </div>
      <CaseSignals theCase={theCase} />
    </div>
  );
}

/**
 * What was reported: the summary line, the reported account and, for a picture, card, message or
 * profile, the item itself.
 *
 * @returns the Reported content section's body
 */
function ReportedContent({
  theCase,
  translation,
  kept,
}: {
  theCase: QueueCase;
  translation: CaseTranslation;
  kept: CaseKeptTextState;
}) {
  const { t, i18n } = useTranslation('moderation');
  // The kept text of a private message holds the messages before it too, so they show once.
  const hasNoKeptMessages =
    !kept.isLoading && !(kept.text !== null && kept.text.versions.length > 0);
  return (
    <>
      <p className="m-0 text-ink-muted">{summaryText(theCase, t, i18n.language)}</p>
      <p className="m-0 text-ink-muted">
        <span className="font-semibold text-ink-heading">{t('case.reported')}: </span>
        {theCase.reportedHandle === null
          ? t('case.noHandle')
          : t('case.reportedAccount', {
              handle: theCase.reportedHandle,
              ageBand: t(`ageBands.${theCase.reportedAgeBand}`),
            })}
      </p>
      <CaseKeptTextPanel kept={kept} />
      {theCase.itemType === 'picture' && <CasePicturePanel caseId={theCase.id} />}
      {theCase.itemType === 'embed' && <CaseEmbedPanel caseId={theCase.id} />}
      {theCase.itemType === 'shared_draft' && <CaseSharedDraftPanel caseId={theCase.id} />}
      {theCase.itemType === 'message' && hasNoKeptMessages && (
        <CaseMessagePanel caseId={theCase.id} />
      )}
      {theCase.itemType === 'profile' && <CaseAccountLinks caseId={theCase.id} />}
      <CaseTranslationPanel translation={translation} />
    </>
  );
}

/** What the case's parts need. */
interface CaseParts {
  theCase: QueueCase;
  caseState: ReturnType<typeof useCase>;
  sanctions: ReturnType<typeof useSanctions>;
  abuseStep: ReturnType<typeof useAbuseImageStep>;
  translation: CaseTranslation;
  kept: CaseKeptTextState;
}

/**
 * Who a message from the team would go to: only a safeguarding case offers one (S1-E10-41).
 *
 * @returns what the message field needs to know about the person; null for any other case
 */
function messagePersonOf({ theCase, caseState }: Pick<CaseParts, 'theCase' | 'caseState'>) {
  if (!theCase.isSafeguarding) return null;
  return {
    caseId: theCase.id,
    isAdult: theCase.reportedAgeBand === '18_plus',
    mayHurtThemselves: caseState.reports.some((report) => report.reason === 'self_harm'),
  };
}

/**
 * The Decide section: the removal order or safeguarding panel when the case is one, then the
 * Decision form, or the decided notice.
 *
 * @returns the Decide section's body
 */
function DecidePart(parts: Omit<CaseParts, 'sanctions'>) {
  const { theCase, caseState, abuseStep, translation, kept } = parts;
  const { t } = useTranslation('moderation');
  const isOpen = theCase.status === 'open';
  const decision = {
    itemType: theCase.itemType,
    onDecide: caseState.decide,
    isDeciding: caseState.isDeciding,
    failure: caseState.decideFailure,
    quotable: quotableTextOf(theCase, kept.text),
    messageTo: messagePersonOf(parts),
  };
  return (
    <>
      {theCase.source === 'authority_order' && (
        <RemovalOrderPanel caseId={theCase.id} isOpen={isOpen} />
      )}
      {theCase.isSafeguarding && (
        <SafeguardingPanel caseId={theCase.id} reference={theCase.reference} />
      )}
      {isOpen && <BanHoldNotice state={translation.state} />}
      {isOpen && theCase.itemType === 'picture' && (
        <OpenPictureDecision caseId={theCase.id} step={abuseStep} decision={decision} />
      )}
      {isOpen && theCase.itemType !== 'picture' && <DecisionForm {...decision} />}
      {!isOpen && (
        <Notice tone="info">
          {t('case.decidedNotice', {
            action: theCase.decision === null ? '' : t(`actions.${theCase.decision}`),
          })}
        </Notice>
      )}
    </>
  );
}

/**
 * The "What you can do" box: claim, move to safeguarding and what happened to the item.
 *
 * @returns the box's content
 */
function CaseActions({
  theCase,
  caseState,
  sanctions,
}: Omit<CaseParts, 'abuseStep' | 'translation' | 'kept'>) {
  const { t } = useTranslation('moderation');
  const isOpen = theCase.status === 'open';
  return (
    <>
      {caseState.hasDecided && <Notice tone="success">{t('case.form.sent')}</Notice>}
      {isOpen && <ClaimControl theCase={theCase} />}
      {isOpen && !theCase.isSafeguarding && <MoveToSafeguarding caseId={theCase.id} />}
      {!isOpen && <p className="m-0 text-ink-muted">{t('case.sections.nothingToDo')}</p>}
      <ModeratedItemNotice sanctions={sanctions} />
    </>
  );
}

/**
 * The closed-by-default statement preview of a decided case.
 *
 * @param caseId - the case
 * @param t - the moderation translator
 * @returns the section
 */
function statementSection(caseId: string, t: TFunction<'moderation'>): RecordSection {
  return {
    id: 'statement',
    title: t('case.sections.statement'),
    summary: t('case.sections.statementSummary'),
    isOpenByDefault: false,
    content: <CaseStatements caseId={caseId} isDecided />,
  };
}

/**
 * The case's folding sections (story S1-E11-48): Reported content, Reporter's note and Decide
 * open by default; Account history and the statement closed until a moderator opens them.
 *
 * @returns the sections, top to bottom
 */
function useCaseSections(parts: CaseParts): RecordSection[] {
  const { theCase, caseState, sanctions, translation, kept } = parts;
  const { t } = useTranslation('moderation');
  const sections: RecordSection[] = [
    {
      id: 'reported_content',
      title: t('case.sections.reportedContent'),
      summary: theCase.itemSummary,
      isOpenByDefault: true,
      content: <ReportedContent theCase={theCase} translation={translation} kept={kept} />,
    },
    {
      id: 'reporter_note',
      title: t('case.sections.reporterNote'),
      summary: t('case.sections.reportsSummary', { count: caseState.reports.length }),
      isOpenByDefault: true,
      content: (
        <CaseReports
          reports={caseState.reports}
          sanctions={sanctions}
          isCaseOpen={theCase.status === 'open'}
        />
      ),
    },
    {
      id: 'decide',
      title: t('case.sections.decide'),
      summary: t(`statuses.${theCase.status}`),
      isOpenByDefault: true,
      content: <DecidePart {...parts} />,
    },
    {
      id: 'case_history',
      title: t('case.sections.caseHistory'),
      summary: t('case.sections.decisionsSummary', { count: caseState.actions.length }),
      isOpenByDefault: true,
      content: (
        <>
          <CaseNotices caseId={theCase.id} />
          <CaseDecisions actions={caseState.actions} />
        </>
      ),
    },
    {
      id: 'account_history',
      title: t('case.sections.accountHistory'),
      summary: t('case.sections.sanctionsSummary', { count: sanctions.sanctions.length }),
      isOpenByDefault: false,
      content: <AccountSanctions sanctions={sanctions} />,
    },
  ];
  // A statement exists only once the case is decided.
  if (theCase.status === 'decided') sections.push(statementSection(theCase.id, t));
  return sections;
}

/**
 * The record page once the case is known.
 *
 * @returns the case on the record page layout
 */
function CaseRecord(parts: CaseParts) {
  const { t } = useTranslation('moderation');
  const { theCase } = parts;
  const sections = useCaseSections(parts);
  const reason =
    theCase.topReason === null ? t(`sources.${theCase.source}`) : t(`reasons.${theCase.topReason}`);
  return (
    <RecordPage
      kind="case"
      back={{ href: '/staff/moderation', label: t('case.back') }}
      title={t('case.heading', { reference: theCase.reference })}
      facts={[{ text: t(`statuses.${theCase.status}`), kind: 'state' }, { text: reason }]}
      intro={<CaseIntro theCase={theCase} />}
      sections={sections}
      actions={<CaseActions {...parts} />}
    />
  );
}

/**
 * What goes on the page: a message while loading or refused, else the case.
 *
 * @returns the page's body
 */
function CaseBody(parts: Omit<CaseParts, 'theCase'>) {
  const { caseState, abuseStep } = parts;
  const { t } = useTranslation('moderation');
  if (caseState.loadFailure === 'not_allowed') {
    return <p className="m-0 text-ink-muted">{t('case.notAllowed')}</p>;
  }
  if (caseState.loadFailure !== null) {
    return <Notice tone="error">{t(`failures.${caseState.loadFailure}`)}</Notice>;
  }
  if (caseState.isLoading) return <p className="m-0 text-ink-muted">{t('case.loading')}</p>;
  // The step moved the case to safeguarding, so it left a moderator without that permission.
  if (caseState.theCase === null && abuseStep.outcome !== null) return null;
  if (caseState.theCase === null) return <p className="m-0 text-ink-muted">{t('case.notFound')}</p>;
  return <CaseRecord {...parts} theCase={caseState.theCase} />;
}

/**
 * Renders the page.
 *
 * @returns the case screen
 */
export function CasePage() {
  const { i18n } = useTranslation();
  registerModerationTranslations(i18n);
  const { t } = useTranslation('moderation');
  const { caseId = '' } = useParams();
  const caseState = useCase(caseId);
  const abuseStep = useAbuseImageStep();
  const translation = useCaseTranslation(caseId);
  const kept = useCaseKeptText(caseId);
  const sanctions = useSanctions(caseId, caseState.theCase?.reportedUserId ?? null);
  return (
    <PageContainer className="flex flex-col gap-6 pt-12 pb-6">
      <title>
        {t('case.documentTitle', { reference: caseState.theCase?.reference ?? caseId.slice(0, 8) })}
      </title>
      {caseState.theCase === null && (
        <Link to="/staff/moderation" className="w-fit type-body font-semibold text-link underline">
          {t('case.back')}
        </Link>
      )}
      <AbuseImageDoneNotice outcome={abuseStep.outcome} />
      {/* Right after the step its own notice offers "Try again", so the page asks only once. */}
      {(abuseStep.outcome?.undeletedFile ?? null) === null && (
        <UndeletedAbuseFiles caseId={caseId} />
      )}
      <CaseBody
        caseState={caseState}
        sanctions={sanctions}
        abuseStep={abuseStep}
        translation={translation}
        kept={kept}
      />
    </PageContainer>
  );
}

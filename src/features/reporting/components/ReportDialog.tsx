/**
 * ReportDialog: the one report form, opened by ReportButton on any reportable item (story
 * S1-E10-01; the public web form, S1-E10-02, reuses it with the item left empty).
 *
 * Since NEWLOOK-12b it is board J12, the wide dialog (640 px, the 20 px dialog corner): "Report
 * this <kind>" with the corner "×" named "Close" / "Închide" (CTO, 24 Oct 2026), one line saying
 * what is reported, that they won't see who reported it and that a person reads it; then the
 * reasons at the left beside the fields at the right ("Anything else? (optional)"), and Send
 * report with Cancel; after sending, the confirmation. No doodles on reporting screens (DoD).
 * How it is a dialog: the browser's own <dialog> element with showModal(), which traps focus,
 * closes on Escape and gives focus back to the button that opened it (WCAG 2.2, 2.1.2 and 2.4.3).
 * With "Copied from a published work" it asks where the text came from, all optional, and attaches
 * the passage the reader selected before pressing Report (S1-E10-08). For a private message it
 * says that the message and up to 20 before it go with the report (S1-E9-02).
 * When the item shows an uploaded picture, it first asks whether the report is about the whole item
 * or the picture (ReportTargetList, S1-E10-18).
 * Signed out, it says to log in: reporting needs an account (the web form is S1-E10-02).
 * Above the form, "Is someone in danger right now?" shows the helplines for the reader's country
 * (S1-E10-13a), because a report is never the right tool for an emergency.
 * Who shows it: ReportButton. What it calls: useReportItem → api/reports.ts → report_item().
 */
import { useEffect, useRef, useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { CrossIcon } from '@/components/icons/CrossIcon';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { Textarea } from '@/components/ui/Textarea';
import { SafetyContactsBlock } from '@/features/safety/components/SafetyContactsBlock';
import {
  copiedWorkReason,
  copySourceForDatabase,
  emptyCopySource,
  findReportProblem,
  reportDetailsMaxLength,
  type CopySource,
  type ReportReason,
} from '@/schemas/report';

import type { ReportableType } from '../api/reports';
import { useReportItem } from '../hooks/useReportItem';
import { useReportTarget } from '../hooks/useReportTarget';

import { CopySourceFields } from './CopySourceFields';
import { ReportReasonList } from './ReportReasonList';
import { ReportSent } from './ReportSent';
import { ReportTargetList } from './ReportTargetList';
import { errorShownByHook } from '@/lib/errorShownByHook';

/** What the dialog needs. */
export interface ReportDialogProps {
  isOpen: boolean;
  onClose: () => void;
  itemType: ReportableType;
  itemReference: string;
  /** How the item is named to the reporter, for example "@inkwolf" or a story's title. */
  itemLabel: string;
  /** The text the reader had selected when they pressed Report (S1-E10-08), if any. */
  selectedPassage?: string | null;
}

/**
 * "Anything else? (optional)", with its "too long" error and, for a private message, what goes
 * to the team with it.
 *
 * @returns the field, its error and the message line
 */
function DetailsField(props: {
  details: string;
  onChange: (details: string) => void;
  isTooLong: boolean;
  itemType: ReportableType;
}) {
  const { t } = useTranslation('reporting');
  return (
    <>
      <Textarea
        id="report-details"
        label={t('dialog.details')}
        hint={t('dialog.detailsHint', { max: reportDetailsMaxLength })}
        aria-invalid={props.isTooLong ? true : undefined}
        rows={3}
        value={props.details}
        onChange={(event) => props.onChange(event.target.value)}
      />
      {props.isTooLong && (
        <p role="alert" className="m-0 type-body text-destructive">
          {t('dialog.detailsTooLong')}
        </p>
      )}
      <MessageContextLine itemType={props.itemType} />
    </>
  );
}

/**
 * Cancel and Send report.
 *
 * @returns the button row
 */
function FormButtons(props: { onCancel: () => void; isSending: boolean }) {
  const { t } = useTranslation('reporting');
  return (
    <ButtonRow>
      <Button type="submit" disabled={props.isSending}>
        {t(props.isSending ? 'dialog.sending' : 'dialog.send')}
      </Button>
      <Button variant="secondary" onClick={props.onCancel}>
        {t('dialog.cancel')}
      </Button>
    </ButtonRow>
  );
}

/**
 * For a private message, what goes to the team with it (S1-E9-02; board Messages 5.5), under the
 * details. "A person reads every report" moved up under the title (board J12).
 *
 * @returns the line, or nothing for anything but a message
 */
function MessageContextLine({ itemType }: { itemType: ReportableType }) {
  const { t } = useTranslation('reporting');
  if (itemType !== 'message') return null;
  return <p className="m-0 type-body text-ink-muted">{t('dialog.messageContext')}</p>;
}

/**
 * The form: the reasons beside the fields, in two columns from 600 px as on board J12 (kit
 * `.rpgrid`) and one under the other on a phone, then Send report and Cancel.
 *
 * @returns the form
 */
function ReportForm(props: ReportDialogProps & { report: ReturnType<typeof useReportItem> }) {
  const { t } = useTranslation('reporting');
  const target = useReportTarget(props.itemType, props.itemReference);
  const [reason, setReason] = useState<ReportReason | null>(null);
  const [details, setDetails] = useState('');
  const [problem, setProblem] = useState<ReturnType<typeof findReportProblem>>(null);
  // "Copied from a published work" (S1-E10-08): the source, and the passage selected on the page.
  const [copySource, setCopySource] = useState<CopySource>(emptyCopySource);
  const [passage, setPassage] = useState(props.selectedPassage ?? null);
  const whatIsReported = { itemType: target.itemType, itemReference: target.itemReference };

  /** Checks the answers, then sends. A refusal is shown from useReportItem. */
  async function handleSubmit(event: FormEvent) {
    event.preventDefault();
    const found = findReportProblem({ reason, details });
    setProblem(found);
    if (found !== null || reason === null) return;
    const copyDetails = {
      ...copySourceForDatabase(copySource),
      ...(passage === null ? {} : { reportedPassage: passage }),
    };
    await props.report
      .send({ ...whatIsReported, reason, details, copyDetails })
      .catch(errorShownByHook);
  }

  return (
    <form noValidate onSubmit={handleSubmit} className="flex flex-col gap-6">
      <ReportTargetList target={target} />
      <div className="grid items-start gap-6 min-[600px]:grid-cols-2">
        <ReportReasonList
          chosen={reason}
          onChoose={setReason}
          errorMessage={problem === 'reason_missing' ? t('dialog.reasonMissing') : undefined}
        />
        <div className="flex min-w-0 flex-col gap-4">
          {reason === copiedWorkReason && (
            <CopySourceFields
              idPrefix="report"
              source={copySource}
              onChange={(change) => setCopySource((current) => ({ ...current, ...change }))}
              selectedPassage={passage}
              onRemovePassage={() => setPassage(null)}
            />
          )}
          <DetailsField
            details={details}
            onChange={setDetails}
            isTooLong={problem === 'details_too_long'}
            itemType={props.itemType}
          />
        </div>
      </div>
      {props.report.failure !== null && (
        <Notice tone="error">{t(`failures.${props.report.failure}`)}</Notice>
      )}
      <FormButtons onCancel={props.onClose} isSending={props.report.isSending} />
    </form>
  );
}

/**
 * The corner "×" from the board (ReportDialog, CTO 24 Oct 2026): a 44 px round button whose
 * accessible name is "Close" / "Închide". Closing the native dialog fires its close event, so it
 * goes through the same path as Escape. The × is a plain close icon.
 *
 * @param props.label - the accessible name, in the page's language
 * @param props.onClick - closes the dialog
 * @returns the button
 */
function CloseButton(props: { label: string; onClick: () => void }) {
  return (
    <button
      type="button"
      aria-label={props.label}
      onClick={props.onClick}
      className="inline-flex size-11 flex-none cursor-pointer items-center justify-center rounded-full border-0 bg-transparent text-ink-muted hover:bg-ink/5 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-(--focus-ring)"
    >
      <CrossIcon size={20} />
    </button>
  );
}

/**
 * What a visitor reads instead of the form: reporting here needs an account, and the public form
 * doesn't (S1-E10-02).
 *
 * @returns the line with its two links
 */
function SignedOutLine() {
  const { t } = useTranslation('reporting');
  return (
    <p className="m-0 text-ink-muted">
      {t('dialog.signedOut')}{' '}
      <Link to="/sign-in" className="font-semibold text-link underline">
        {t('dialog.logIn')}
      </Link>{' '}
      {/* The public notice form takes reports from anyone, account or not. */}
      {t('dialog.orPublicForm')}{' '}
      <Link to="/report" className="font-semibold text-link underline">
        {t('dialog.publicForm')}
      </Link>
    </p>
  );
}

/**
 * Renders the dialog.
 *
 * @returns the <dialog>, open or closed as asked
 */
export function ReportDialog(props: ReportDialogProps) {
  const { t } = useTranslation('reporting');
  const dialogRef = useRef<HTMLDialogElement>(null);
  // Somebody can press × while the report is still on its way. The screen behind asks its questions
  // when the dialog closes, so it is told once more when the report has arrived: a reported request
  // goes away then too (S1-E3-24).
  const report = useReportItem(() => {
    if (dialogRef.current?.open !== true) props.onClose();
  });

  // Step 1: open and close the native dialog as the prop changes; forget the last send on close.
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (props.isOpen && !dialog.open) dialog.showModal();
    if (!props.isOpen && dialog.open) dialog.close();
  }, [props.isOpen]);

  /** Escape or a close call: tell the parent, and start fresh next time. */
  function handleClose() {
    report.reset();
    props.onClose();
  }

  return (
    <dialog
      ref={dialogRef}
      onClose={handleClose}
      aria-labelledby="report-dialog-title"
      className="m-auto w-[min(100%-32px,640px)] rounded-dialog border-0 bg-paper p-6 text-ink shadow-dialog backdrop:bg-ink/50"
    >
      {props.isOpen && (
        <div className="flex flex-col gap-6">
          <div className="flex items-start gap-3">
            <div className="flex min-w-0 flex-1 flex-col gap-2">
              <h2 id="report-dialog-title" className="m-0 type-heading text-ink-heading">
                {t(`dialog.title.${props.itemType}`)}
              </h2>
              {/* What is reported and that it stays anonymous, then the board's line on who reads it. */}
              <p className="m-0 type-body text-ink-muted">
                {t('dialog.anonymous', { item: props.itemLabel })} {t('dialog.aPersonReads')}
              </p>
            </div>
            <CloseButton label={t('dialog.close')} onClick={() => dialogRef.current?.close()} />
          </div>
          {/* "Is someone in danger right now?": the reader's country's helplines (S1-E10-13a). */}
          {report.receipt === null && <SafetyContactsBlock />}
          {report.receipt !== null && <ReportSent receipt={report.receipt} onClose={handleClose} />}
          {report.receipt === null && report.isSessionKnown && !report.isSignedIn && (
            <SignedOutLine />
          )}
          {report.receipt === null && report.isSignedIn && (
            <ReportForm {...props} onClose={handleClose} report={report} />
          )}
        </div>
      )}
    </dialog>
  );
}

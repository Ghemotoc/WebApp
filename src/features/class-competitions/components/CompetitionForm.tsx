/**
 * CompetitionForm: the form for a new class competition, or one nobody entered yet (bundle
 * CLASS-POINTS, part 2; stories S1-E8-15 criteria 1 to 4 and S1-E8-19; redrawn by BOOKS-8 part
 * 8b, board G11-CompetitionNew, user story 8.11; the new look, NEWLOOK-10).
 *
 * What it shows, in the settings layout of board G11 (SettingsColumns): the side column holds the
 * title, its line, a menu of the four boxes and "Criteria so far" with the total as the teacher
 * types; beside it four boxes: "Details" (the name, Starts and Ends, each a date and a time on the
 * teacher's own clock, CALM-7d), "Grading criteria" (the templates, the criteria and Save as
 * template), "How the winner is picked" and "What pupils see" (CompetitionPreview), then
 * "Open the competition", Cancel and the line on when criteria lock. The button says what is missing in
 * words (a name, or a criterion with a name and one outcome) instead of being greyed out (DoD);
 * the database checks everything again, dates included.
 * Who shows it: CompetitionFormPage. What it calls: useSaveCompetition →
 * save_class_competition(), which writes the class's log; CriteriaEditor, the template tools,
 * CompetitionPreview.
 */
import { type FormEvent, useState } from 'react';
import { Link, useNavigate } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { SettingsAnchorMenu } from '@/components/ui/SettingsAnchorMenu';
import { SettingsBox } from '@/components/ui/SettingsBox';
import { SettingsColumns } from '@/components/ui/SettingsColumns';

import type { Criterion, RunningCompetition } from '../api/classCompetitions';
import { useSaveCompetition } from '../hooks/useClassCompetitions';
import { defaultMomentFields, momentOf, savedMomentFields } from '../lib/competitionDates';
import { copiedCriteria, emptyCriterion, maxTotal } from '../lib/criteriaDraft';
import { useClassCompetitionsTranslation } from '../registerClassCompetitionsTranslations';

import { CompetitionDetailsFields, type CompetitionDetails } from './CompetitionDetailsFields';
import { CompetitionPreview } from './CompetitionPreview';
import { CriteriaEditor } from './CriteriaEditor';
import { SaveAsTemplate, TemplatePicker } from './CriteriaTemplateTools';

/** What the form needs. */
export interface CompetitionFormProps {
  /** The class's address and name, and its teacher's name for the preview. */
  slug: string;
  className: string;
  teacherName: string;
  grade: number;
  areWinnersAllowed: boolean;
  /** The competition to change, or null for a new one. */
  current: RunningCompetition | null;
}

/** The ids of the form's four boxes, which the side menu links to. */
const boxIds = {
  details: 'competition-details',
  criteria: 'competition-criteria',
  winner: 'competition-winner',
  preview: 'competition-preview-box',
} as const;

/**
 * What is missing before the competition can open, as locale keys (user story 8.11: "needs a
 * name, dates and at least one criterion with one outcome").
 *
 * @param details - the name and moments typed so far
 * @param criteria - the criteria typed so far
 * @returns the keys of what is missing, empty when nothing is
 */
function missingParts(details: CompetitionDetails, criteria: Criterion[]): string[] {
  const missing: string[] = [];
  if (details.name.trim() === '') missing.push('form.missingName');
  const hasOne = criteria.some(
    (criterion) =>
      criterion.label.trim() !== '' && criterion.outcomes.some((outcome) => outcome.trim() !== ''),
  );
  if (!hasOne) missing.push('form.missingCriterion');
  return missing;
}

/**
 * "How the winner is picked" (board G11): its box with the rules and what the class's grade
 * changes.
 *
 * @returns the box
 */
function WinnerRules(props: { className: string; grade: number; areWinnersAllowed: boolean }) {
  const { t } = useClassCompetitionsTranslation();
  const gradeKey = props.areWinnersAllowed ? 'form.winnerGrade' : 'form.winnerGradeLow';
  return (
    <SettingsBox id={boxIds.winner} heading={t('form.winnerTitle')}>
      <div className="flex flex-col gap-2">
        <p className="m-0 type-body text-ink">{t('form.winnerBody')}</p>
        <p className="m-0 type-meta text-ink-muted">
          {t(gradeKey, { name: props.className, grade: props.grade })}
        </p>
      </div>
    </SettingsBox>
  );
}

/**
 * "Grading criteria" (board G11): its box with the templates, the editor and Save as template.
 *
 * @returns the box
 */
function CriteriaSection(props: {
  slug: string;
  criteria: Criterion[];
  onChange: (criteria: Criterion[]) => void;
}) {
  const { t } = useClassCompetitionsTranslation();
  return (
    <SettingsBox
      id={boxIds.criteria}
      heading={t('form.criteriaHeading')}
      hint={t('form.criteriaHint')}
    >
      <TemplatePicker
        slug={props.slug}
        onUse={(template) => props.onChange(copiedCriteria(template.criteria))}
      />
      <CriteriaEditor idPrefix="competition" criteria={props.criteria} onChange={props.onChange} />
      <SaveAsTemplate criteria={props.criteria} />
    </SettingsBox>
  );
}

/**
 * The side column (board G11): the title, its line, the menu of the boxes and "Criteria so far",
 * whose total follows what is typed.
 *
 * @returns the side column's parts
 */
function CompetitionSide({ title, criteria }: { title: string; criteria: Criterion[] }) {
  const { t } = useClassCompetitionsTranslation();
  const named = criteria.filter((criterion) => criterion.label.trim() !== '').length;
  return (
    <>
      <header className="flex flex-col gap-2">
        <h1 className="m-0 type-display text-ink-heading">{title}</h1>
        <p className="m-0 type-meta text-ink-muted">{t('form.lead')}</p>
      </header>
      <SettingsAnchorMenu
        label={title}
        anchors={[
          { id: boxIds.details, label: t('form.detailsTitle') },
          { id: boxIds.criteria, label: t('form.criteriaHeading') },
          { id: boxIds.winner, label: t('form.winnerTitle') },
          { id: boxIds.preview, label: t('form.previewTitle') },
        ]}
      />
      <section
        aria-labelledby="criteria-so-far"
        className="flex flex-col gap-1 rounded-card border border-border bg-paper p-5"
      >
        <h2 id="criteria-so-far" className="m-0 type-label font-semibold text-ink-heading">
          {t('form.soFarTitle')}
        </h2>
        <p className="m-0 type-subheading text-ink-heading" aria-live="polite">
          {t('form.soFarTotal', { total: maxTotal(criteria), count: named })}
        </p>
        <p className="m-0 type-meta text-ink-muted">{t('form.soFarNote')}</p>
      </section>
    </>
  );
}

/**
 * "What pupils see" (board G11): its box with the panel drawn from what is typed.
 *
 * @returns the box
 */
function PreviewBox(props: {
  details: CompetitionDetails;
  criteria: Criterion[];
  teacherName: string;
  areWinnersAllowed: boolean;
}) {
  const { t } = useClassCompetitionsTranslation();
  return (
    <SettingsBox id={boxIds.preview} heading={t('form.previewTitle')} hint={t('form.previewHint')}>
      <CompetitionPreview
        name={props.details.name}
        startsAt={momentOf(props.details.starts)}
        endsAt={momentOf(props.details.ends)}
        criteria={props.criteria}
        teacherName={props.teacherName}
        areWinnersAllowed={props.areWinnersAllowed}
      />
    </SettingsBox>
  );
}

/**
 * Under the form: what is missing or why the database refused, then "Open the competition" and
 * Cancel.
 *
 * @returns the live region and the buttons
 */
function FormFooter(props: {
  slug: string;
  missing: string[];
  failure: string | null;
  isRunning: boolean;
  isNew: boolean;
}) {
  const { t } = useClassCompetitionsTranslation();
  return (
    <>
      <div aria-live="polite">
        {props.missing.length > 0 && (
          <Notice tone="error">{props.missing.map((key) => t(key)).join(' ')}</Notice>
        )}
        {props.failure !== null && <Notice tone="error">{t(`failures.${props.failure}`)}</Notice>}
      </div>
      <div className="flex flex-col gap-3 border-t border-hairline pt-4">
        <ButtonRow>
          <Button type="submit" disabled={props.isRunning}>
            {t(props.isNew ? 'form.submitNew' : 'form.submitEdit')}
          </Button>
          <Link to={`/spaces/${props.slug}`} className={buttonClassName({ variant: 'secondary' })}>
            {t('form.cancel')}
          </Link>
        </ButtonRow>
        <p className="m-0 type-meta text-ink-muted">{t('form.lockNote')}</p>
      </div>
    </>
  );
}

/**
 * The details the form starts with: empty with default moments for a new competition, or the
 * saved ones.
 *
 * @param current - the competition to change, or null
 * @returns the name and the two moments
 */
function startingDetails(current: RunningCompetition | null): CompetitionDetails {
  if (current === null) return { name: '', ...defaultMomentFields(new Date()) };
  return { name: current.name, ...savedMomentFields(current.startsAt, current.endsAt) };
}

/**
 * Renders the form in its two columns.
 *
 * @returns the form
 */
export function CompetitionForm(props: CompetitionFormProps) {
  const { slug, current } = props;
  const { t } = useClassCompetitionsTranslation();
  const title = t(current === null ? 'form.titleNew' : 'form.titleEdit');
  const navigate = useNavigate();
  const saver = useSaveCompetition();
  const [details, setDetails] = useState(() => startingDetails(current));
  const [criteria, setCriteria] = useState(() =>
    current === null ? [emptyCriterion()] : current.criteria,
  );
  const [wasSent, setWasSent] = useState(false);
  const missing = wasSent ? missingParts(details, criteria) : [];

  /** Says what is missing, or saves the competition and goes back to the class page. */
  async function save(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setWasSent(true);
    if (missingParts(details, criteria).length > 0) return;
    // A date and time that isn't real goes as null; the database answers competition:dates.
    const request = {
      slug,
      competitionId: current?.id ?? null,
      name: details.name,
      startsAt: momentOf(details.starts),
      endsAt: momentOf(details.ends),
      criteria,
    };
    const saved = await saver.save(request).catch(() => undefined);
    if (saved !== undefined) await navigate(`/spaces/${slug}`);
  }

  return (
    <form noValidate onSubmit={save}>
      <SettingsColumns side={<CompetitionSide title={title} criteria={criteria} />}>
        <SettingsBox
          id={boxIds.details}
          heading={t('form.detailsTitle')}
          hint={t('form.detailsHint')}
        >
          <CompetitionDetailsFields details={details} onChange={setDetails} />
        </SettingsBox>
        <CriteriaSection slug={slug} criteria={criteria} onChange={setCriteria} />
        <WinnerRules
          className={props.className}
          grade={props.grade}
          areWinnersAllowed={props.areWinnersAllowed}
        />
        <PreviewBox
          details={details}
          criteria={criteria}
          teacherName={props.teacherName}
          areWinnersAllowed={props.areWinnersAllowed}
        />
        <FormFooter
          slug={slug}
          missing={missing}
          failure={saver.failure?.failure ?? null}
          isRunning={saver.isRunning}
          isNew={current === null}
        />
      </SettingsColumns>
    </form>
  );
}

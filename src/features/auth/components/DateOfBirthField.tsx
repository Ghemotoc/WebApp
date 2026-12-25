/**
 * DateOfBirthField: the full date of birth as three boxes, Day, Month and Year (DOB-1; boards
 * H01d, H01e and H17, canvas Version 40 copy; Robert, 9 Dec 2026: a full date of birth for everyone).
 *
 * Board values (kit `.dob`, `.dobrow`, `.dobp`): a fieldset whose legend is "Date of birth" with the
 * 24 px "i" after it ("Ratings use it to show stories for the age. Nobody else sees it.", V78), then one row of a 88 px
 * day box, the month drop-down filling the middle and a 112 px year box, 12 px apart, each with
 * its small word above it. Under the row the board's line "A false date of birth closes the
 * account." always shows; a page adds its own lines (the parent step, the age check) as children.
 * The boxes use the browser's birthday autofill names (bday-day, bday-month, bday-year).
 * Who uses it: SignUpForm (src/features/auth/components/) and FinishAccountPage
 * (src/features/finish-account/).
 * What it calls: monthNames (lib/monthNames.ts) and InfoTooltip's fact "i".
 */
import type { ReactNode } from 'react';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { useAuthTranslation } from '@/features/auth/registerAuthTranslations';

import { monthNames } from '../lib/monthNames';

/** The three boxes' values, as typed: the month is '1' to '12', or '' while none is chosen. */
export interface BirthDateParts {
  birthDay: string;
  birthMonth: string;
  birthYear: string;
}

/** What the field needs. */
interface DateOfBirthFieldProps {
  /** Makes the ids unique on the page ("sign-up", "finish-account"). */
  idPrefix: string;
  value: BirthDateParts;
  /** A translation key for what is wrong, or undefined. */
  problem?: string;
  onChange: (part: keyof BirthDateParts, value: string) => void;
  /** Lines under the board's "false date" line, such as the parent step. */
  children?: ReactNode;
}

/** One box with its small word above it (kit `.dobp`). */
function DatePart({
  label,
  htmlFor,
  children,
}: {
  label: string;
  htmlFor: string;
  children: ReactNode;
}) {
  return (
    <div className="flex min-w-0 flex-col gap-1">
      <label htmlFor={htmlFor} className="type-meta text-ink-muted">
        {label}
      </label>
      {children}
    </div>
  );
}

/** What every box shares: the ids that describe it and whether it holds a problem. */
interface BoxLinks {
  describedBy: string;
  isInvalid: true | undefined;
}

/**
 * A typed box for the day or the year: numbers only (anything else is dropped as it is typed).
 *
 * @returns the input
 */
function NumberBox({
  id,
  autoComplete,
  maxLength,
  value,
  links,
  onChange,
}: {
  id: string;
  autoComplete: 'bday-day' | 'bday-year';
  maxLength: number;
  value: string;
  links: BoxLinks;
  onChange: (value: string) => void;
}) {
  return (
    <input
      id={id}
      inputMode="numeric"
      autoComplete={autoComplete}
      maxLength={maxLength}
      value={value}
      aria-describedby={links.describedBy}
      aria-invalid={links.isInvalid}
      onChange={(event) => onChange(event.target.value.replace(/\D/g, ''))}
      className="field-box h-12 w-full px-3 font-body type-body sm:px-4"
    />
  );
}

/**
 * The month drop-down, its names in the page language, with the shared chevron.
 *
 * @returns the select inside its chevron wrapper
 */
function MonthBox({
  id,
  value,
  links,
  onChange,
}: {
  id: string;
  value: string;
  links: BoxLinks;
  onChange: (value: string) => void;
}) {
  const { t, i18n } = useAuthTranslation();
  return (
    <span className="relative flex w-full items-center">
      <select
        id={id}
        autoComplete="bday-month"
        value={value}
        aria-describedby={links.describedBy}
        aria-invalid={links.isInvalid}
        onChange={(event) => onChange(event.target.value)}
        className="field-box h-12 w-full cursor-pointer appearance-none pr-9 pl-3 font-body sm:pl-4 type-body"
      >
        <option value="">{t('signUp.birthDate.monthPlaceholder')}</option>
        {monthNames(i18n.language).map((name, index) => (
          <option key={name} value={String(index + 1)}>
            {name}
          </option>
        ))}
      </select>
      <ChevronDownIcon className="pointer-events-none absolute top-1/2 right-3.5 -translate-y-1/2 text-ink" />
    </span>
  );
}

/**
 * What every box points at: the "i" always, the problem too when there is one.
 *
 * @returns the described-by ids and the invalid mark
 */
function boxLinks(whyId: string, errorId: string, problem: string | undefined): BoxLinks {
  if (problem === undefined) return { describedBy: whyId, isInvalid: undefined };
  return { describedBy: `${whyId} ${errorId}`, isInvalid: true };
}

/**
 * The group's legend, "Date of birth", with its fact "i". The tip opens from the legend's left
 * edge (opensFromRow), so it fits a 390 px screen.
 *
 * @param props.whyId - the tooltip's id, which the day, month and year boxes point to
 * @returns the legend
 */
function BirthDateLegend({ whyId }: { whyId: string }) {
  const { t } = useAuthTranslation();
  return (
    <legend className="relative mb-2 flex items-center gap-2 p-0 type-label font-semibold text-ink-heading">
      {t('signUp.birthDate.label')}
      <InfoTooltip
        tooltipId={whyId}
        buttonLabel={t('signUp.birthDate.why')}
        text={t('signUp.birthDate.tooltip')}
        isFact
        opensFromRow
      />
    </legend>
  );
}

/**
 * Renders the fieldset.
 *
 * @returns the legend with its "i", the three boxes, the lines and any problem
 */
export function DateOfBirthField({
  idPrefix,
  value,
  problem,
  onChange,
  children,
}: DateOfBirthFieldProps) {
  const { t } = useAuthTranslation();
  const whyId = `${idPrefix}-birth-date-why`;
  const errorId = `${idPrefix}-birth-date-error`;
  const links = boxLinks(whyId, errorId, problem);
  return (
    <fieldset className="relative m-0 flex min-w-0 flex-col gap-2 border-0 p-0">
      <BirthDateLegend whyId={whyId} />
      {/* Narrow day and year boxes on phones, so the longest month ("September", "septembrie") shows
          whole (S1-E3-19). */}
      <div className="grid grid-cols-[52px_minmax(0,1fr)_72px] gap-2 sm:grid-cols-[88px_minmax(0,1fr)_112px] sm:gap-3">
        <DatePart label={t('signUp.birthDate.day')} htmlFor={`${idPrefix}-birth-day`}>
          <NumberBox
            id={`${idPrefix}-birth-day`}
            autoComplete="bday-day"
            maxLength={2}
            value={value.birthDay}
            links={links}
            onChange={(typed) => onChange('birthDay', typed)}
          />
        </DatePart>
        <DatePart label={t('signUp.birthDate.month')} htmlFor={`${idPrefix}-birth-month`}>
          <MonthBox
            id={`${idPrefix}-birth-month`}
            value={value.birthMonth}
            links={links}
            onChange={(chosen) => onChange('birthMonth', chosen)}
          />
        </DatePart>
        <DatePart label={t('signUp.birthDate.year')} htmlFor={`${idPrefix}-birth-year`}>
          <NumberBox
            id={`${idPrefix}-birth-year`}
            autoComplete="bday-year"
            maxLength={4}
            value={value.birthYear}
            links={links}
            onChange={(typed) => onChange('birthYear', typed)}
          />
        </DatePart>
      </div>
      <p className="m-0 type-meta text-ink-muted">{t('signUp.birthDate.falseDate')}</p>
      {children}
      <FieldProblem id={errorId} isShown={problem !== undefined}>
        {problem === undefined ? null : t(problem)}
      </FieldProblem>
    </fieldset>
  );
}

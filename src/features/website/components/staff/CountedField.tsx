/**
 * CountedField: a CMS text field with a character counter (story S1-E11-06 criterion 5;
 * architecture 1.8.6 step 2: "character counters are announced to screen readers").
 *
 * The counter sits under the field and is linked with aria-describedby, so a screen reader reads
 * "12 of 50 characters" with the field. Over the limit, or empty when required, the counter turns
 * red and the field is marked invalid; a problem the server named shows the same way.
 * A field may also carry an aim, the length search results show best (SEO-META-1: titles 50 to 60
 * characters, descriptions 150 to 160): the counter then says so, and turns bold outside it as a
 * guide, never a block.
 * A field without a limit has no counter: the texts of a writing guide (S1-E11-125).
 * Who uses it: every website editor.
 */
import { useTranslation } from 'react-i18next';

import { TextInput } from '@/components/ui/TextInput';
import { Textarea } from '@/components/ui/Textarea';
import { cn } from '@/lib/utils';

/** What a field needs. */
export interface CountedFieldProps {
  id: string;
  label: string;
  value: string;
  /** The longest length; left out, the field takes any length and shows no counter. */
  limit?: number;
  onChange: (value: string) => void;
  /** A problem word from the server ("empty", "too_long", "broken_link"), or null. */
  serverProblem?: string | null;
  isMultiline?: boolean;
  /** The language of the text, when it differs from the interface. */
  lang?: string;
  hint?: string;
  rows?: number;
  /** The length that reads best, as a guide; outside it the counter turns bold. */
  aim?: { shortest: number; longest: number };
}

/**
 * The counter's words and colour: the limit, or the aim when the field has one.
 *
 * @returns the words and the colour class, or null for a field without a limit
 */
function counterOf(
  t: (key: string, values: Record<string, number>) => string,
  field: {
    value: string;
    limit: number | undefined;
    problem: string | null;
    aim: CountedFieldProps['aim'];
  },
): { words: string; colour: string } | null {
  const { value, limit, problem, aim } = field;
  if (limit === undefined) return null;
  if (problem !== null)
    return { words: t('counter', { used: value.length, limit }), colour: 'text-destructive' };
  if (aim === undefined)
    return { words: t('counter', { used: value.length, limit }), colour: 'text-ink-muted' };
  // An empty field keeps the automatic words, so it is never off the aim.
  const isOnAim =
    value.length === 0 || (value.length >= aim.shortest && value.length <= aim.longest);
  return {
    words: t('counterAim', { used: value.length, shortest: aim.shortest, longest: aim.longest }),
    colour: isOnAim ? 'text-ink-muted' : 'font-bold text-ink-heading',
  };
}

/**
 * The ids that describe a field: its hint, its error and its counter, in that order.
 *
 * @param id - the field's id
 * @param hasHint - whether the field has a hint
 * @param hasError - whether the field shows an error
 * @param hasCounter - whether the field has a counter
 * @returns the space-separated ids for aria-describedby, or undefined when there are none
 */
function describedByOf(
  id: string,
  hasHint: boolean,
  hasError: boolean,
  hasCounter: boolean,
): string | undefined {
  const ids: string[] = [];
  if (hasHint) ids.push(`${id}-hint`);
  if (hasError) ids.push(`${id}-error`);
  if (hasCounter) ids.push(`${id}-counter`);
  return ids.length === 0 ? undefined : ids.join(' ');
}

/**
 * The field's problem: the one the server named, or "too_long" when the text is over the limit.
 *
 * @returns the problem word, or null when the field is fine
 */
function problemOf(
  serverProblem: string | null,
  value: string,
  limit: number | undefined,
): string | null {
  if (serverProblem !== null) return serverProblem;
  return limit !== undefined && value.length > limit ? 'too_long' : null;
}

/**
 * Renders the field and its counter.
 *
 * @returns the field group
 */
export function CountedField({
  id,
  label,
  value,
  limit,
  onChange,
  serverProblem = null,
  isMultiline = false,
  lang,
  hint,
  rows = 4,
  aim,
}: CountedFieldProps) {
  const { t } = useTranslation('websiteAdmin');
  // Step 1: the server's problem wins; otherwise the field is only wrong when it is too long.
  const problem = problemOf(serverProblem, value, limit);
  const errorMessage =
    problem === null
      ? undefined
      : t(`problems.${problem}`, { defaultValue: t('problems.invalid') });
  // Step 2: the field's description is its hint, its error and its counter.
  const hasError = errorMessage !== undefined;
  const describedBy = describedByOf(id, hint !== undefined, hasError, limit !== undefined);
  // Step 3: the counter: the limit, or the aim when the field has one; none without a limit.
  const counter = counterOf(t, { value, limit, problem, aim });
  const shared = {
    id,
    label,
    value,
    lang,
    hint,
    'aria-describedby': describedBy,
    'aria-invalid': problem === null ? undefined : true,
  };
  return (
    <div className="flex min-w-0 flex-col gap-1">
      {isMultiline ? (
        <>
          <Textarea {...shared} rows={rows} onChange={(event) => onChange(event.target.value)} />
          {errorMessage !== undefined && (
            <p id={`${id}-error`} className="m-0 type-body text-destructive">
              {errorMessage}
            </p>
          )}
        </>
      ) : (
        <TextInput
          {...shared}
          errorMessage={errorMessage}
          onChange={(event) => onChange(event.target.value)}
        />
      )}
      {counter !== null && (
        <span id={`${id}-counter`} className={cn('type-meta', counter.colour)}>
          {counter.words}
        </span>
      )}
    </div>
  );
}

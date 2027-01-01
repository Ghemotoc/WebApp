/**
 * TimerPanel: sets the timer (story S1-E3-30; boards D29, D29b and D29c).
 *
 * Countdown or Stopwatch; the minutes, with 25 filled in (countdown only); the word target, which
 * may stay empty; "Sound at the end", off (countdown only); and Start, a quiet button, because
 * Publish chapter is the page's one raspberry button. Start is never gray: pressed with a wrong
 * number, it says what to write under the fields and puts the focus in the field.
 * Who uses it: TimerButton. What it calls: readMinutes and readWordTarget.
 */
import { useState, type FormEvent } from 'react';

import { Button } from '@/components/ui/Button';
import { FieldProblem } from '@/components/ui/FieldProblem';
import { SegmentedControl } from '@/components/ui/SegmentedControl';
import { TextInput } from '@/components/ui/TextInput';

import type { TimerSettings } from '../lib/timerClock';
import { readMinutes, readWordTarget } from '../lib/timerFields';
import { useTimerTranslation } from '../registerWritingTimerTranslations';

const minutesId = 'writing-timer-minutes';
const targetId = 'writing-timer-target';
const problemId = 'writing-timer-problem';

/** Which field holds a number the timer can't use. */
type WrongField = 'minutes' | 'target';

/** What the writer typed, as text until Start. */
interface TypedSettings {
  kind: TimerSettings['kind'];
  minutes: string;
  target: string;
  hasSound: boolean;
}

/** The typed settings as the timer needs them, or the first field that is wrong. */
function readSettings(typed: TypedSettings): TimerSettings | WrongField {
  const minutes = typed.kind === 'countdown' ? readMinutes(typed.minutes) : 0;
  if (minutes === null) return 'minutes';
  const wordTarget = readWordTarget(typed.target);
  if (wordTarget === 'wrong') return 'target';
  return { kind: typed.kind, minutes, wordTarget, hasSound: typed.hasSound };
}

/** One number field; the message about it stands under both fields, as board D29c draws it. */
function NumberField(props: {
  id: string;
  label: string;
  value: string;
  placeholder?: string;
  isWrong: boolean;
  onChange: (value: string) => void;
}) {
  return (
    <TextInput
      id={props.id}
      label={props.label}
      value={props.value}
      placeholder={props.placeholder}
      inputMode="numeric"
      autoComplete="off"
      maxLength={6}
      className="h-11 w-full min-w-0"
      aria-invalid={props.isWrong || undefined}
      aria-describedby={props.isWrong ? problemId : undefined}
      onChange={(event) => props.onChange(event.target.value)}
    />
  );
}

/** The Minutes field (countdown only) beside the Word target field, and what is wrong with them. */
function NumberFields(props: {
  typed: TypedSettings;
  wrongField: WrongField | null;
  onChange: (change: Partial<TypedSettings>) => void;
}) {
  const { t } = useTimerTranslation();
  const { typed, wrongField, onChange } = props;
  return (
    <div className="flex flex-col gap-2">
      <div className="grid grid-cols-2 items-end gap-3">
        {typed.kind === 'countdown' && (
          <NumberField
            id={minutesId}
            label={t('minutes')}
            value={typed.minutes}
            isWrong={wrongField === 'minutes'}
            onChange={(minutes) => onChange({ minutes })}
          />
        )}
        <NumberField
          id={targetId}
          label={t('wordTarget')}
          value={typed.target}
          placeholder={t('optional')}
          isWrong={wrongField === 'target'}
          onChange={(target) => onChange({ target })}
        />
      </div>
      <FieldProblem id={problemId} isShown={wrongField !== null}>
        {t(wrongField === 'target' ? 'targetProblem' : 'minutesProblem')}
      </FieldProblem>
    </div>
  );
}

/** "Sound at the end": off until the writer ticks it. */
function SoundTick(props: { isOn: boolean; onChange: (isOn: boolean) => void }) {
  const { t } = useTimerTranslation();
  return (
    <label className="flex min-h-6 cursor-pointer items-center gap-3 type-body text-ink">
      <input
        type="checkbox"
        checked={props.isOn}
        onChange={(event) => props.onChange(event.target.checked)}
        className="size-5 flex-none cursor-pointer accent-primary"
      />
      {t('sound')}
    </label>
  );
}

/**
 * Renders the panel's form.
 *
 * @param props.onStart - starts the timer with these settings
 * @returns the form
 */
export function TimerPanel({ onStart }: { onStart: (settings: TimerSettings) => void }) {
  const { t } = useTimerTranslation();
  const [typed, setTyped] = useState<TypedSettings>({
    kind: 'countdown',
    minutes: '25',
    target: '',
    hasSound: false,
  });
  const [wrongField, setWrongField] = useState<WrongField | null>(null);

  /** Keeps a change; the message goes away until the next press. */
  function change(newValues: Partial<TypedSettings>) {
    setTyped((before) => ({ ...before, ...newValues }));
    setWrongField(null);
  }

  /** Starts the timer, or says which number is wrong and goes to its field. */
  function submit(event: FormEvent) {
    event.preventDefault();
    const settings = readSettings(typed);
    if (typeof settings !== 'string') {
      onStart(settings);
      return;
    }
    setWrongField(settings);
    document.getElementById(settings === 'minutes' ? minutesId : targetId)?.focus();
  }

  return (
    <form noValidate onSubmit={submit} className="flex flex-col gap-4">
      <SegmentedControl
        legend={t('button')}
        isLegendVisible={false}
        name="writing-timer-kind"
        isFullWidth
        options={[
          { value: 'countdown', label: t('countdown') },
          { value: 'stopwatch', label: t('stopwatch') },
        ]}
        value={typed.kind}
        onChange={(kind) => change({ kind })}
      />
      <NumberFields typed={typed} wrongField={wrongField} onChange={change} />
      {typed.kind === 'countdown' && (
        <SoundTick isOn={typed.hasSound} onChange={(hasSound) => change({ hasSound })} />
      )}
      <Button type="submit" variant="secondary" className="self-start">
        {t('start')}
      </Button>
      <p className="m-0 type-meta text-ink-muted">{t('closing')}</p>
    </form>
  );
}

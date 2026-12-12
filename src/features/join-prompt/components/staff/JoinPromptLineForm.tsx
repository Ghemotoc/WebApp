/**
 * JoinPromptLineForm: the form on Staff › Website › Join prompt for one promotion line (board
 * A19's note: "staff-edited copy with an end date"): its language, its words (at most 120
 * characters, one line under the join prompt's text), when it starts and when it ends.
 *
 * Leaving the start empty starts it now; leaving the end empty shows it until it is taken off.
 * Who shows it: JoinPromptTab. What it calls: useInterfaceLanguages and the onSave it is given.
 */
import { useState, type FormEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { DateTimeField, type DateTimeValue } from '@/components/ui/DateTimeField';
import { Select } from '@/components/ui/Select';
import { Textarea } from '@/components/ui/Textarea';
import { useInterfaceLanguages } from '@/features/website/hooks/useInterfaceLanguages';
import { languageNameIn } from '@/lib/language-names';
import { localFieldsFor, localTimeToInstant } from '@/lib/local-time';

import {
  longestPromotionLine,
  type JoinPromptPromotion,
  type JoinPromptPromotionDraft,
} from '../../api/joinPromptAdmin';

/** What the form hands back: the tab adds the place it edits (PLANS-1). */
export type LineFormDraft = Omit<JoinPromptPromotionDraft, 'placement'>;

/** What the form needs. */
interface JoinPromptLineFormProps {
  /** The line being changed, or null for a new one. */
  editing: JoinPromptPromotion | null;
  isBusy: boolean;
  onSave: (draft: LineFormDraft) => void;
  onCancel: () => void;
}

const noMoment: DateTimeValue = { date: '', time: '' };

/**
 * The boxes' value for a saved moment, or empty boxes.
 *
 * @param instant - an ISO date and time, or null
 * @returns the date and time boxes
 */
function fieldsFor(instant: string | null): DateTimeValue {
  return instant === null ? noMoment : localFieldsFor(new Date(instant));
}

/**
 * The moment typed, or null when the date box is empty (the time alone means nothing).
 *
 * @param value - the date and time boxes
 * @returns the moment or null
 */
function momentOf(value: DateTimeValue): Date | null {
  if (value.date === '') return null;
  return localTimeToInstant(value.date, value.time === '' ? '00:00' : value.time);
}

/**
 * The form's state and its submit: the language, the words, the two moments and whether the
 * words were found missing on Save.
 *
 * @param editing - the line being changed, or null
 * @param onSave - called with the draft when the words are there
 * @returns the fields, their setters and submit
 */
function useLineDraft(editing: JoinPromptPromotion | null, onSave: (draft: LineFormDraft) => void) {
  const [languageCode, setLanguageCode] = useState(editing?.languageCode ?? 'en');
  const [words, setWords] = useState(editing?.words ?? '');
  const [showsFrom, setShowsFrom] = useState(fieldsFor(editing?.showsFrom ?? null));
  const [endsAt, setEndsAt] = useState(fieldsFor(editing?.endsAt ?? null));
  const [isWordsMissing, setIsWordsMissing] = useState(false);

  const submit = (event: FormEvent) => {
    event.preventDefault();
    // An empty line says what is missing beside the box (design books item 9).
    if (words.trim() === '') {
      setIsWordsMissing(true);
      document.getElementById('join-prompt-words')?.focus();
      return;
    }
    onSave({
      id: editing?.id ?? null,
      languageCode,
      words: words.trim(),
      showsFrom: momentOf(showsFrom),
      endsAt: momentOf(endsAt),
    });
  };
  const changeWords = (typed: string) => {
    setWords(typed);
    setIsWordsMissing(false);
  };
  return {
    languageCode,
    setLanguageCode,
    words,
    changeWords,
    showsFrom,
    setShowsFrom,
    endsAt,
    setEndsAt,
    isWordsMissing,
    submit,
  };
}

/**
 * The two moments: when the line starts showing and when it ends.
 *
 * @returns the two date and time fields
 */
function LineMoments(props: {
  showsFrom: DateTimeValue;
  endsAt: DateTimeValue;
  onShowsFromChange: (value: DateTimeValue) => void;
  onEndsAtChange: (value: DateTimeValue) => void;
}) {
  const { t } = useTranslation('websiteAdmin');
  return (
    <>
      <DateTimeField
        id="join-prompt-from"
        value={props.showsFrom}
        onChange={props.onShowsFromChange}
        dateLabel={t('joinPrompt.showsFromDate')}
        timeLabel={t('joinPrompt.showsFromTime')}
        note={t('joinPrompt.showsFromNote')}
      />
      <DateTimeField
        id="join-prompt-until"
        value={props.endsAt}
        onChange={props.onEndsAtChange}
        dateLabel={t('joinPrompt.endsDate')}
        timeLabel={t('joinPrompt.endsTime')}
        note={t('joinPrompt.endsNote')}
      />
    </>
  );
}

/**
 * Renders the form.
 *
 * @returns the form
 */
export function JoinPromptLineForm({ editing, isBusy, onSave, onCancel }: JoinPromptLineFormProps) {
  const { t, i18n } = useTranslation('websiteAdmin');
  const languages = useInterfaceLanguages();
  const draft = useLineDraft(editing, onSave);
  const isNew = editing === null;
  return (
    <form onSubmit={draft.submit} className="flex flex-col gap-4" noValidate>
      <h3 className="m-0 type-subheading text-ink-heading">
        {t(isNew ? 'joinPrompt.newHeading' : 'joinPrompt.editHeading')}
      </h3>
      <Select
        id="join-prompt-language"
        label={t('joinPrompt.language')}
        isLabelVisible
        placement="form"
        value={draft.languageCode}
        onChange={draft.setLanguageCode}
        options={languages.map((code) => ({
          value: code,
          label: languageNameIn(code, i18n.language),
        }))}
      />
      <Textarea
        id="join-prompt-words"
        label={t('joinPrompt.words')}
        hint={t('joinPrompt.wordsHint', { count: longestPromotionLine })}
        maxLength={longestPromotionLine}
        rows={2}
        value={draft.words}
        onChange={(event) => draft.changeWords(event.target.value)}
        errorMessage={draft.isWordsMissing ? t('joinPrompt.missingWords') : undefined}
      />
      <LineMoments
        showsFrom={draft.showsFrom}
        endsAt={draft.endsAt}
        onShowsFromChange={draft.setShowsFrom}
        onEndsAtChange={draft.setEndsAt}
      />
      <ButtonRow>
        <Button type="submit" disabled={isBusy}>
          {t('joinPrompt.save')}
        </Button>
        {!isNew && (
          <Button type="button" variant="secondary" onClick={onCancel}>
            {t('joinPrompt.cancel')}
          </Button>
        )}
      </ButtonRow>
    </form>
  );
}

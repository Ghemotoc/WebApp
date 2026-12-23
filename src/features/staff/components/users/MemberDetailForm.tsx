/**
 * MemberDetailForm: the small form under one detail's Change button in the "Member details" panel
 * (bundle ADMIN-EDIT): the new value (a text field, the bio box, drop-downs for the country
 * (with its province or state, REGION-1) and the language, a date box for the date of birth, DOB-1; nothing for the avatar, which goes
 * back to the initials), then the reason and
 * the confirm and Cancel buttons.
 *
 * Who shows it: MemberDetails. What it calls: onSave(change), which useMemberDetails sends to the
 * database. The reason goes to the audit log and is quoted in the member's notice, so the
 * explanation says so before staff write it.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { DateTimeField } from '@/components/ui/DateTimeField';
import { Select, type SelectOption } from '@/components/ui/Select';
import { Textarea } from '@/components/ui/Textarea';
import { TextInput } from '@/components/ui/TextInput';
import { ReasonForm } from '@/features/moderation/components/ReasonForm';
import { interfaceLanguages } from '@/schemas/interfaceLanguages';

import type { MemberDetailChange, MemberDetailName } from '../../api/memberDetails';

import { ageFromDate } from '../../lib/ageFromDate';

import { MemberCountryField } from './MemberCountryField';

/** What the form needs. */
export interface MemberDetailFormProps {
  detail: MemberDetailName;
  /** The value today, which the field starts with (empty for the avatar). */
  currentValue: string;
  isBusy: boolean;
  onSave: (change: MemberDetailChange) => Promise<unknown>;
  onCancel: () => void;
}

/**
 * The interface languages, each named in itself so staff recognise it ("Svenska").
 * The database refuses a language that isn't open yet.
 *
 * @returns the options
 */
function languageOptions(): SelectOption[] {
  return interfaceLanguages.map((code) => ({
    value: code,
    label: new Intl.DisplayNames([code], { type: 'language' }).of(code) ?? code,
  }));
}

/** What the value field needs. */
interface ValueFieldProps {
  detail: MemberDetailName;
  value: string;
  onChange: (value: string) => void;
}

/**
 * The field for the new value, by detail.
 *
 * @returns the field, or null for the avatar
 */
function ValueField({ detail, value, onChange }: ValueFieldProps) {
  const { t } = useTranslation('staff');
  const id = `member-detail-${detail}`;
  const label = t('users.details.newValue');
  if (detail === 'avatar') return null;
  // The date of birth: one date box, typed fresh (the saved date is never shown to staff).
  // The age it gives shows under it, so a slip in the year is seen before it is saved (S1-E2-28).
  if (detail === 'birth_date') {
    const age = ageFromDate(value);
    return (
      <DateTimeField
        id={id}
        isDateOnly
        dateLabel={t('users.details.birthDateNewValue')}
        note={age === null ? undefined : t('users.details.birthDateAge', { age })}
        value={{ date: value, time: '' }}
        onChange={(typed) => onChange(typed.date)}
      />
    );
  }
  if (detail === 'bio') {
    return (
      <Textarea
        id={id}
        label={label}
        rows={4}
        maxLength={300}
        value={value}
        onChange={(event) => onChange(event.target.value)}
      />
    );
  }
  if (detail === 'country') {
    return <MemberCountryField id={id} label={label} value={value} onChange={onChange} />;
  }
  if (detail === 'locale') {
    return (
      <Select
        id={id}
        label={label}
        isLabelVisible
        placement="form"
        value={value}
        onChange={onChange}
        options={languageOptions()}
      />
    );
  }
  return (
    <TextInput
      id={id}
      label={label}
      value={value}
      onChange={(event) => onChange(event.target.value)}
    />
  );
}

/**
 * Renders the form for one detail.
 *
 * @returns the explanation, the value field and the reason form
 */
export function MemberDetailForm({
  detail,
  currentValue,
  isBusy,
  onSave,
  onCancel,
}: MemberDetailFormProps) {
  const { t } = useTranslation('staff');
  const [value, setValue] = useState(currentValue);
  return (
    <div className="flex flex-col gap-3 rounded-card border border-border bg-surface p-4">
      <p className="m-0 text-ink-muted">{t(`users.details.explain.${detail}`)}</p>
      <ValueField detail={detail} value={value} onChange={setValue} />
      <ReasonForm
        id={`member-detail-reason-${detail}`}
        label={t('users.details.reason')}
        hint={t(
          detail === 'birth_date'
            ? 'users.details.reasonHintBirthDate'
            : 'users.details.reasonHint',
        )}
        confirmLabel={t(`users.details.confirm.${detail}`)}
        isBusy={isBusy}
        onConfirm={(reason) => onSave({ detail, value, reason })}
        onCancel={onCancel}
      />
    </div>
  );
}

/**
 * HeadlineWebsiteForm: the headline (the line under the name) and the website in Settings ›
 * Headline and bio (C04; board C04-Profile, user story 3.4).
 *
 * - Headline: one line, at most 80 characters, with a live count announced politely.
 * - Website: one address; "inkwolf.ro" is saved as https://inkwolf.ro. Anything that isn't a web
 *   address is refused beside the field, in plain words.
 * Both are public on the profile, and the hint says so. Before sending, the personal details
 * check asks "Post anyway?" when the headline looks like contact details (MUST-1b), as for the
 * bio; it never blocks.
 * Who shows it: BioSettingsSection, above the bio.
 * What it calls: useSaveHeadlineAndWebsite → set_my_headline_and_website().
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { TextInput } from '@/components/ui/TextInput';
import { headlineMaxLength, type HeadlineFailure } from '@/features/people/api/profileLine';
import { useSaveHeadlineAndWebsite } from '@/features/people/hooks/useSaveHeadlineAndWebsite';
import { usePeopleTranslation } from '@/features/people/registerPeopleTranslations';
import { PersonalDetailsGateNote } from '@/features/privacy/components/PersonalDetailsNote';
import { usePersonalDetailsGate } from '@/features/privacy/hooks/usePersonalDetailsCheck';

/** What the form needs. */
export interface HeadlineWebsiteFormProps {
  savedHeadline: string;
  savedWebsite: string | null;
  /** Kept by the section, so "Saved." survives the form starting again with the new values. */
  saveFields: ReturnType<typeof useSaveHeadlineAndWebsite>;
}

/** The locale key for a failure shown under the buttons (the website's own sits by its field). */
const failureKeys: Record<Exclude<HeadlineFailure, 'bad_website'>, string> = {
  read_only: 'settings.bioReadOnly',
  headline_too_long: 'settings.headlineTooLong',
  unreachable: 'settings.headlineFailed',
};

/** The message under the buttons when a save failed for a reason other than the address. */
function SaveFailure({ failure }: { failure: HeadlineFailure | null }) {
  const { t } = usePeopleTranslation();
  if (failure === null || failure === 'bad_website') return null;
  return <Notice tone="error">{t(failureKeys[failure], { max: headlineMaxLength })}</Notice>;
}

/** The headline field with its live count, which turns into the length rule once it's too long. */
function HeadlineField({
  headline,
  onChange,
}: {
  headline: string;
  onChange: (headline: string) => void;
}) {
  const { t } = usePeopleTranslation();
  const isTooLong = headline.trim().length > headlineMaxLength;
  return (
    <>
      <TextInput
        id="settings-headline"
        label={t('settings.headlineLabel')}
        hint={t('settings.headlineHint', { max: headlineMaxLength })}
        value={headline}
        aria-invalid={isTooLong ? true : undefined}
        onChange={(event) => onChange(event.target.value)}
      />
      <p
        aria-live="polite"
        className={`m-0 type-meta ${isTooLong ? 'text-destructive' : 'text-ink-muted'}`}
      >
        {isTooLong
          ? t('settings.headlineTooLong', { max: headlineMaxLength })
          : t('settings.bioCount', { count: headline.trim().length, max: headlineMaxLength })}
      </p>
    </>
  );
}

/**
 * Renders the two fields and their Save button.
 *
 * @returns the form
 */
export function HeadlineWebsiteForm({
  savedHeadline,
  savedWebsite,
  saveFields,
}: HeadlineWebsiteFormProps) {
  const { t } = usePeopleTranslation();
  const [headline, setHeadline] = useState(savedHeadline);
  const [website, setWebsite] = useState(savedWebsite ?? '');
  const isTooLong = headline.trim().length > headlineMaxLength;
  const isUnchanged = headline.trim() === savedHeadline && website.trim() === (savedWebsite ?? '');

  /** Saves both, unless the headline is too long (the count already says so). */
  async function saveNow() {
    if (!isTooLong) await saveFields.save({ headline, website });
  }
  // MUST-1b: the headline is public, so it asks "Post anyway?" before contact details are saved.
  const gate = usePersonalDetailsGate({ text: headline, sendNow: saveNow });

  /** Any change clears the last result and a pending "Post anyway?". */
  function startOver() {
    saveFields.reset();
    gate.close();
  }

  return (
    <form noValidate className="flex flex-col gap-3" onSubmit={gate.submit}>
      <HeadlineField
        headline={headline}
        onChange={(value) => {
          startOver();
          setHeadline(value);
        }}
      />
      <TextInput
        id="settings-website"
        type="url"
        inputMode="url"
        autoComplete="url"
        label={t('settings.websiteLabel')}
        hint={t('settings.websiteHint')}
        value={website}
        errorMessage={
          saveFields.failure === 'bad_website' ? t('settings.websiteInvalid') : undefined
        }
        onChange={(event) => {
          startOver();
          setWebsite(event.target.value);
        }}
      />
      <PersonalDetailsGateNote gate={gate} isSending={saveFields.isSaving} />
      <SaveFailure failure={saveFields.failure} />
      {saveFields.isSaved && <Notice tone="success">{t('settings.bioSaved')}</Notice>}
      <div>
        <Button type="submit" variant="secondary" disabled={saveFields.isSaving || isUnchanged}>
          {saveFields.isSaving ? t('settings.bioSaving') : t('settings.headlineSave')}
        </Button>
      </div>
    </form>
  );
}

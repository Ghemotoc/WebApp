/**
 * PrivacySettingsSection: "Privacy" in Settings (story S1-E13-01 criteria 1 and 2; board 6.3, the
 * Privacy tab, drawn here as a panel on the one Settings page like the others).
 *
 * Top to bottom as on the board: the intro, the under-18 note, "Who can see your profile", "Who
 * can message you", "Show when I'm online", "Suggest me and my stories to other people"
 * (SuggestMeSwitch, LOOK-4c), "Suggestions from my reading" (ReadingSuggestionsSwitch,
 * S1-E15-06), "Ask before I share contact details" (PersonalDetailsSwitch, MUST-1b), "Who can see
 * your library" (Everyone only from 18, NEWLOOK-12a, board J03), "Your reading level" (Hidden, the
 * default for everyone, or "Show it on my profile"; G7a) and "How long we keep things"
 * (HowLongWeKeep, IDEAS-2a). Every choice saves at
 * once. Who can message you belongs to Messages (S1-E9-04), so here it is one line with Change,
 * which jumps to that panel: one place to change it, never two controls that could disagree.
 * The section has id "privacy", so links such as the Library's Change open it.
 * Who shows it: SettingsPage. What it calls: usePrivacySettings and useSavePrivacySettings.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { registerMessagesTranslations } from '@/features/messages/registerMessagesTranslations';

import {
  libraryAudiences,
  profileAudiences,
  readerLevelVisibilities,
  type PrivacySettings,
} from '../api/privacy';
import { usePrivacySettings, useSavePrivacySettings } from '../hooks/usePrivacySettings';
import { usePrivacyTranslation } from '../registerPrivacyTranslations';

import { AudienceRadios } from './AudienceRadios';
import { HowLongWeKeep } from './HowLongWeKeep';
import { OnlineStatusSwitch } from './OnlineStatusSwitch';
import { PersonalDetailsSwitch } from './PersonalDetailsSwitch';
import { ReadingSuggestionsSwitch } from './ReadingSuggestionsSwitch';
import { StoriesInSearchSwitch } from './StoriesInSearchSwitch';
import { SuggestMeSwitch } from './SuggestMeSwitch';
import { WritingNowSwitch } from './WritingNowSwitch';

/** "Who can message you: Everyone · Change", pointing at the Messages panel. */
function MessageAudienceLine({ settings }: { settings: PrivacySettings }) {
  const { t } = usePrivacyTranslation();
  // The choice's words are Messages' own, so they read the same in both panels.
  registerMessagesTranslations(useTranslation().i18n);
  return (
    <div className="flex flex-col gap-1 border-t border-border pt-4">
      <p className="m-0 type-body font-semibold text-ink">{t('messages.legend')}</p>
      <p className="m-0 flex flex-wrap items-center gap-x-3 type-body text-ink-muted">
        <span>{t(`about.audience.${settings.messageAudience}`, { ns: 'messages' })}</span>
        <Link
          to="/settings#messages"
          aria-label={t('messages.changeLabel')}
          className="inline-flex min-h-6 items-center font-semibold text-link underline"
        >
          {t('messages.change')}
        </Link>
      </p>
    </div>
  );
}

/**
 * The on and off switches: online status, Suggest me, Suggestions from reading (S1-E15-06),
 * Show me in Writing right now (HERO-2, adults only), Show my stories in search engines (INDEX-16,
 * from 16) and the personal details heads-up (MUST-1b).
 *
 * @param props.settings - the saved settings
 * @param props.saving - the saves, from useSavePrivacySettings()
 * @returns the switch rows
 */
function PrivacySwitches({
  settings,
  saving,
}: {
  settings: PrivacySettings;
  saving: ReturnType<typeof useSavePrivacySettings>;
}) {
  return (
    <>
      <OnlineStatusSwitch
        saved={settings.showsOnlineStatus}
        isSaving={saving.isSaving}
        onSave={saving.saveOnline}
      />
      <SuggestMeSwitch settings={settings} isSaving={saving.isSaving} onSave={saving.saveSuggest} />
      <ReadingSuggestionsSwitch
        saved={settings.suggestsFromReading}
        isSaving={saving.isSaving}
        onSave={saving.saveReadingSuggestions}
      />
      {!settings.isUnder18 && (
        <WritingNowSwitch
          saved={settings.showsInWritingNow}
          isSaving={saving.isSaving}
          onSave={saving.saveWritingNow}
        />
      )}
      {settings.canShowStoriesInSearch && (
        <StoriesInSearchSwitch
          saved={settings.showsStoriesInSearch}
          isSaving={saving.isSaving}
          onSave={saving.saveStoriesInSearch}
        />
      )}
      <PersonalDetailsSwitch
        saved={settings.checksPersonalDetails}
        isUnder18={settings.isUnder18}
        isSaving={saving.isSaving}
        onSave={saving.savePersonalDetails}
      />
    </>
  );
}

/** The four settings once they are known. */
function PrivacyChoices({ settings }: { settings: PrivacySettings }) {
  const { t } = usePrivacyTranslation();
  const saving = useSavePrivacySettings();
  // Under 18 the shelves never show to everyone, so that choice isn't offered and the hint says
  // when it opens (NEWLOOK-12a, board J03; set_library_audience() refuses it too).
  const libraryChoices = settings.isUnder18
    ? libraryAudiences.filter((choice) => choice !== 'everyone')
    : libraryAudiences;
  const libraryHint = settings.isUnder18
    ? `${t('library.hint')} ${t('library.publicFrom18')}`
    : t('library.hint');
  return (
    <>
      {settings.isUnder18 && <Notice tone="info">{t('settings.under18')}</Notice>}
      {saving.hasFailed && <Notice tone="error">{t('settings.saveFailed')}</Notice>}
      <AudienceRadios
        name="profile-audience"
        legend={t('profile.legend')}
        hint={t('profile.hint')}
        choices={profileAudiences}
        labelOf={(choice) => t(`profile.${choice}`)}
        under18Default="people_i_follow"
        saved={settings.profileAudience}
        isSaving={saving.isSaving}
        onSave={saving.saveProfile}
      />
      <MessageAudienceLine settings={settings} />
      <PrivacySwitches settings={settings} saving={saving} />
      <div className="border-t border-border pt-4">
        <AudienceRadios
          name="library-audience"
          legend={t('library.legend')}
          hint={libraryHint}
          choices={libraryChoices}
          labelOf={(choice) => t(`library.${choice}`)}
          under18Default="only_me"
          saved={settings.libraryAudience}
          isSaving={saving.isSaving}
          onSave={saving.saveLibrary}
        />
      </div>
      <div className="border-t border-border pt-4">
        <AudienceRadios
          name="reader-level"
          legend={t('readerLevel.legend')}
          hint={t('readerLevel.hint')}
          choices={readerLevelVisibilities}
          labelOf={(choice) => t(`readerLevel.${choice}`)}
          saved={settings.showsReaderLevel ? 'shown' : 'hidden'}
          isSaving={saving.isSaving}
          onSave={saving.saveReaderLevel}
        />
      </div>
      <HowLongWeKeep />
    </>
  );
}

/** The choices, a plain line when they can't be read, or nothing while they load. */
function PrivacyBody() {
  const { t } = usePrivacyTranslation();
  const settings = usePrivacySettings();
  if (settings.isError) return <Notice tone="error">{t('settings.loadFailed')}</Notice>;
  if (settings.data === undefined) return null;
  return <PrivacyChoices settings={settings.data} />;
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function PrivacySettingsSection() {
  const { t } = usePrivacyTranslation();
  return (
    <section
      id="privacy"
      aria-labelledby="settings-privacy-heading"
      className="flex scroll-mt-24 flex-col gap-4 rounded-card border border-border bg-surface p-6 shadow-card"
    >
      <div className="flex flex-col gap-2">
        <h2
          id="settings-privacy-heading"
          className="m-0 font-heading type-heading font-bold text-ink-heading"
        >
          {t('settings.heading')}
        </h2>
        <p className="m-0 text-ink-muted">{t('settings.intro')}</p>
      </div>
      <PrivacyBody />
    </section>
  );
}

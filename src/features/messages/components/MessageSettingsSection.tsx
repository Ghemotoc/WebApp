/**
 * MessageSettingsSection: "Messages" in Settings: who may start a chat with you and, for 16 and
 * 17-year-olds, "Let adults message me" (story S1-E9-04 criterion 1; S1-E9-03; board Messages
 * 5.5, the "Change" links lead here).
 *
 * Three choices as plain radio buttons, saved the moment one is picked: everyone, people you
 * follow or nobody. The choice shows at once and goes back if the save fails, so it never looks
 * stuck (as AdultMessagesSwitch, S1-E2-06). An adult starts on everyone and an under-18 on people they follow (a
 * proposal). Under-18s read the age rule above the choices; only 16 and 17-year-olds see the
 * adults switch, which only they can change. The section has id "messages", so the Change links
 * on /messages open it. Chats already going carry on whatever is picked (S1-E9-03).
 * Below them, "Emails about messages" (MessageEmailSettings, IDEAS-2 idea 6).
 * Who shows it: SettingsPage. What it calls: useMyMessageSettings, useSaveMessageSettings,
 * MessageAudienceChoices and MessageAdultsSwitch (shared with the Inbox settings, board E15).
 */
import { Notice } from '@/components/ui/Notice';

import { useMyMessageSettings } from '../hooks/useMessages';
import { useSaveMessageSettings } from '../hooks/useMessageSettings';
import { useMessagesTranslation } from '../registerMessagesTranslations';

import { MessageAdultsSwitch } from './MessageAdultsSwitch';
import { MessageAudienceChoices } from './MessageAudienceChoices';
import { MessageEmailSettings } from './MessageEmailSettings';

/** The choices once the setting is known, or a plain line when it can't be read. */
function MessageChoices() {
  const { t } = useMessagesTranslation();
  const settings = useMyMessageSettings();
  const saving = useSaveMessageSettings();
  if (settings.isError) return <Notice tone="error">{t('settings.loadFailed')}</Notice>;
  if (settings.data === undefined) return null;
  return (
    <>
      {settings.data.ageGroup !== 'adult' && (
        <p className="m-0 text-ink-muted">{t('rules.minors')}</p>
      )}
      {saving.hasFailed && <Notice tone="error">{t('settings.saveFailed')}</Notice>}
      <MessageAudienceChoices settings={settings.data} saving={saving} />
      {settings.data.ageGroup === 'teen' && (
        <MessageAdultsSwitch settings={settings.data} saving={saving} />
      )}
      <MessageEmailSettings choices={settings.data.email} />
      <p className="m-0 border-t border-border pt-4 type-body text-ink-muted">
        {t('settings.deleteNote')}
      </p>
    </>
  );
}

/**
 * Renders the section.
 *
 * @returns the section
 */
export function MessageSettingsSection() {
  const { t } = useMessagesTranslation();
  return (
    <section
      id="messages"
      aria-labelledby="settings-messages-heading"
      className="flex scroll-mt-24 flex-col gap-4 rounded-card border border-border bg-surface p-6 shadow-card"
    >
      <div className="flex flex-col gap-2">
        <h2
          id="settings-messages-heading"
          className="m-0 font-heading type-heading font-bold text-ink-heading"
        >
          {t('settings.heading')}
        </h2>
        <p className="m-0 text-ink-muted">{t('settings.intro')}</p>
      </div>
      <MessageChoices />
    </section>
  );
}

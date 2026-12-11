/**
 * InboxSettingsPanel: Inbox settings, open in the panel beside the Inbox list (NEWLOOK-9a; board
 * E15-InboxSettings, approved by Robert, 10 Dec 2026, 22:07 UTC). The settings button beside the
 * Inbox title opens it (/inbox?panel=settings).
 *
 * As the board draws it: the settings icon, "Inbox settings" and "Saved as soon as they change" on
 * the box colour with "Back to chat" at the right, then Messages (who can message, and for 16 and
 * 17-year-olds the switch for messages with adults) and Emails (InboxEmailChoices). These are the
 * same settings as Settings › Messages and Settings › Notifications, which both stay; a change in
 * either place shows in both. Every change saves at once, so there is no Save button.
 * Who shows it: InboxPanel. What it calls: useMyMessageSettings, useSaveMessageSettings,
 * MessageAudienceChoices, MessageAdultsSwitch and InboxEmailChoices.
 */
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { MessageAdultsSwitch } from '@/features/messages/components/MessageAdultsSwitch';
import { MessageAudienceChoices } from '@/features/messages/components/MessageAudienceChoices';
import { useMyMessageSettings } from '@/features/messages/hooks/useMessages';
import { useSaveMessageSettings } from '@/features/messages/hooks/useMessageSettings';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';

import { useInboxTranslation } from '../registerInboxTranslations';

import { InboxEmailChoices } from './InboxEmailChoices';

/**
 * The panel's header on the box colour.
 *
 * @param props.backTo - where "Back to chat" goes: the Inbox as it was, without the settings
 * @returns the header
 */
function SettingsHeader({ backTo }: { backTo: string }) {
  const { t } = useInboxTranslation();
  return (
    <header className="flex min-h-20 flex-wrap items-center gap-3 bg-surface px-6 py-3">
      <span className="text-ink-heading">
        <ActionIcon name="settings" size={22} />
      </span>
      <div className="flex min-w-0 flex-1 flex-col">
        <h2 id="inbox-panel-heading" className="m-0 type-label text-ink-heading">
          {t('settings.title')}
        </h2>
        <p className="m-0 type-meta">{t('settings.savedAtOnce')}</p>
      </div>
      <Link to={backTo} className={buttonClassName({ variant: 'secondary' })}>
        {t('settings.back')}
      </Link>
    </header>
  );
}

/**
 * "Messages": the age rule for under-18s, who can message, and the adults switch at 16 and 17.
 *
 * @returns the section, grey shapes while it loads or a line when it can't be read
 */
function MessageChoices() {
  const { t } = useInboxTranslation();
  const messages = useMessagesTranslation();
  const settings = useMyMessageSettings();
  const saving = useSaveMessageSettings();
  // Step 1: the setting is read first; nothing can be picked before it is known.
  if (settings.isError) return <Notice tone="error">{t('settings.loadFailed')}</Notice>;
  if (settings.data === undefined) return <PagePlaceholder shape="text" isInsidePage />;
  // Step 2: the choices, shared with Settings › Messages so both places stay the same.
  return (
    <section aria-labelledby="inbox-settings-messages" className="flex flex-col gap-4">
      <h3 id="inbox-settings-messages" className="m-0 type-subheading text-ink-heading">
        {t('settings.messages')}
      </h3>
      {settings.data.ageGroup !== 'adult' && (
        <p className="m-0 type-body text-ink-muted">{messages.t('rules.minors')}</p>
      )}
      {saving.hasFailed && <Notice tone="error">{t('settings.saveFailed')}</Notice>}
      <MessageAudienceChoices settings={settings.data} saving={saving} />
      {settings.data.ageGroup === 'teen' && (
        <MessageAdultsSwitch settings={settings.data} saving={saving} />
      )}
    </section>
  );
}

/**
 * Renders the panel's header and the two sections.
 *
 * @param props.backTo - the Inbox address without the settings, for "Back to chat"
 * @returns the header and the settings
 */
export function InboxSettingsPanel({ backTo }: { backTo: string }) {
  return (
    <>
      <SettingsHeader backTo={backTo} />
      <div className="flex flex-1 flex-col gap-8 p-6">
        <MessageChoices />
        <InboxEmailChoices />
      </div>
    </>
  );
}

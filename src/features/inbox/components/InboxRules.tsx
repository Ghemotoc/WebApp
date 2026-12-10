/**
 * InboxRules: who may message the reader, in words above the list while Messages is pressed
 * (NEWLOOK-9a; board E13: "The rules sit above the list in words, with Change opening Message
 * settings"; kit .ixrules).
 *
 * The same words as Messages' rules box (MessagesRulesNotice): the age rule everyone reads, then
 * the reader's own setting, and Change to Settings › Messages. Drawn as the board does: the box
 * colour, 12 px corners, the i icon before the words.
 * Who shows it: InboxListColumn. What it calls: useMyMessageSettings and MessageSettingsLink.
 */
import { ActionIcon } from '@/components/icons/ActionIcon';
import { MessageSettingsLink } from '@/features/messages/components/MessageSettingsLink';
import { useMyMessageSettings } from '@/features/messages/hooks/useMessages';
import { useMessagesTranslation } from '@/features/messages/registerMessagesTranslations';

/**
 * Renders the rules once the setting is known.
 *
 * @returns the box, or nothing while loading or when it can't be read
 */
export function InboxRules() {
  const { t } = useMessagesTranslation();
  const settings = useMyMessageSettings();
  if (settings.data === undefined) return null;
  return (
    <div className="flex items-start gap-2 rounded-field bg-surface px-3 py-3">
      <span className="mt-1 flex-none text-ink-heading" aria-hidden="true">
        <ActionIcon name="info" size={16} />
      </span>
      <div className="flex flex-col gap-1">
        <p className="m-0 type-body text-ink">
          {t('rules.minors')} {t(`rules.audience.${settings.data.audience}`)}
        </p>
        <MessageSettingsLink text={t('settings.change')} label={t('settings.changeWho')} />
      </div>
    </div>
  );
}

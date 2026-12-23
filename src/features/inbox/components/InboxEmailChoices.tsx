/**
 * InboxEmailChoices: "Emails" in Inbox settings (NEWLOOK-9a; board E15-InboxSettings, approved by
 * Robert, 10 Dec 2026, 22:07 UTC).
 *
 * As the board draws it: the heading with an "i" (decisions and account, safety and legal emails
 * always go out; no marketing emails under 18), then one row per kind of email with a drop-down at
 * the right, then "Quiet hours are in Settings › Messages. Every other email: Settings ›
 * Notifications". Each change saves at once, so there is no Save button. The rows are the same settings as Settings › Messages and
 * Settings › Notifications (J09, J02), so a change in one place shows in the other:
 * - New messages: by email or off (my_message_settings().email.emailsOn; quiet hours stay as set);
 * - one row per notification kind: Instant, Daily digest or Off (my_notification_email_settings()).
 * Who shows it: InboxSettingsPanel. What it calls: useMyMessageSettings, useSaveMessageEmails and
 * useEmailSettings.
 */
import { Link } from 'react-router';

import { InfoTooltip } from '@/components/ui/InfoTooltip';
import { Notice } from '@/components/ui/Notice';
import { Select } from '@/components/ui/Select';
import { useMyMessageSettings } from '@/features/messages/hooks/useMessages';
import { useSaveMessageEmails } from '@/features/messages/hooks/useMessageSettings';
import type { EmailDelivery } from '@/features/notifications/api/emailSettings';
import { useEmailSettings } from '@/features/notifications/hooks/useEmailSettings';
import { useNotificationsTranslation } from '@/features/notifications/registerNotificationsTranslations';

import { useInboxTranslation } from '../registerInboxTranslations';

/** The notification email choices, in the Settings table's order. */
const deliveries: EmailDelivery[] = ['instant', 'daily', 'off'];

/** One row: the kind at the left, its drop-down at the right. */
function EmailRow(props: {
  id: string;
  label: string;
  value: string;
  options: { value: string; label: string }[];
  onChange: (value: string) => void;
}) {
  const { t } = useInboxTranslation();
  return (
    <div className="flex flex-wrap items-center justify-between gap-3 border-t border-border py-3">
      <p className="m-0 type-label font-semibold text-ink-heading">{props.label}</p>
      <Select
        id={props.id}
        label={t('settings.emailFor', { label: props.label })}
        value={props.value}
        options={props.options}
        placement="form"
        onChange={props.onChange}
      />
    </div>
  );
}

/**
 * "New messages": by email or off. Saving keeps quiet hours as they are.
 *
 * @returns the row, or nothing while the message settings load
 */
function NewMessagesRow() {
  const { t } = useInboxTranslation();
  const settings = useMyMessageSettings();
  const saving = useSaveMessageEmails();
  if (settings.data === undefined) return null;
  const email = settings.data.email;
  /** Saves the new choice; the hook reads the saved settings back. */
  function change(value: string) {
    // Only the email switch changes; quiet hours stay as they are (the database keeps the
    // under-18 rule, mustKeepQuietHours, whatever is sent).
    const choices = {
      emailsOn: value === 'on',
      quietHoursOn: email.quietHoursOn,
      quietFrom: email.quietFrom,
      quietUntil: email.quietUntil,
    };
    void saving.save(choices).catch(() => undefined);
  }
  return (
    <>
      <EmailRow
        id="inbox-email-messages"
        label={t('settings.newMessages')}
        value={email.emailsOn ? 'on' : 'off'}
        options={[
          { value: 'on', label: t('settings.byEmail') },
          { value: 'off', label: t('settings.off') },
        ]}
        onChange={change}
      />
      {saving.hasFailed && <Notice tone="error">{t('settings.saveFailed')}</Notice>}
    </>
  );
}

/**
 * One row per kind of notification email.
 *
 * @returns the rows, a line when they can't be read, or nothing while they load
 */
function NotificationRows() {
  const { t } = useNotificationsTranslation();
  const inbox = useInboxTranslation();
  const emailSettings = useEmailSettings();
  if (emailSettings.loadFailed)
    return <Notice tone="error">{inbox.t('settings.loadFailed')}</Notice>;
  if (!emailSettings.isLoaded) return null;
  const options = deliveries.map((delivery) => ({
    value: delivery,
    label: t(`emailSettings.deliveries.${delivery}`),
  }));
  return (
    <>
      {emailSettings.settings.map((setting) => (
        <EmailRow
          key={setting.kind}
          id={`inbox-email-${setting.kind}`}
          label={t(`emailSettings.kinds.${setting.kind}`)}
          value={setting.delivery}
          options={options}
          onChange={(value) =>
            emailSettings.save({ kind: setting.kind, delivery: value as EmailDelivery })
          }
        />
      ))}
      {emailSettings.saveFailed && <Notice tone="error">{inbox.t('settings.saveFailed')}</Notice>}
    </>
  );
}

/**
 * Renders the section.
 *
 * @returns the section headed "Emails"
 */
export function InboxEmailChoices() {
  const { t } = useInboxTranslation();
  return (
    <section aria-labelledby="inbox-settings-emails" className="flex flex-col gap-3">
      <div className="flex items-center gap-2">
        <h3 id="inbox-settings-emails" className="m-0 type-subheading text-ink-heading">
          {t('settings.emails')}
        </h3>
        <InfoTooltip
          tooltipId="inbox-settings-emails-tip"
          buttonLabel={t('settings.emailsTipLabel')}
          text={t('settings.emailsTip')}
        />
      </div>
      <div className="flex flex-col">
        <NewMessagesRow />
        <NotificationRows />
      </div>
      <p className="m-0 type-meta">
        {t('settings.everyOther')}{' '}
        <Link to="/settings#notifications" className="text-link underline">
          {t('settings.notificationsLink')}
        </Link>
      </p>
    </section>
  );
}

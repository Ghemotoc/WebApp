/**
 * QueueKeysDialog: the list of a work queue's keyboard keys, and the switch that turns them off
 * (story S1-E11-46: "? dialog lists keys … setting turns keys off"; WCAG 2.1.4, character key
 * shortcuts: one-letter keys must be possible to turn off).
 *
 * A native <dialog> opened with showModal(), so the focus stays inside and Escape closes it; the
 * focus starts on Close and goes back to what had it before. The keys are a description list,
 * one key and what it does per row, with a fine line between rows (DoD: label rows). The switch
 * saves at once for this staff member on every device (staff_preferences.queue_keys_on).
 * Who shows it: a queue page, from its "Keyboard keys" button or the ? key.
 * What it calls: useQueueKeysSetting.
 */
import { useEffect, useRef } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { Switch } from '@/components/ui/Switch';

import { useQueueKeysSetting } from '../../hooks/useQueueKeysSetting';

/** The keys, in the order the dialog lists them, with their locale key. */
const queueKeys = [
  { key: 'J', meaning: 'next' },
  { key: 'K', meaning: 'previous' },
  { key: 'Enter', meaning: 'open' },
  { key: 'C', meaning: 'claim' },
  { key: 'N', meaning: 'nextUnclaimed' },
  { key: '?', meaning: 'help' },
] as const;

/**
 * The keys and what each does, one per row with a fine line between rows (DoD: label rows).
 *
 * @returns the description list
 */
function KeyList() {
  const { t } = useTranslation('staff');
  return (
    <dl className="m-0 flex flex-col">
      {queueKeys.map((entry) => (
        <div
          key={entry.key}
          className="flex items-baseline gap-4 border-b border-border py-2 last:border-b-0"
        >
          <dt className="w-16 shrink-0">
            <kbd className="font-body font-semibold text-ink-heading">{entry.key}</kbd>
          </dt>
          <dd className="m-0 type-body">{t(`list.keys.meanings.${entry.meaning}`)}</dd>
        </div>
      ))}
    </dl>
  );
}

/** What the dialog needs. */
export interface QueueKeysDialogProps {
  isOpen: boolean;
  onClose: () => void;
}

/**
 * Renders the dialog.
 *
 * @returns the dialog element (closed unless isOpen)
 */
export function QueueKeysDialog({ isOpen, onClose }: QueueKeysDialogProps) {
  const { t } = useTranslation('staff');
  const setting = useQueueKeysSetting();
  const dialogRef = useRef<HTMLDialogElement>(null);

  // Step 1: open and close the native dialog with isOpen; the focus starts on Close.
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (isOpen && !dialog.open) {
      dialog.showModal();
      dialog.querySelector<HTMLElement>('[data-close]')?.focus();
    }
    if (!isOpen && dialog.open) dialog.close();
  }, [isOpen]);

  return (
    <dialog
      ref={dialogRef}
      aria-labelledby="queue-keys-heading"
      onClose={onClose}
      className="m-auto w-[min(480px,calc(100vw-32px))] rounded-card border border-border bg-surface p-6 text-ink shadow-card backdrop:bg-ink/45"
    >
      <div className="flex flex-col gap-4">
        <h2 id="queue-keys-heading" className="m-0 type-heading text-ink-heading">
          {t('list.keys.heading')}
        </h2>
        <p className="m-0 type-body text-ink-muted">{t('list.keys.intro')}</p>
        {/* Step 2: each key and what it does. */}
        <KeyList />
        {/* Step 3: the switch, saved at once; a failure says so and the switch goes back. */}
        <div className="flex items-center justify-between gap-4">
          <span className="type-label font-semibold" aria-hidden="true">
            {t('list.keys.switchLabel')}
          </span>
          <Switch
            label={t('list.keys.switchLabel')}
            isOn={setting.isOn}
            onToggle={() => setting.setOn(!setting.isOn)}
            stateWord={setting.isOn ? t('list.keys.on') : t('list.keys.off')}
          />
        </div>
        {setting.saveFailed && <Notice tone="error">{t('list.keys.saveFailed')}</Notice>}
        <div>
          <Button variant="secondary" data-close onClick={onClose}>
            {t('list.close')}
          </Button>
        </div>
      </div>
    </dialog>
  );
}

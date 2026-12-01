/**
 * CopyInviteLink: an active invite's link on the list, with a Copy link button (S1-E11-17
 * follow-up; Robert, 30 Nov 2026: "grab the link from the invites that have already been
 * created").
 *
 * The link shows as a read-only field, so if the browser refuses to copy, it can still be selected
 * and copied by hand. Only links made from 30 Nov 2026 have one: older links kept only a hash.
 * Who shows it: InviteRow, for an active link that has one. What it calls: navigator.clipboard,
 * through copyText() (features/sharing/lib/clipboard.ts).
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { copyText } from '@/features/sharing/lib/clipboard';

/** What the field needs. */
interface CopyInviteLinkProps {
  /** The invite's ID, so the field's id is unique on the page. */
  inviteId: string;
  /** The full link, <site>/join/<code>. */
  link: string;
  /** The private note, or the "(no note)" words, naming the button for screen readers. */
  note: string;
}

/**
 * Renders the field and the button.
 *
 * @returns the link field with Copy link, and a plain message if copying failed
 */
export function CopyInviteLink({ inviteId, link, note }: CopyInviteLinkProps) {
  const { t } = useTranslation('staff');
  const [copyState, setCopyState] = useState<'idle' | 'copied' | 'failed'>('idle');
  const fieldId = `invite-link-${inviteId}`;

  /** Copies the link and says whether it worked. */
  async function copyLink() {
    const copied = await copyText(link);
    setCopyState(copied ? 'copied' : 'failed');
  }

  return (
    <div className="flex flex-col gap-1.5">
      <label htmlFor={fieldId} className="sr-only">
        {t('invites.columns.link')}
      </label>
      <div className="flex flex-wrap gap-2">
        <input
          id={fieldId}
          type="text"
          readOnly
          value={link}
          onFocus={(event) => event.target.select()}
          className="h-11 min-w-0 flex-1 field-box px-4 font-body text-[15px]"
        />
        <Button
          variant="secondary"
          aria-label={t('invites.copy.openLabel', { note })}
          onClick={() => void copyLink()}
        >
          {t(copyState === 'copied' ? 'invites.copy.copied' : 'invites.copy.open')}
        </Button>
      </div>
      {copyState === 'failed' && (
        <p className="m-0 text-sm text-destructive">{t('invites.copy.failed')}</p>
      )}
    </div>
  );
}

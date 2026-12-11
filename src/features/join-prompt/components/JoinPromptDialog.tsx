/**
 * JoinPromptDialog: the join prompt for visitors (board A19, day and night; Robert, 10 Dec 2026,
 * 10:14 UTC, copy pass canvas Version 40).
 *
 * A native modal <dialog> over the page, in the board's order: five story covers, the heading,
 * one line, the staff's promotion line (when one is live), Join free (the one main button), "or
 * join with" and the three logo tiles, "Already a member? Log in", and "Not now" last, small and
 * quiet. There is no close cross (board A19): "Not now" keeps it closed for 3 days; Escape or any
 * link closes it for this visit only.
 * Who shows it: JoinPromptHost. What it calls: fetchJoinPrompt (as it opens), JoinPromptCovers,
 * JoinPromptSocialLinks and onClose.
 */
import { useQuery } from '@tanstack/react-query';
import { useEffect, useRef } from 'react';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { getSupabaseClient } from '@/lib/supabase';

import { fetchJoinPrompt, type JoinPromptContent } from '../api/joinPrompt';
import type { JoinPromptClosing } from '../hooks/useJoinPromptTiming';
import { useJoinPromptTranslation } from '../registerJoinPromptTranslations';

import { JoinPromptCovers } from './JoinPromptCovers';
import { JoinPromptSocialLinks } from './JoinPromptSocialLinks';

/** What the dialog needs. */
interface JoinPromptDialogProps {
  isOpen: boolean;
  /** The page the visitor is on, to come back to after joining or logging in. */
  returnPath: string;
  onClose: (how: JoinPromptClosing) => void;
}

/**
 * Loads the covers and promotion line while the dialog is open, in the interface language.
 *
 * @param isOpen - whether the dialog is open
 * @param languageCode - the interface language
 * @returns the content, or undefined while loading or when it can't be read (the dialog still
 *   works without covers or a line)
 */
function useJoinPromptContent(isOpen: boolean, languageCode: string) {
  return useQuery<JoinPromptContent>({
    queryKey: ['join-prompt', languageCode],
    enabled: isOpen,
    // A new random five each time it opens (board A19), so nothing is kept fresh between opens.
    staleTime: 0,
    queryFn: async () => {
      const client = await getSupabaseClient();
      if (client === null) throw new Error('The app is not connected to its database.');
      return fetchJoinPrompt(client, languageCode);
    },
  }).data;
}

/**
 * Opens and closes the native dialog with isOpen; the focus starts on Join free.
 *
 * @param isOpen - whether it should be open
 * @returns the ref for the <dialog>
 */
function useModalDialog(isOpen: boolean) {
  const dialogRef = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const dialog = dialogRef.current;
    if (dialog === null) return;
    if (isOpen && !dialog.open) {
      dialog.showModal();
      dialog.querySelector<HTMLElement>('[data-main-action]')?.focus();
    }
    if (!isOpen && dialog.open) dialog.close();
  }, [isOpen]);
  return dialogRef;
}

/**
 * Renders the dialog.
 *
 * @returns the dialog element (closed unless isOpen)
 */
export function JoinPromptDialog({ isOpen, returnPath, onClose }: JoinPromptDialogProps) {
  const { t, i18n } = useJoinPromptTranslation();
  const languageCode = (i18n.resolvedLanguage ?? 'en').split('-')[0] ?? 'en';
  const content = useJoinPromptContent(isOpen, languageCode);
  const dialogRef = useModalDialog(isOpen);
  const next = `?next=${encodeURIComponent(returnPath)}`;
  const dismiss = () => onClose('dismissed');

  return (
    <dialog
      ref={dialogRef}
      aria-labelledby="join-prompt-heading"
      onClose={dismiss}
      className="m-auto w-[min(520px,calc(100vw-32px))] rounded-dialog border border-border bg-page p-6 text-ink shadow-dialog backdrop:bg-ink/45"
    >
      <div className="flex flex-col gap-4">
        <JoinPromptCovers stories={content?.covers ?? []} onFollow={dismiss} />
        <h2 id="join-prompt-heading" className="m-0 font-heading type-heading text-ink-heading">
          {t('dialog.heading')}
        </h2>
        <p className="m-0 type-body text-ink">{t('dialog.body')}</p>
        {content?.promotion ? (
          <p className="m-0 type-meta text-ink-muted">{content.promotion}</p>
        ) : null}
        <Link
          to={`/sign-up${next}`}
          onClick={dismiss}
          data-main-action
          className={buttonClassName({ variant: 'primary', size: 'hero' }, 'w-full')}
        >
          {t('dialog.join')}
        </Link>
        <JoinPromptSocialLinks joinPath={`/sign-up${next}`} onFollow={dismiss} />
        <p className="m-0 text-center type-body text-ink">
          {t('dialog.haveAccount')}{' '}
          <Link to={`/sign-in${next}`} onClick={dismiss} className="text-link underline">
            {t('dialog.logIn')}
          </Link>
        </p>
        <div className="flex justify-center border-t border-border pt-2">
          <button
            type="button"
            onClick={() => onClose('notNow')}
            className="min-h-6 bg-transparent px-2 type-meta text-ink-muted underline-offset-[3px] hover:underline"
          >
            {t('dialog.notNow')}
          </button>
        </div>
      </div>
    </dialog>
  );
}

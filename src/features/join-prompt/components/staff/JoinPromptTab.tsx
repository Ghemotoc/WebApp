/**
 * JoinPromptTab: Staff › Website › Join prompt, where staff with the website area write the
 * promotion line of the join prompt for visitors (board A19: "staff-edited copy with an end
 * date"; the early-member offer ends on 31 January 2027 and hides itself; OFFER-1).
 *
 * Every line, live or not, with its dates, Edit and Remove, then the form. A language with no
 * line live shows the English one; a line past its end shows nowhere.
 * Who shows it: WebsiteAdminPage's Join prompt tab. What it calls: useJoinPromptPromotions and
 * its two changes, and JoinPromptLineForm.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { languageNameIn } from '@/lib/language-names';
import { formatLocalDateTime } from '@/lib/local-time';
import { languageAttributes } from '@/lib/text-direction';

import {
  JoinPromptChangeError,
  type JoinPromptPromotion,
  type PromotionPlacement,
} from '../../api/joinPromptAdmin';
import {
  useJoinPromptPromotions,
  useRemoveJoinPromptPromotion,
  useSaveJoinPromptPromotion,
} from '../../hooks/useJoinPromptPromotions';

import { JoinPromptLineForm } from './JoinPromptLineForm';

/** What the tab says after a change. */
type TabMessage = 'none' | 'saved' | 'removed' | JoinPromptChangeError['failure'];

/**
 * The locale section with the tab's own heading, introduction and refusal (PLANS-1): the same tab
 * edits the join prompt's line (board A19) and the offer banner's (board A10c); the rows, dates and
 * form words are shared from "joinPrompt".
 */
const sectionOf: Record<PromotionPlacement, 'joinPrompt' | 'offerBanner'> = {
  join_prompt: 'joinPrompt',
  offer_banner: 'offerBanner',
};

/**
 * When a line shows, in words: "Live now, until …", "From …" or "Ended …".
 *
 * @returns the words
 */
function useWhenLine() {
  const { t, i18n } = useTranslation('websiteAdmin');
  return (row: JoinPromptPromotion): string => {
    const from = formatLocalDateTime(new Date(row.showsFrom), i18n.language);
    const until =
      row.endsAt === null ? null : formatLocalDateTime(new Date(row.endsAt), i18n.language);
    if (row.isLive)
      return until === null ? t('joinPrompt.liveNoEnd') : t('joinPrompt.liveUntil', { until });
    if (new Date(row.showsFrom) > new Date()) return t('joinPrompt.startsOn', { from });
    return t('joinPrompt.ended', { until: until ?? from });
  };
}

/**
 * One line, with when it shows, Edit and Remove.
 *
 * @returns a list item
 */
function PromotionRow(props: {
  row: JoinPromptPromotion;
  isBusy: boolean;
  onEdit: () => void;
  onRemove: () => void;
}) {
  const { row, isBusy, onEdit, onRemove } = props;
  const { t, i18n } = useTranslation('websiteAdmin');
  const whenLine = useWhenLine();
  const language = languageNameIn(row.languageCode, i18n.language);
  return (
    <li className="flex flex-wrap items-center justify-between gap-3 border-b border-border py-3 last:border-b-0">
      <span className="flex min-w-0 flex-col">
        <b className="text-ink-heading">{language}</b>
        <span {...languageAttributes(row.languageCode)} className="break-words">
          {row.words}
        </span>
        <span className="type-meta text-ink-muted">{whenLine(row)}</span>
      </span>
      <span className="flex gap-3">
        <Button
          variant="secondary"
          aria-label={t('joinPrompt.editLabel', { language })}
          onClick={onEdit}
        >
          {t('edit')}
        </Button>
        <Button
          variant="secondary"
          disabled={isBusy}
          aria-label={t('joinPrompt.removeLabel', { language })}
          onClick={onRemove}
        >
          {t('remove')}
        </Button>
      </span>
    </li>
  );
}

/**
 * The message after a change, in words.
 *
 * @returns the notice, or nothing
 */
function TabNotice({ message, section }: { message: TabMessage; section: string }) {
  const { t } = useTranslation('websiteAdmin');
  if (message === 'none') return null;
  if (message === 'saved' || message === 'removed') {
    return <Notice tone="success">{t(`joinPrompt.${message}`)}</Notice>;
  }
  // The offer banner has its own refusal words where they differ; the rest are shared.
  const sharedWords = t(`joinPrompt.failures.${message}`);
  return (
    <Notice tone="error">
      {t(`${section}.failures.${message}`, { defaultValue: sharedWords })}
    </Notice>
  );
}

/**
 * The tab's heading and introduction, for the join prompt or the offer banner.
 *
 * @returns the heading block
 */
function TabHeading({ section, headingId }: { section: string; headingId: string }) {
  const { t } = useTranslation('websiteAdmin');
  return (
    <div className="flex flex-col gap-2">
      <h2 id={headingId} className="m-0 type-heading text-ink-heading">
        {t(`${section}.heading`)}
      </h2>
      <p className="m-0 text-ink-muted">{t(`${section}.intro`)}</p>
    </div>
  );
}

/**
 * The failure word for an error from a change.
 *
 * @param error - what the change threw
 * @returns the failure
 */
function failureOf(error: unknown): JoinPromptChangeError['failure'] {
  return error instanceof JoinPromptChangeError ? error.failure : 'failed';
}

/**
 * Renders the tab.
 *
 * @param placement - which lines it edits: the join prompt's (the default, board A19) or the offer
 *   banner's (Staff › Website › Offer banner, board A10c; PLANS-1)
 * @returns the lines and the form
 */
export function JoinPromptTab({ placement = 'join_prompt' }: { placement?: PromotionPlacement }) {
  const { t } = useTranslation('websiteAdmin');
  const section = sectionOf[placement];
  const headingId = `${placement}-tab-heading`;
  const promotions = useJoinPromptPromotions();
  const save = useSaveJoinPromptPromotion();
  const remove = useRemoveJoinPromptPromotion();
  const [editing, setEditing] = useState<JoinPromptPromotion | null>(null);
  const [message, setMessage] = useState<TabMessage>('none');
  // A new key after each save gives an empty form for the next line.
  const [formKey, setFormKey] = useState(0);
  const isBusy = save.isPending || remove.isPending;
  // Only the lines of the place this tab edits.
  const rows = (promotions.data ?? []).filter((row) => row.placement === placement);

  return (
    <section className="flex max-w-[760px] flex-col gap-6" aria-labelledby={headingId}>
      <TabHeading section={section} headingId={headingId} />
      <TabNotice message={message} section={section} />
      {promotions.isError && <Notice tone="error">{t('joinPrompt.failures.failed')}</Notice>}
      {rows.length > 0 && (
        <ul className="m-0 list-none p-0" aria-label={t(`${section}.savedLabel`)}>
          {rows.map((row) => (
            <PromotionRow
              key={row.id}
              row={row}
              isBusy={isBusy}
              onEdit={() => setEditing(row)}
              onRemove={() =>
                remove.mutate(row.id, {
                  onSuccess: () => setMessage('removed'),
                  onError: (error) => setMessage(failureOf(error)),
                })
              }
            />
          ))}
        </ul>
      )}
      <JoinPromptLineForm
        key={editing?.id ?? `new-${formKey}`}
        editing={editing}
        isBusy={isBusy}
        onCancel={() => setEditing(null)}
        onSave={(draft) =>
          save.mutate(
            { ...draft, placement },
            {
              onSuccess: () => {
                setMessage('saved');
                setEditing(null);
                setFormKey((key) => key + 1);
              },
              onError: (error) => setMessage(failureOf(error)),
            },
          )
        }
      />
    </section>
  );
}

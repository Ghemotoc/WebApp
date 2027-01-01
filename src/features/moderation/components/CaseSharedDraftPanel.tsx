/**
 * CaseSharedDraftPanel: the rating of a reported draft, the day it was shared with first readers
 * and how many people have it (story S1-E3-24; Nora, SAFETY, 28 Dec 2026).
 *
 * The text itself stands in CaseKeptTextPanel above it. Staff never see who the readers are.
 * Who shows it: CasePage, when the case is about a shared draft. What it calls: useCaseSharedDraft.
 */
import { useTranslation } from 'react-i18next';

import { LabelRows } from '@/components/ui/LabelRows';
import { Notice } from '@/components/ui/Notice';

import { useCaseSharedDraft } from '../hooks/useCaseSharedDraft';
import { dateLocaleFor } from '../../../lib/romania-time';

/**
 * Renders the panel.
 *
 * @param props.caseId - the case's ID
 * @returns the panel, a message when it can't load, or null while loading or without a copy
 */
export function CaseSharedDraftPanel({ caseId }: { caseId: string }) {
  const { t, i18n } = useTranslation('moderation');
  const { data: draft, isError } = useCaseSharedDraft(caseId);
  if (isError) return <Notice tone="error">{t('keptText.loadFailed')}</Notice>;
  if (draft === undefined || draft === null) return null;
  const sharedOn = new Intl.DateTimeFormat(dateLocaleFor(i18n.language), {
    dateStyle: 'medium',
    timeStyle: 'short',
  }).format(new Date(draft.sharedAt));
  return (
    <section
      aria-labelledby="case-shared-draft-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-4"
    >
      <h2 id="case-shared-draft-heading" className="m-0 type-subheading text-ink-heading">
        {t('sharedDraft.heading')}
      </h2>
      <LabelRows
        rows={[
          { label: t('sharedDraft.rating'), value: t(`pictures.ratings.${draft.rating}`) },
          { label: t('sharedDraft.sharedOn'), value: sharedOn },
          { label: t('sharedDraft.people'), value: String(draft.peopleCount) },
        ]}
      />
    </section>
  );
}

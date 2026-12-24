/**
 * PromptsSection: one kind of writing prompt on the Writers' hub staff page: the list with upcoming
 * prompts, adding, changing and deleting (bundle GAPS-12c). Every change is in the audit log.
 * The page shows it twice: "Prompt of the week" and "Campaign prompts" (S1-E11-104).
 *
 * Who shows it: StaffHubPage. What it calls: useStaffPrompts, PromptForm and PromptItem.
 */
import { useState } from 'react';

import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Notice } from '@/components/ui/Notice';

import type { PromptDraft, PromptKind } from '../../api/hubPrompts';
import { useStaffPrompts } from '../../hooks/useStaffPrompts';
import { useHubTranslation } from '../../registerHubTranslations';

import { PromptForm } from './PromptForm';
import { PromptItem } from './PromptItem';

/**
 * An empty draft for a new prompt.
 *
 * @param kind - which list it is added to
 * @returns the draft
 */
function newDraft(kind: PromptKind): PromptDraft {
  return { id: null, kind, words: {}, tagNames: {}, startsOn: '', endsOn: '', campaignSlug: '' };
}

/** Where each kind's own texts are: its heading, intro, button and empty line. */
const textsOf = { weekly: 'hubStaff.prompts', campaign: 'hubStaff.campaigns' } as const;

type PromptsState = ReturnType<typeof useStaffPrompts>;

/**
 * The list, a wait, or why there is none.
 *
 * @returns the list part
 */
function PromptList({
  kind,
  state,
  editingId,
  setEditingId,
}: {
  kind: PromptKind;
  state: PromptsState;
  editingId: string | null;
  setEditingId: (id: string | null) => void;
}) {
  const { t } = useHubTranslation();
  if (state.prompts.isError) return <Notice tone="error">{t('hubStaff.loadFailed')}</Notice>;
  if (state.prompts.data === undefined)
    return <p className="m-0 text-ink-muted">{t('hubStaff.loading')}</p>;
  const prompts = state.prompts.data.filter((prompt) => prompt.kind === kind);
  if (prompts.length === 0)
    return <p className="m-0 text-ink-muted">{t(`${textsOf[kind]}.empty`)}</p>;
  return (
    <ul
      className="m-0 flex list-none flex-col gap-3 p-0"
      aria-label={t(`${textsOf[kind]}.listLabel`)}
    >
      {prompts.map((prompt) => (
        <PromptItem
          key={prompt.id}
          prompt={prompt}
          state={state}
          isEditing={editingId === prompt.id}
          onEdit={() => setEditingId(prompt.id)}
          onDone={() => setEditingId(null)}
        />
      ))}
    </ul>
  );
}

/**
 * Renders the section.
 *
 * @param props - which kind of prompt it lists
 * @returns the heading, the add form or its button, any refusal and the list
 */
export function PromptsSection({ kind }: { kind: PromptKind }) {
  const { t } = useHubTranslation();
  const state = useStaffPrompts();
  // Which prompt is open for changing: its ID, "new" for the add form, or null.
  const [editingId, setEditingId] = useState<string | null>(null);
  // A refused value gets this section's own words; the other refusals are shared.
  const failureKey =
    state.changeFailure === 'refused'
      ? `${textsOf[kind]}.refused`
      : `hubStaff.failures.${state.changeFailure ?? 'failed'}`;
  return (
    <section
      aria-labelledby={`staff-hub-prompts-${kind}`}
      className="flex max-w-[720px] flex-col gap-4"
    >
      <h2 id={`staff-hub-prompts-${kind}`} className="m-0 type-heading text-ink-heading">
        {t(`${textsOf[kind]}.heading`)}
      </h2>
      <p className="m-0 text-ink-muted">{t(`${textsOf[kind]}.intro`)}</p>
      <div aria-live="polite">
        {state.changeFailure !== null && <Notice tone="error">{t(failureKey)}</Notice>}
      </div>
      {editingId === 'new' ? (
        <Card className="flex flex-col gap-3 p-6">
          <PromptForm
            initial={newDraft(kind)}
            isBusy={state.isChanging}
            onSave={async (draft) => state.save.mutateAsync(draft).then(() => setEditingId(null))}
            onCancel={() => setEditingId(null)}
          />
        </Card>
      ) : (
        <Button className="w-fit" onClick={() => setEditingId('new')}>
          {t(`${textsOf[kind]}.add`)}
        </Button>
      )}
      <PromptList kind={kind} state={state} editingId={editingId} setEditingId={setEditingId} />
    </section>
  );
}

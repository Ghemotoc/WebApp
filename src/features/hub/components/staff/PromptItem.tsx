/**
 * PromptItem: one writing prompt on the staff page: its English and Romanian words, its days and
 * the languages it still misses (S1-E11-104), with Edit and Delete, or the form while it is being changed (bundle GAPS-12c). Delete asks
 * once more in place before taking the prompt off the hub (ConfirmDeleteButtons).
 *
 * Who shows it: PromptsSection. What it calls: the useStaffPrompts state it is given.
 */
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { languageOwnName } from '@/lib/language-names';
import { interfaceLanguages } from '@/schemas/interfaceLanguages';

import type { StaffPrompt } from '../../api/hubPrompts';
import type { useStaffPrompts } from '../../hooks/useStaffPrompts';
import { useHubTranslation } from '../../registerHubTranslations';

import { ConfirmDeleteButtons } from './ConfirmDeleteButtons';
import { formatStaffDay } from './formatStaffDay';
import { PromptForm } from './PromptForm';

/** What one item needs. */
export interface PromptItemProps {
  prompt: StaffPrompt;
  state: ReturnType<typeof useStaffPrompts>;
  isEditing: boolean;
  onEdit: () => void;
  onDone: () => void;
}

/**
 * When the prompt runs: "Starts 4 January 2027", or a campaign's first and last day.
 *
 * @returns the line
 */
function PromptDays({ prompt }: { prompt: StaffPrompt }) {
  const { t, i18n } = useHubTranslation();
  const day = formatStaffDay(prompt.startsOn, i18n.language);
  return (
    <p className="m-0 type-body text-ink-muted">
      {prompt.kind === 'campaign'
        ? t('hubStaff.campaigns.runs', {
            day,
            lastDay: formatStaffDay(prompt.endsOn, i18n.language),
          })
        : t('hubStaff.prompts.startsOn', { day })}
    </p>
  );
}

/**
 * The languages without words of their own, or nothing when every language has them.
 *
 * @returns the line
 */
function MissingLanguages({ prompt }: { prompt: StaffPrompt }) {
  const { t } = useHubTranslation();
  const missing = interfaceLanguages.filter((language) => (prompt.words[language] ?? '') === '');
  if (missing.length === 0) return null;
  return (
    <p className="m-0 type-meta text-ink-muted">
      {t('hubStaff.prompts.languagesMissing', {
        languages: missing.map(languageOwnName).join(', '),
      })}
    </p>
  );
}

/**
 * Renders one prompt.
 *
 * @returns the list item
 */
export function PromptItem({ prompt, state, isEditing, onEdit, onDone }: PromptItemProps) {
  const { t } = useHubTranslation();
  const name = prompt.words.en ?? '';
  if (isEditing) {
    return (
      <li>
        <Card className="flex flex-col gap-3 p-6">
          <PromptForm
            initial={prompt}
            isBusy={state.isChanging}
            onSave={async (draft) => state.save.mutateAsync(draft).then(onDone)}
            onCancel={onDone}
          />
        </Card>
      </li>
    );
  }
  return (
    <li>
      <Card className="flex flex-col gap-3 p-6">
        <PromptDays prompt={prompt} />
        <p lang="en" className="m-0 font-semibold break-words text-ink-heading">
          {name}
        </p>
        {prompt.words.ro !== undefined && (
          <p lang="ro" className="m-0 type-body break-words text-ink-muted">
            {prompt.words.ro}
          </p>
        )}
        <MissingLanguages prompt={prompt} />
        <div className="flex flex-wrap gap-3">
          <Button
            variant="secondary"
            aria-label={t('hubStaff.editNamed', { name })}
            onClick={onEdit}
          >
            {t('hubStaff.edit')}
          </Button>
          <ConfirmDeleteButtons
            name={name}
            isBusy={state.isChanging}
            onDelete={() => state.remove.mutate(prompt.id)}
          />
        </div>
      </Card>
    </li>
  );
}

/**
 * StoryPromptField: in a story's settings, the writing prompt the story was started from, with
 * "Take the tag off" (S1-E11-105).
 *
 * It saves at once, apart from the form's Save button, like the rank badges beside it: the tag is
 * the prompt's, not one of the writer's own tags. A story without a prompt shows nothing.
 * Who shows it: StorySettingsPage, after "Category and tags". What it calls: useStoryPrompt →
 * my_story_prompt() and leave_story_prompt().
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { promptTagName } from '@/lib/promptTagName';

import { useStoryPrompt } from '../hooks/useStoryPrompt';

import { FormSection } from './FormSection';

/**
 * Renders the section.
 *
 * @param props.slug - the writer's story
 * @returns the section, the note that the tag is off, or nothing
 */
export function StoryPromptField({ slug }: { slug: string }) {
  const { t, i18n } = useTranslation('writing');
  const { prompt, takeOff } = useStoryPrompt(slug);
  if (takeOff.isSuccess) return <Notice tone="success">{t('storyPrompt.takenOff')}</Notice>;
  if (prompt === null) return null;
  // A prompt without a short name goes by its kind, as on the story page.
  const kindName = prompt.kind === 'weekly' ? t('storyPrompt.weekly') : t('storyPrompt.label');
  const name = promptTagName(prompt.names, i18n.language)?.name ?? kindName;
  return (
    <FormSection legend={t('storyPrompt.label')}>
      {/* One group, so the settings box draws no line between its parts. The section's own name is
          hidden in that box, so the visible label repeats it for the eyes only. */}
      <div className="flex flex-col items-start gap-2">
        <p aria-hidden="true" className="m-0 type-label font-semibold text-ink">
          {t('storyPrompt.label')}
        </p>
        <p className="m-0 max-w-[640px] type-body text-ink-muted">
          {t('storyPrompt.hint', { name })}
        </p>
        <Button variant="secondary" disabled={takeOff.isPending} onClick={() => takeOff.mutate()}>
          {t('storyPrompt.takeOff')}
        </Button>
        {takeOff.isError && <Notice tone="error">{t('storyPrompt.takeOffFailed')}</Notice>}
      </div>
    </FormSection>
  );
}

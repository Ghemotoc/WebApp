/**
 * PromptNotSavedNotice: tells a writer that the story they just made was saved without its writing
 * prompt, so it won't carry the prompt's tag (S1-E11-105).
 *
 * Who shows it: the three pages a new story can open on: ChapterEditorPage, StorySettingsPage and
 * YourWritingPage. What it reads: the address's state, set by useNewStoryForm.
 */
import { useTranslation } from 'react-i18next';
import { useLocation } from 'react-router';

import { Notice } from '@/components/ui/Notice';

/**
 * Renders the notice.
 *
 * @returns the notice, or nothing when the prompt was saved or there was none
 */
export function PromptNotSavedNotice() {
  const { t } = useTranslation('writing');
  const location = useLocation() as { state?: { promptNotSaved?: boolean } | null };
  if (location.state?.promptNotSaved !== true) return null;
  return <Notice tone="warning">{t('storyPrompt.notSaved')}</Notice>;
}

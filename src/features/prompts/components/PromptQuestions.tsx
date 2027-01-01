/**
 * PromptQuestions: the four questions near the end of /prompts (S1-E11-129; the answer about AI is
 * LEGAL's wording, so nobody changes it here alone).
 *
 * Who shows it: PromptLibraryPage. What it calls: PageQuestions.
 */
import { PageQuestions } from '@/features/website/components/PageQuestions';

import { usePromptsTranslation } from '../registerPromptsTranslations';

/** The questions in the page's order, the same as in server/prompts-head.ts. */
const questionKeys = ['how', 'owner', 'free', 'ai'] as const;

/**
 * Renders the questions.
 *
 * @returns the section
 */
export function PromptQuestions() {
  const { t } = usePromptsTranslation();
  return (
    <PageQuestions
      heading={t('questions.title')}
      items={questionKeys.map((key) => ({
        question: t(`questions.${key}.question`),
        answer: t(`questions.${key}.answer`),
      }))}
    />
  );
}

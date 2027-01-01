/**
 * NameQuestions: the questions about the names, which open and close, the first one open
 * (S1-E3-28). The answers about Wikidata, AI and rare names are the ones LEGAL agreed
 * (31 Dec 2026), so their meaning doesn't change without LEGAL.
 *
 * Meanings and uncertain origins are spoken of only once a name has one (Sasha and Oscar, 1 Jan 2027).
 * Who shows it: NamesPage. What it calls: PageQuestions.
 */
import { PageQuestions } from '@/features/website/components/PageQuestions';

import { useNamesKind } from '../hooks/useNamesKind';
import { useNamesTranslation } from '../registerNamesTranslations';

/** What the names on the page say about themselves. */
interface NameQuestionsProps {
  /** Any of them has a meaning. */
  hasMeanings: boolean;
  /** The origin of any of them is uncertain. */
  hasUncertain: boolean;
}

/** The questions in the page's order. */
const questionKeys = ['real', 'uncertain', 'ai', 'use', 'useLast', 'saved'] as const;

/**
 * Renders the questions.
 *
 * @returns the section
 */
export function NameQuestions({ hasMeanings, hasUncertain }: NameQuestionsProps) {
  const { t } = useNamesTranslation();
  const kind = useNamesKind();
  // Only one of the two questions about using a name fits the page (S1-E3-34).
  const hidden = kind === 'last' ? 'use' : 'useLast';
  const items = questionKeys
    .filter((key) => key !== hidden && (key !== 'uncertain' || hasUncertain))
    .map((key) => ({
      question: t(`questions.${key}.question`),
      answer:
        key === 'ai' && !hasMeanings ? t('questions.ai.answerPlain') : t(`questions.${key}.answer`),
    }));
  return <PageQuestions heading={t('questions.title')} items={items} />;
}

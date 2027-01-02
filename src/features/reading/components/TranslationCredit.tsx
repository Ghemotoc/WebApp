/**
 * TranslationCredit: "Translated from Romanian by Ana Vlad", under the author of a translated classic
 * (bundle TRANSLATE-1b; board TrStory; Robert, 16 Nov 2026). A member's story never has it, because
 * only its writer translates it.
 *
 * Who uses it: StoryHero. What it calls: languageNameIn for the language's name.
 */
import { useTranslation } from 'react-i18next';

import { languageNameIn } from '@/lib/language-names';

import type { StoryPageData } from '../api/storyPage';

/**
 * Renders the line.
 *
 * @param props.story - the story the page shows
 * @returns the line, or nothing for an original or a story with no translator
 */
export function TranslationCredit({ story }: { story: StoryPageData }) {
  // This one line lives in reading.json, because the reader's header shows it too.
  const { t, i18n } = useTranslation('reading');
  const facts = story.edition;
  if (facts === null || facts.isOriginal || facts.translatorName === null) return null;
  return (
    <p className="m-0 type-meta break-words text-ink-muted">
      {t('editions.translatedFromBy', {
        language: languageNameIn(facts.originalLanguage, i18n.language),
        name: facts.translatorName,
      })}
    </p>
  );
}

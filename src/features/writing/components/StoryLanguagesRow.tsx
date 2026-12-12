/**
 * StoryLanguagesRow: "Languages" in Story settings' "Languages and class" box (bundle NEWLOOK-7a,
 * board D07): the story's languages in one line ("English, the original · Română edition, 2 of 3
 * chapters translated") and Manage languages, which opens the Languages page (TRANSLATE-1c).
 * Who uses it: StorySettingsPage. What it calls: useStoryLanguages and languageNameIn().
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { useStoryLanguages } from '@/features/story-languages/hooks/useStoryLanguages';
import type { StoryLanguage } from '@/features/story-languages/api/storyLanguages';
import { languageNameIn } from '@/lib/language-names';

import type { MyStory } from '../api/stories';

/**
 * The line of languages: the original first, then each other edition with its chapters.
 *
 * @param editions - the story's editions; empty while they load
 * @param fallbackCode - the story's own language, shown alone until the editions are known
 * @returns the line
 */
function useLanguagesLine(editions: StoryLanguage[], fallbackCode: string): string {
  const { t } = useTranslation('writing');
  // Each language in its own name, capitalised, as the board writes "Română edition".
  const name = (code: string) => {
    const ownName = languageNameIn(code, code);
    return ownName.charAt(0).toLocaleUpperCase(code) + ownName.slice(1);
  };
  if (editions.length === 0) return t('settingsNav.original', { language: name(fallbackCode) });
  return editions
    .map((edition) =>
      edition.isFirstEdition
        ? t('settingsNav.original', { language: name(edition.languageCode) })
        : t('settingsNav.edition', {
            language: name(edition.languageCode),
            published: edition.chaptersPublished,
            count: edition.chaptersInStory,
          }),
    )
    .join(' · ');
}

/**
 * Renders the row.
 *
 * @returns the label, the line and the link
 */
export function StoryLanguagesRow({ story }: { story: MyStory }) {
  const { t } = useTranslation('writing');
  const { languages } = useStoryLanguages(story.slug);
  const line = useLanguagesLine(languages?.editions ?? [], story.languageCode);
  return (
    <div className="flex flex-wrap items-center justify-between gap-4">
      <div className="flex min-w-0 flex-col">
        <p className="m-0 type-label font-semibold text-ink-heading">
          {t('settingsNav.languagesLabel')}
        </p>
        <p className="m-0 type-meta text-ink-muted">{line}</p>
      </div>
      <Link
        to={`/write/s/${story.slug}/languages`}
        className={buttonClassName({ variant: 'secondary' })}
      >
        <ActionIcon name="translate" size={20} />
        {t('settingsNav.manageLanguages')}
      </Link>
    </div>
  );
}

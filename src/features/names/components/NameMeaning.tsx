/**
 * NameMeaning: what stands under a name: its meaning, or that nobody is sure where it comes from
 * (S1-E3-28).
 *
 * A name without a meaning shows nothing for it; each page says once why. A meaning without a
 * translation shows in English and says so to screen readers.
 * Who shows it: NameCard, TenNames, HelpMePick and NameRows. What it calls: nothing outside
 * React and the locale files.
 */
import type { CharacterName } from '../api/characterNames';
import { useNamesTranslation } from '../registerNamesTranslations';

/**
 * The meaning, or "The origin isn't certain".
 *
 * @param props.name - the name
 * @param props.className - the line's type style
 * @returns the line, or nothing while the meaning isn't known
 */
export function NameMeaning({ name, className }: { name: CharacterName; className: string }) {
  const { t, i18n } = useNamesTranslation();
  if (name.is_uncertain) return <span className={className}>{t('list.uncertain')}</span>;
  if (name.meaning === null) return null;
  const isTranslated = name.meaning_language === i18n.language;
  return (
    <span lang={isTranslated ? undefined : name.meaning_language} className={className}>
      {name.meaning}
    </span>
  );
}

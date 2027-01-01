/**
 * LetterLinks: the letters of a language, each a link to its own list, on two lines of the same
 * length (S1-E3-28; Robert, 31 Dec 2026: "on 2 more or less equal lines"), seven in a row on
 * phones and tablets.
 *
 * Who shows it: NamesPage (in a fold on a phone) and NamesListPage. What it calls: letterOfSlug for
 * "a-ring" → "Å".
 */
import { Link } from 'react-router';

import { letterOfSlug } from '@/lib/characterNames';
import { cn } from '@/lib/utils';

import type { NameLanguage } from '../api/characterNames';
import { useNamesLinks } from '../hooks/useNamesLinks';
import { letterClass, letterGridClass, letterLines } from '../lib/letterGrid';
import { useNamesTranslation } from '../registerNamesTranslations';

/** What the links need. */
interface LetterLinksProps {
  language: NameLanguage;
  letters: string[];
  /** The letter of the page, when the page is a letter's. */
  current?: string;
  className?: string;
}

/**
 * Renders the letters.
 *
 * @returns the navigation
 */
export function LetterLinks({ language, letters, current, className }: LetterLinksProps) {
  const { t } = useNamesTranslation();
  const linkTo = useNamesLinks();
  const label =
    language.first_many === undefined
      ? t('list.notSureLabel')
      : t('letters.title', { first_many: language.first_many });
  return (
    <nav aria-label={label} className={cn(letterGridClass, className)} style={letterLines(letters)}>
      {letters.map((letter) => (
        <Link
          key={letter}
          to={linkTo({ languageSlug: language.slug, letter })}
          aria-label={t('letters.label', { letter: letterOfSlug(letter) })}
          aria-current={letter === current ? 'page' : undefined}
          className={letterClass}
        >
          {letterOfSlug(letter)}
        </Link>
      ))}
    </nav>
  );
}

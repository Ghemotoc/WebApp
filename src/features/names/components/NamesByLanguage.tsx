/**
 * NamesByLanguage: every language with at least 20 names, as plain links in the alphabet's order
 * (S1-E3-28; Robert, 31 Dec 2026, 23:25 UTC: "how can you say names by language when we will have
 * a lot more languages?"). The last one is "We're not sure", the names without a known language.
 *
 * Who shows it: NamesPage, on the main page. What it calls: PhoneFold.
 */
import { Link } from 'react-router';

import type { ListedLanguage } from '../api/characterNames';
import { useKindWords } from '../hooks/useKindWords';
import { useNamesLinks } from '../hooks/useNamesLinks';
import { useNamesTranslation } from '../registerNamesTranslations';

import { PhoneFold } from '@/components/ui/PhoneFold';

/** The box under the names: white around the row on a phone, nothing on a wider window. */
export const underTheNamesClass =
  'mt-4 max-sm:rounded-card max-sm:bg-surface-inner max-sm:px-4 sm:mt-10';

/**
 * Renders the languages.
 *
 * @param props.languages - the languages in the page's order
 * @returns the heading and the links
 */
export function NamesByLanguage({ languages }: { languages: ListedLanguage[] }) {
  const { t } = useNamesTranslation();
  const { notSureLabel } = useKindWords();
  const linkTo = useNamesLinks();
  return (
    <PhoneFold
      heading={t('list.byLanguage')}
      headingId="names-by-language"
      className={underTheNamesClass}
    >
      <nav aria-labelledby="names-by-language">
        <ul className="m-0 list-none columns-2 gap-6 p-0 pb-3 sm:mt-3 sm:columns-4 sm:rounded-card sm:bg-surface-inner sm:px-6 sm:py-4 lg:columns-6">
          {languages.map(({ slug, label }) => (
            <li key={slug} className="break-inside-avoid">
              <Link
                to={linkTo({ languageSlug: slug })}
                aria-label={label === null ? notSureLabel : undefined}
                className="flex min-h-11 items-center type-label text-ink-heading no-underline wrap-anywhere hover:text-ink-heading hover:underline"
              >
                {label ?? t('list.notSure')}
              </Link>
            </li>
          ))}
        </ul>
      </nav>
    </PhoneFold>
  );
}

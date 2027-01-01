/**
 * KindSwitch: "First names | Last names" in the bar over the names (S1-E3-34; the drawing
 * last-names.html).
 *
 * Two links, because each kind has its own pages. The switch keeps the language where the other kind
 * has a page for it, and leads to the other kind's main page where it doesn't.
 * Who shows it: TenNames, once last names are on the site. What it calls: useNamesLinks.
 */
import { Link } from 'react-router';

import type { NamesKind } from '@/lib/characterNames';

import { useNamesKind } from '../hooks/useNamesKind';
import { useNamesLinks } from '../hooks/useNamesLinks';
import { useNamesTranslation } from '../registerNamesTranslations';

/** The two kinds in their order. */
const kinds: readonly NamesKind[] = ['first', 'last'];

/** What the switch needs. */
interface KindSwitchProps {
  /** The page's language, or null on the main page. */
  languageSlug: string | null;
  /** Whether the other kind has a page for that language. */
  hasOtherKind: boolean;
}

/**
 * Renders the switch.
 *
 * @returns the two links, the page's own one named as the current one
 */
export function KindSwitch({ languageSlug, hasOtherKind }: KindSwitchProps) {
  const { t } = useNamesTranslation();
  const pageKind = useNamesKind();
  const linkTo = useNamesLinks();
  return (
    <div
      role="group"
      aria-label={t('kind.label')}
      className="flex shrink-0 rounded-field border border-control-border sm:w-fit"
    >
      {kinds.map((kind) => (
        <Link
          key={kind}
          to={linkTo({
            kind,
            languageSlug: kind === pageKind || hasOtherKind ? languageSlug : null,
          })}
          aria-current={kind === pageKind ? 'true' : undefined}
          className="flex min-h-[46px] flex-1 items-center sm:flex-none sm:whitespace-nowrap justify-center px-4 text-center type-label font-semibold text-ink-heading no-underline first:rounded-l-[11px] last:rounded-r-[11px] hover:text-ink-heading hover:underline aria-[current=true]:bg-chip-on aria-[current=true]:text-chip-on-text"
        >
          {t(`kind.${kind}`)}
        </Link>
      ))}
    </div>
  );
}

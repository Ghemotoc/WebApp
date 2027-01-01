/**
 * UseNameLink: "Use this name", from a name to the page that makes a character with it (S1-E21-10).
 *
 * In lists it says "Use", because the longer words don't fit beside a name in every language. Its
 * name for a screen reader starts with the words on the screen and adds the name ("Use Matei"), so
 * voice control finds it (WCAG 2.2, 2.5.3). Search engines don't follow it: the page behind it is
 * for members.
 * Who shows it: NameCard, TenNames, HelpMePick and NameRows. What it calls: useSession and
 * lib/newCharacterAddress.ts.
 */
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { useSession } from '@/features/auth/hooks/useSession';
import { pathToUseName } from '@/lib/newCharacterAddress';
import { cn } from '@/lib/utils';

import { useNamesTranslation } from '../registerNamesTranslations';

/** What the link needs. */
interface UseNameLinkProps {
  name: string;
  /** True in a list: the short word and a lower row, at least 24 px (WCAG 2.2, 2.5.8). */
  isShort?: boolean;
  className?: string;
}

/**
 * Renders the link.
 *
 * @returns the link
 */
export function UseNameLink({ name, isShort = false, className }: UseNameLinkProps) {
  const { t } = useNamesTranslation();
  const { userId } = useSession();
  return (
    <Link
      to={pathToUseName(name, userId !== null)}
      rel="nofollow"
      aria-label={t(isShort ? 'use.shortLabel' : 'use.buttonLabel', { name })}
      className={cn(buttonClassName({ variant: 'text' }), isShort && 'h-8 flex-none', className)}
    >
      {t(isShort ? 'use.short' : 'use.button')}
    </Link>
  );
}

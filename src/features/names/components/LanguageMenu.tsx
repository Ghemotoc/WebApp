/**
 * LanguageMenu: the button over the ten names that says which language they come from and opens the
 * list of languages (S1-E3-28).
 *
 * The rows are links to the language's own page. Enter or Space opens it on the field, the arrow
 * keys move, Escape or a press outside closes it, and Escape gives the focus back to the button.
 * Who shows it: TenNames. What it calls: LanguageFinder.
 */
import { useEffect, useId, useRef, useState } from 'react';
import { useNavigate } from 'react-router';

import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { cn } from '@/lib/utils';

import type { ListedLanguage, NameLanguage } from '../api/characterNames';
import { useNamesLinks } from '../hooks/useNamesLinks';
import { useNamesTranslation } from '../registerNamesTranslations';

import { LanguageFinder } from './LanguageFinder';

/** What the menu needs. */
interface LanguageMenuProps {
  languages: ListedLanguage[];
  /** The page's language of names, or null on the main page. */
  language: NameLanguage | null;
}

/**
 * The open state: a press outside and Escape close it, and opening it puts the focus on the field.
 *
 * @returns whether it is open, its setter and the refs of the box and the button
 */
function useOpenList() {
  const [isOpen, setIsOpen] = useState(false);
  const boxRef = useRef<HTMLDivElement>(null);
  const buttonRef = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (!isOpen) return undefined;
    boxRef.current?.querySelector('input')?.focus({ preventScroll: true });
    // Step 1: Escape closes it and gives the focus back.
    const onKey = (event: KeyboardEvent) => {
      if (event.key !== 'Escape') return;
      setIsOpen(false);
      buttonRef.current?.focus();
    };
    // Step 2: a press or a Tab to somewhere else closes it too.
    const onLeave = (event: Event) => {
      if (!boxRef.current?.contains(event.target as Node)) setIsOpen(false);
    };
    document.addEventListener('keydown', onKey);
    document.addEventListener('pointerdown', onLeave);
    document.addEventListener('focusin', onLeave);
    return () => {
      document.removeEventListener('keydown', onKey);
      document.removeEventListener('pointerdown', onLeave);
      document.removeEventListener('focusin', onLeave);
    };
  }, [isOpen]);
  return { isOpen, setIsOpen, boxRef, buttonRef };
}

/**
 * Renders the button and the open list.
 *
 * @returns the menu
 */
export function LanguageMenu({ languages, language }: LanguageMenuProps) {
  const { t } = useNamesTranslation();
  const navigate = useNavigate();
  const linkTo = useNamesLinks();
  const listId = useId();
  const { isOpen, setIsOpen, boxRef, buttonRef } = useOpenList();
  const notSure = language === null ? t('list.anyLanguage') : t('list.notSure');
  const label = language?.label ?? notSure;
  const addressOf = (languageSlug: string | null) => linkTo({ languageSlug });
  return (
    <div ref={boxRef} className="relative sm:w-fit">
      <button
        ref={buttonRef}
        type="button"
        aria-expanded={isOpen}
        aria-controls={listId}
        aria-label={t('list.languageLabel', { language: label })}
        onClick={() => setIsOpen(!isOpen)}
        className={buttonClassName(
          { variant: 'secondary' },
          'h-12 w-full justify-between sm:min-w-60',
        )}
      >
        <span className="truncate">{label}</span>
        <ChevronDownIcon
          aria-hidden="true"
          size={20}
          className={cn(
            'shrink-0 transition-transform motion-reduce:transition-none',
            isOpen && 'rotate-180',
          )}
        />
      </button>
      <div
        id={listId}
        hidden={!isOpen}
        className="absolute top-14 left-0 z-20 w-full rounded-field border border-hairline bg-surface-inner p-3 shadow-popover sm:w-80"
      >
        {isOpen && (
          <LanguageFinder
            languages={languages}
            chosen={language?.slug ?? null}
            addressOf={addressOf}
            onFollow={() => setIsOpen(false)}
            onPick={(languageSlug) => {
              setIsOpen(false);
              void navigate(addressOf(languageSlug));
            }}
          />
        )}
      </div>
    </div>
  );
}

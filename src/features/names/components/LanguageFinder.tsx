/**
 * LanguageFinder: "Find a language": a field and the languages under it (S1-E3-28; Robert,
 * 31 Dec 2026, 23:44 UTC: once somebody types, only the languages that match stay).
 *
 * "Any language" comes first and goes away while somebody types. Enter picks the only match. The
 * number of matches is read out. The arrow keys move between the field and the rows.
 * Who shows it: LanguageMenu, where each row is a link, and HelpMePick, where each is a button.
 * What it calls: findLanguages.
 */
import { useId, useRef, useState, type KeyboardEvent } from 'react';
import { Link } from 'react-router';

import { SearchIcon } from '@/components/icons/SearchIcon';
import { cn } from '@/lib/utils';

import type { ListedLanguage } from '../api/characterNames';
import { useKindWords } from '../hooks/useKindWords';
import { findLanguages } from '../lib/findLanguages';
import { useNamesTranslation } from '../registerNamesTranslations';

/** What the finder needs. */
interface LanguageFinderProps {
  languages: ListedLanguage[];
  /** The language chosen now, null for any, or undefined when nothing is chosen yet. */
  chosen?: string | null;
  /** A row's address; without it the rows are buttons. */
  addressOf?: (languageSlug: string | null) => string;
  /** Somebody pressed a button row, or Enter with one language left; null is any language. */
  onPick: (languageSlug: string | null) => void;
  /** Somebody followed a link row. */
  onFollow?: () => void;
  /** Shows two and a half rows on a phone, where the box around it is long already. */
  isShort?: boolean;
}

/** What one row needs. */
interface LanguageRowProps {
  slug: string | null;
  label: string;
  /** What a screen reader says, when it is more than the label. */
  spokenLabel?: string;
  finder: LanguageFinderProps;
}

/** One row: at least 44 px high, with the chosen one in bold and named as the current one. */
const rowClass =
  'flex min-h-11 w-full items-center rounded-field px-3 text-left type-body text-ink-heading no-underline hover:bg-tint hover:text-ink-heading aria-[current=true]:font-semibold';

/**
 * One language.
 *
 * @returns a link or a button in a list item
 */
function LanguageRow({ slug, label, spokenLabel, finder }: LanguageRowProps) {
  const shared = {
    'aria-label': spokenLabel,
    'aria-current': finder.chosen === slug ? true : undefined,
    className: rowClass,
  };
  return (
    <li className="border-t border-hairline first:border-t-0">
      {finder.addressOf === undefined ? (
        <button type="button" onClick={() => finder.onPick(slug)} {...shared}>
          {label}
        </button>
      ) : (
        <Link to={finder.addressOf(slug)} onClick={finder.onFollow} {...shared}>
          {label}
        </Link>
      )}
    </li>
  );
}

/**
 * Moves the focus between the field and the rows with the arrow keys.
 *
 * @param event - the key press
 * @param box - the finder's box
 */
function moveBetweenRows(event: KeyboardEvent, box: HTMLElement | null) {
  const step = { ArrowDown: 1, ArrowUp: -1 }[event.key];
  if (step === undefined || box === null) return;
  const stops = [...box.querySelectorAll<HTMLElement>('input, a, button')];
  const next = stops[stops.indexOf(event.target as HTMLElement) + step];
  if (next === undefined) return;
  event.preventDefault();
  next.focus();
}

/** What the field needs. */
interface FinderFieldProps {
  typed: string;
  onType: (typed: string) => void;
  onKeyDown: (event: KeyboardEvent) => void;
}

/**
 * The search field with its picture. The box shows the focus for the field inside it, so the field
 * draws no second outline.
 *
 * @returns the field and its label for screen readers
 */
function FinderField({ typed, onType, onKeyDown }: FinderFieldProps) {
  const { t } = useNamesTranslation();
  const fieldId = useId();
  return (
    <div className="flex min-h-11 items-center gap-2 rounded-field border border-control-border bg-surface-inner px-3 text-ink-muted focus-within:[outline:2px_solid_var(--focus-ring)]">
      <SearchIcon size={18} aria-hidden="true" className="shrink-0" />
      <label htmlFor={fieldId} className="sr-only">
        {t('list.findLanguage')}
      </label>
      <input
        id={fieldId}
        type="text"
        autoComplete="off"
        value={typed}
        placeholder={t('list.findLanguage')}
        onChange={(event) => onType(event.target.value)}
        onKeyDown={onKeyDown}
        className="min-h-11 w-full min-w-0 border-0 bg-transparent type-body text-ink-heading shadow-none! outline-none! placeholder:text-ink-muted"
      />
    </div>
  );
}

/**
 * Renders the finder.
 *
 * @returns the field, the rows and the line for screen readers
 */
export function LanguageFinder(props: LanguageFinderProps) {
  const { t } = useNamesTranslation();
  const { notSureLabel } = useKindWords();
  const [typed, setTyped] = useState('');
  const boxRef = useRef<HTMLDivElement>(null);
  const matches = findLanguages(props.languages, typed);
  const isTyping = typed.trim() !== '';
  const [onlyMatch] = matches;

  /** Enter in the field picks the language when only one is left. */
  const onFieldKey = (event: KeyboardEvent) => {
    if (event.key !== 'Enter') return;
    event.preventDefault();
    if (isTyping && matches.length === 1 && onlyMatch !== undefined) props.onPick(onlyMatch.slug);
  };
  const found =
    matches.length === 0
      ? t('list.noLanguage')
      : t('list.languagesFound', { count: matches.length });
  return (
    <div
      ref={boxRef}
      role="presentation"
      onKeyDown={(event) => moveBetweenRows(event, boxRef.current)}
    >
      <FinderField typed={typed} onType={setTyped} onKeyDown={onFieldKey} />
      {/* The last row in view is cut in half, so people see that the list goes on. */}
      <ul
        className={cn(
          'm-0 mt-2 max-h-[242px] list-none overflow-y-auto p-0 [scrollbar-width:none]',
          props.isShort && 'max-sm:max-h-[110px]',
        )}
      >
        {!isTyping && <LanguageRow slug={null} label={t('list.anyLanguage')} finder={props} />}
        {matches.map(({ slug, label }) => (
          <LanguageRow
            key={slug}
            slug={slug}
            label={label ?? t('list.notSure')}
            spokenLabel={label === null ? notSureLabel : undefined}
            finder={props}
          />
        ))}
      </ul>
      {isTyping && matches.length === 0 && (
        <p className="m-0 px-3 py-2 type-body text-ink-heading">{found}</p>
      )}
      <p aria-live="polite" className="sr-only">
        {isTyping && found}
      </p>
    </div>
  );
}

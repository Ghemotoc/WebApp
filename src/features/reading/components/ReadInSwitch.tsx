/**
 * ReadInSwitch: "Read in: English", the control that changes a story's language (bundle
 * TRANSLATE-1b; boards TrStory and TrReader; Robert, 16 Nov 2026).
 *
 * What it shows (NEWLOOK-5b, board B07): a quiet bar button with a globe, the language's own name
 * and a chevron, taking the selected fill while its list is open. The list is a 300 px pop-over,
 * one link per language the story can be read in: a tick on the one being read (on a lilac row),
 * the language's name, and under it "Translated by <name>" (a classic) or "Original"; in the
 * reader a line under the links says "The chapter stays the same. The choice is remembered for
 * this story." Each link leads to the same chapter in that language and carries the paragraph the
 * reader was on (lib/languageSwitchPlace.ts); the new page brings that paragraph back and tells a
 * screen reader where it is (LanguageSwitchNote, BOOKS B07, user story 2.7).
 * Robert's rule (16 Nov 2026, 12:23 UTC): it shows only when a story has more than one language.
 * For a story in one language the database sends no editions and this draws nothing.
 * The choice is remembered for the story in this browser (lib/rememberedEdition.ts) and, for a
 * signed-in reader, in the account, so every device opens the same language (design books item 17).
 * Two looks: the bar button (the reader's chapter bar and the teaser), and on the story page since
 * BOOKS B09 (user story 2.9, board B09-StoryLanguages) a "Read in" label beside a drop-down-like
 * field showing the language. It stays a button with a list of links, not a native select,
 * because picking a language opens another page, and a select that navigates on change breaks
 * WCAG 3.2.2 (On input).
 * Accessibility: the button's name is "Read in: <language>", which holds its visible words
 * (WCAG 2.5.3), with aria-expanded; the list is a navigation of real links (each opens a page),
 * the current one marked with aria-current, each named "<language> · <note>" through a hidden
 * middot; Escape closes it and puts the focus back on the button; rows at least 44 px.
 * Who uses it: StoryHero directly; ChapterBar and TeaserPage through LazyReadInSwitch.
 */
import { useEffect, useId, useRef, useState, type MouseEvent, type RefObject } from 'react';
import { Link, useNavigate } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { ChevronDownIcon } from '@/components/icons/ChevronDownIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { languageOwnName } from '@/lib/language-names';
import { cn } from '@/lib/utils';
import { useRememberedPlace } from '@/lib/remembered/useRememberedPlace';

import type { StoryEdition } from '../api/editions';
import { firstBlockInView, type LanguageSwitchState } from '../lib/languageSwitchPlace';
import { saveRememberedEdition } from '../lib/rememberedEdition';
import { useEditionsTranslation } from '../registerEditionsTranslations';
import { languageAttributes } from '@/lib/text-direction';

import { openButtonClass } from './ReadingSettingsControl';

/** The list's width in pixels (the w-[300px] class below; the kit's .rmenu, board B07). */
const LIST_WIDTH = 300;

/** What the switch needs. */
export interface ReadInSwitchProps {
  /** The story's editions, the first edition first; fewer than two draws nothing. */
  editions: StoryEdition[];
  /** In the reader: the chapter's number (the link then keeps the paragraph); null on the story page. */
  chapterNumber: number | null;
  /** 'pill' (default) or 'field', the story page's "Read in [English ▾]" (board B09). */
  look?: 'pill' | 'field';
}

/** What the button that opens the list needs. */
interface ReadInButtonProps {
  look: 'pill' | 'field';
  languageCode: string;
  isOpen: boolean;
  listId: string;
  onToggle: () => void;
  buttonRef: RefObject<HTMLButtonElement | null>;
}

/**
 * The button that opens the list, in either look. Its name is always "Read in: <language>", so
 * both looks read the same to a screen reader and include the visible words (WCAG 2.5.3).
 *
 * @returns the pill, or the "Read in" label and its field
 */
function ReadInButton({
  look,
  languageCode,
  isOpen,
  listId,
  onToggle,
  buttonRef,
}: ReadInButtonProps) {
  const { t } = useEditionsTranslation();
  const language = languageOwnName(languageCode);
  const shared = {
    ref: buttonRef,
    type: 'button' as const,
    'aria-expanded': isOpen,
    'aria-controls': listId,
    onClick: onToggle,
  };
  if (look === 'pill') {
    // Board B07: the bar's quiet button with the globe, the language's own name and a chevron; the
    // selected fill while the list is open, as the kit draws .btn[aria-expanded=true].
    return (
      <button
        {...shared}
        aria-label={t('readIn', { language })}
        className={buttonClassName(
          { variant: 'secondary', size: 'md' },
          cn('shrink-0 gap-2 whitespace-nowrap', isOpen && openButtonClass),
        )}
      >
        <ActionIcon name="globe" size={18} className="flex-none" />
        <span {...languageAttributes(languageCode)}>{language}</span>
        <ChevronDownIcon />
      </button>
    );
  }
  // Board B09: "Read in" in the label type, then a field as wide as its words, the drop-down
  // rule's chevron 14 px from the right edge and 36 px right padding (DoD, drop-downs).
  return (
    <span className="flex items-center gap-3">
      <span aria-hidden="true" className="type-label font-semibold text-ink-heading">
        {t('readInList')}
      </span>
      <button
        {...shared}
        aria-label={t('readIn', { language })}
        className="relative inline-flex h-11 cursor-pointer items-center field-box pr-9 pl-4 type-body whitespace-nowrap"
      >
        <span {...languageAttributes(languageCode)}>{language}</span>
        <span className="pointer-events-none absolute top-1/2 right-[14px] -translate-y-1/2">
          <ChevronDownIcon />
        </span>
      </button>
    </span>
  );
}

/** Where one edition's link leads: its story page, or the same chapter in that language. */
function editionAddress(edition: StoryEdition): string {
  const storyAddress = `/s/${edition.slug}`;
  return edition.chapterCode === null ? storyAddress : `${storyAddress}/${edition.chapterCode}`;
}

/**
 * The line under the language's name (board B07): "Original", "Translated by …", or nothing. A
 * middot only a screen reader hears keeps the link's name "English · Translated by …".
 */
function EditionNote({ edition }: { edition: StoryEdition }) {
  const { t } = useEditionsTranslation();
  let note: string | null = null;
  if (edition.isOriginal) note = t('original');
  else if (edition.translatorName !== null) {
    note = t('translatedBy', { name: edition.translatorName });
  }
  if (note === null) return null;
  return (
    <>
      <span className="sr-only"> · </span>
      <span className="block type-meta font-normal text-ink-muted">{note}</span>
    </>
  );
}

/**
 * One row of the list (board B07, the kit's .rmenu button): a tick on the one on screen (the
 * others keep its room), then the language in the label type and its note under it; the row being
 * read sits on the lilac hero tint.
 */
function EditionLink(props: {
  edition: StoryEdition;
  onPick: (edition: StoryEdition, event: MouseEvent<HTMLAnchorElement>) => void;
}) {
  const { edition, onPick } = props;
  return (
    <li>
      <Link
        to={editionAddress(edition)}
        aria-current={edition.isCurrent ? 'true' : undefined}
        onClick={(event) => onPick(edition, event)}
        className={cn(
          'flex min-h-11 items-start gap-2 rounded-field px-3 py-2 type-label break-words text-ink-heading no-underline hover:bg-hero',
          edition.isCurrent && 'bg-hero',
        )}
      >
        <ActionIcon
          name="check"
          size={18}
          className={cn('mt-px flex-none', !edition.isCurrent && 'invisible')}
        />
        <span className="min-w-0">
          <span className="font-semibold" {...languageAttributes(edition.languageCode)}>
            {languageOwnName(edition.languageCode)}
          </span>
          <EditionNote edition={edition} />
        </span>
      </Link>
    </li>
  );
}

/**
 * Closes the list on Escape (focus back on the pill) and on a press anywhere outside it.
 *
 * @param isOpen - whether the list is open
 * @param close - closes it; `true` also returns the focus to the pill
 * @returns the ref to put on the element that wraps the pill and the list
 */
function useCloseFromOutside(isOpen: boolean, close: (refocus: boolean) => void) {
  const wrapperRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (!isOpen) return undefined;
    /** Escape closes the list and returns to the pill. */
    function onKeyDown(event: KeyboardEvent) {
      if (event.key === 'Escape') close(true);
    }
    /** A press outside the switch closes the list. */
    function onPointerDown(event: PointerEvent) {
      const wrapper = wrapperRef.current;
      if (wrapper !== null && event.target instanceof Node && !wrapper.contains(event.target)) {
        close(false);
      }
    }
    document.addEventListener('keydown', onKeyDown);
    document.addEventListener('pointerdown', onPointerDown);
    return () => {
      document.removeEventListener('keydown', onKeyDown);
      document.removeEventListener('pointerdown', onPointerDown);
    };
  }, [isOpen, close]);
  return wrapperRef;
}

/**
 * Keeps the language a reader picks for a story: in this browser (lib/rememberedEdition.ts) and,
 * signed in, in the account so every device opens it (design books item 17).
 *
 * @param editions - the story's editions; the first one's address names the story
 * @returns remember(languageCode)
 */
function useRememberLanguage(editions: StoryEdition[]): (languageCode: string) => void {
  const firstEditionSlug = editions[0]?.slug ?? null;
  const { remember } = useRememberedPlace('story_edition', firstEditionSlug);
  return (languageCode: string) => {
    if (firstEditionSlug === null) return;
    saveRememberedEdition(firstEditionSlug, languageCode);
    remember({ languageCode });
  };
}

/**
 * The open list (board B07, the kit's .rmenu): a white 300 px pop-over with the box line, 16 px
 * corners and the pop-over shadow, 8 px inside; in the reader a line under the links says the
 * chapter stays the same.
 *
 * @returns the navigation of the story's languages, hidden while closed
 */
function ReadInList(props: {
  listId: string;
  isOpen: boolean;
  hangsFromLeft: boolean;
  editions: StoryEdition[];
  isInReader: boolean;
  onPick: (edition: StoryEdition, event: MouseEvent<HTMLAnchorElement>) => void;
}) {
  const { t } = useEditionsTranslation();
  return (
    <nav
      id={props.listId}
      aria-label={t('readInList')}
      hidden={!props.isOpen}
      className={cn(
        'absolute top-full z-20 mt-2 flex w-[300px] max-w-[calc(100vw-32px)] flex-col rounded-card border border-border bg-paper p-2 shadow-popover',
        props.hangsFromLeft ? 'left-0' : 'right-0',
      )}
    >
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {props.editions.map((edition) => (
          <EditionLink key={edition.slug} edition={edition} onPick={props.onPick} />
        ))}
      </ul>
      {props.isInReader && (
        <p className="m-0 mt-1 max-w-none border-t border-border px-3 pt-2 pb-1 type-meta text-ink-muted">
          {t('chapterStays')}
        </p>
      )}
    </nav>
  );
}

/**
 * Renders the switch.
 *
 * @returns the pill (or field) and its list, or nothing for a story in one language
 */
export function ReadInSwitch({ editions, chapterNumber, look = 'pill' }: ReadInSwitchProps) {
  const [isOpen, setIsOpen] = useState(false);
  // Which edge of the pill the list hangs from, so it never leaves the screen (rule 21).
  const [hangsFromLeft, setHangsFromLeft] = useState(false);
  const buttonRef = useRef<HTMLButtonElement>(null);
  const listId = `read-in-${useId()}`;
  const wrapperRef = useCloseFromOutside(isOpen, (refocus) => {
    setIsOpen(false);
    if (refocus) buttonRef.current?.focus();
  });

  const rememberLanguage = useRememberLanguage(editions);
  const navigate = useNavigate();

  // Robert, 16 Nov 2026: no switch for a story in one language.
  if (editions.length < 2) return null;
  const current = editions.find((edition) => edition.isCurrent) ?? editions[0];
  if (current === undefined) return null;

  /**
   * Remembers the language picked for this story, then opens it. In the reader the paragraph on
   * screen travels with it in the navigation's state (BOOKS B07); on the story page the link
   * simply opens.
   */
  function pick(edition: StoryEdition, event: MouseEvent<HTMLAnchorElement>) {
    rememberLanguage(edition.languageCode);
    setIsOpen(false);
    // A new tab or window (Ctrl, Cmd, Shift or the middle button) opens the link as it is.
    const opensElsewhere = event.metaKey || event.ctrlKey || event.shiftKey || event.button !== 0;
    if (chapterNumber === null || opensElsewhere) return;
    event.preventDefault();
    const state: LanguageSwitchState = { languageSwitch: { block: firstBlockInView() } };
    void navigate(editionAddress(edition), { state });
  }

  /** Opens or closes the list; on opening, picks the side that keeps it on screen. */
  function toggle() {
    const pill = buttonRef.current;
    // Board B07 hangs the list from the button's left edge; where that would run past the screen
    // (300 px + a 16 px gutter), it hangs from the right edge instead. The field look sits at the
    // start of the line, so its list always hangs from the left.
    if (look === 'field') setHangsFromLeft(true);
    else if (pill !== null) {
      const roomToTheRight = window.innerWidth - pill.getBoundingClientRect().left;
      setHangsFromLeft(roomToTheRight >= LIST_WIDTH + 16);
    }
    setIsOpen((open) => !open);
  }

  return (
    <div ref={wrapperRef} className="relative flex-none self-start">
      <ReadInButton
        look={look}
        languageCode={current.languageCode}
        isOpen={isOpen}
        listId={listId}
        onToggle={toggle}
        buttonRef={buttonRef}
      />
      <ReadInList
        listId={listId}
        isOpen={isOpen}
        hangsFromLeft={hangsFromLeft}
        editions={editions}
        isInReader={chapterNumber !== null}
        onPick={pick}
      />
    </div>
  );
}

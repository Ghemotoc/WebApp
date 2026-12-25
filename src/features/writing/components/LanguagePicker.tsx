/**
 * LanguagePicker: the language a story (or a new language edition of it) is written in, picked by
 * typing, like Genres (story S1-E3-01; bundle RTL-2, Robert, 30 Nov 2026: any ISO 639-3 language,
 * shown "Venetian (vec)", the field a typing box like Genres with the 10 most used story languages
 * shown when it is empty).
 *
 * The chosen language shows as a chip with a remove button. Under it, a search field's pop-up list
 * offers the most used story languages while the field is empty, and up to 50 matches once the
 * writer types, found by the name in the interface language, the ISO English name or the code.
 * Picking one from the list (or typing its full name or its code and pressing Enter) chooses it and
 * clears the field; choosing another replaces it. A short line says how many languages match,
 * read out politely.
 * Who uses it: StoryBasicsSection (new story and story settings) and AddLanguageForm
 * (src/features/story-languages/). What it calls: hooks/useMostUsedStoryLanguages.ts and
 * lib/languagePickerChoices.ts.
 */
import type { TFunction } from 'i18next';
import { useMemo, useState, type ChangeEvent, type KeyboardEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { CrossIcon } from '@/components/icons/CrossIcon';
import { SearchInput } from '@/components/ui/SearchInput';
import type { LanguageChoice } from '@/lib/language-names';
import { worldLanguageEnglishName } from '@/lib/world-languages';

import { useMostUsedStoryLanguages } from '../hooks/useMostUsedStoryLanguages';
import {
  findLanguage,
  matchingLanguages,
  searchIndex,
  suggestedLanguages,
} from '../lib/languagePickerChoices';

/** What the picker needs. */
export interface LanguagePickerProps {
  /** The search field's id (the form puts the focus here when the language is missing). */
  id: string;
  /** The field's visible label, such as "Language of the story". */
  label: string;
  /** Every language to offer, named and sorted (useWorldLanguageChoices()). */
  choices: readonly LanguageChoice[];
  /** The chosen language's code, or '' for none yet. */
  value: string;
  onChange: (code: string) => void;
  /** When given, the search field's placeholder ("Choose a language"). */
  emptyLabel?: string;
  /** The id of a hint under the picker, read with the search field. */
  descriptionId?: string;
}

/** The chosen language: its "Name (code)" and a remove button. */
function LanguageChip({ label, onRemove }: { label: string; onRemove: () => void }) {
  const { t } = useTranslation('writing');
  return (
    <p className="m-0 inline-flex h-10 items-center gap-2 self-start rounded-full border border-(--pill-plum-border) bg-(--pill-plum-bg) pl-3 type-body leading-none font-semibold text-(--pill-plum-text)">
      {label}
      <button
        type="button"
        aria-label={t('newStory.languageRemove', { language: label })}
        onClick={onRemove}
        className="inline-flex size-9 items-center justify-center rounded-full hover:bg-tint"
      >
        <CrossIcon />
      </button>
    </p>
  );
}

/**
 * The chosen language's label: from the offered choices, or "English name (code)" for a language
 * the list doesn't offer (an edition already added, say).
 *
 * @returns the label, or null while none is chosen
 */
function chosenLabel(choices: readonly LanguageChoice[], code: string): string | null {
  if (code === '') return null;
  const choice = choices.find((offered) => offered.code === code);
  return choice?.label ?? `${worldLanguageEnglishName(code)} (${code})`;
}

/**
 * How typing turns into a language: picking a label from the pop-up list, or typing a full label
 * or a code and pressing Enter, chooses it and clears the field.
 *
 * @returns the typed text and the field's two handlers
 */
function useLanguageTyping(choices: readonly LanguageChoice[], onChange: (code: string) => void) {
  const [typed, setTyped] = useState('');

  /** Chooses the language the text names, if any, and clears the field. */
  function chooseFrom(text: string): boolean {
    const code = findLanguage(text, choices);
    if (code === null) return false;
    onChange(code);
    setTyped('');
    return true;
  }

  /** Picking a label from the list fills the field with it exactly, so it is chosen at once. */
  function handleChange(event: ChangeEvent<HTMLInputElement>) {
    const text = event.target.value;
    // Only a whole label counts here: a code typed letter by letter ("ro" on the way to "rom")
    // waits for Enter.
    const isWholeLabel = choices.some((choice) => choice.label === text.trim());
    if (!isWholeLabel || !chooseFrom(text)) setTyped(text);
  }

  /** Enter chooses the typed language and never sends the form (that would move the wizard on). */
  function handleKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.key !== 'Enter') return;
    event.preventDefault();
    chooseFrom(typed);
  }

  return { typed, handleChange, handleKeyDown };
}

/**
 * Renders the label, the chosen language, the search field with its pop-up list and the count.
 *
 * @returns the picker
 */
export function LanguagePicker(props: LanguagePickerProps) {
  const { id, label, choices, value, onChange, emptyLabel, descriptionId } = props;
  const { t } = useTranslation('writing');
  // Step 1: every name folded once per list, so a keystroke only compares text.
  const index = useMemo(() => searchIndex(choices), [choices]);
  const typing = useLanguageTyping(choices, onChange);
  // Step 2: the pop-up list: the most used languages while empty, the best matches once typed.
  const mostUsed = useMostUsedStoryLanguages();
  const { listed, matchCount } = matchingLanguages(index, typing.typed);
  const isEmpty = typing.typed.trim() === '';
  const offered = isEmpty ? suggestedLanguages(choices, mostUsed, value) : listed;
  const chosen = chosenLabel(choices, value);
  const describedBy = [descriptionId, `${id}-matches`].filter(Boolean).join(' ');
  return (
    <div className="flex flex-col gap-2">
      {/* The visible label; SearchInput carries the same words as the field's own label. */}
      <span aria-hidden="true" className="type-label font-semibold text-ink-heading">
        {label}
      </span>
      {chosen !== null && <LanguageChip label={chosen} onRemove={() => onChange('')} />}
      <SearchInput
        id={id}
        label={label}
        placeholder={emptyLabel ?? t('newStory.languageSearch')}
        list={`${id}-list`}
        value={typing.typed}
        autoComplete="off"
        aria-describedby={describedBy}
        onChange={typing.handleChange}
        onKeyDown={typing.handleKeyDown}
      />
      <datalist id={`${id}-list`}>
        {offered.map((choice) => (
          <option key={choice.code} value={choice.label} />
        ))}
      </datalist>
      <p id={`${id}-matches`} aria-live="polite" className="m-0 type-meta">
        {matchCountLine(typing.typed, matchCount, t)}
      </p>
    </div>
  );
}

/**
 * The line under the search field: how many languages match, or that none does.
 *
 * @param searchText - what was typed
 * @param matchCount - how many languages match it
 * @param t - the writing namespace's translate function
 * @returns the line, or '' while nothing is typed
 */
function matchCountLine(searchText: string, matchCount: number, t: TFunction<'writing'>): string {
  if (searchText.trim() === '') return '';
  if (matchCount === 0) return t('newStory.languageNoMatch', { text: searchText.trim() });
  return t('newStory.languageMatches', { count: matchCount });
}

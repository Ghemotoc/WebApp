/**
 * TagInput: the tag box: chips for the tags so far, a field to add one, and the counter
 * (story S1-E3-01).
 *
 * Board values (NewStory 4.2): a 28 px-radius box; each tag a 40 px chip in the plum tint with a
 * 36 px remove button ("Remove tag <tag>"); the field says "Add a tag"; the hint reads
 * "3 of 10 tags. Capital letters and diacritics don’t matter…". Enter or a comma adds the typed
 * tag, a pasted list with commas becomes one tag each (S1-E3-22); Backspace in an empty field
 * removes the last one. Look-alikes are merged by
 * src/features/writing/lib/tags.ts, the same rule as the database's normalise_tag().
 * CMS-1e (Robert, 30 Oct 2026): each chip shows its tag in the interface language, a name typed
 * in another language becomes the interface language's name ("fantezie" → "Fantasy" in English),
 * a tag staff haven't approved yet says "waiting for approval", and the recommended tags sit
 * under the box (TagSuggestions).
 * Who uses it: CategoryTagsSection. What it calls: useTagCatalogue().
 */
import { useId, useState, type ClipboardEvent, type KeyboardEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { useTagCatalogue, type TagCatalogue } from '@/features/tags/hooks/useTagCatalogue';
import { normaliseTypedText } from '@/lib/romanian-text';
import { useWritingLanguage } from '@/lib/writing-language';

import { addTag, MAXIMUM_TAG_LENGTH, MAXIMUM_TAGS, normaliseTag, splitTags } from '../lib/tags';

import { TagSuggestions } from './TagSuggestions';

/** What a TagInput needs. */
export interface TagInputProps {
  tags: string[];
  onChange: (tags: string[]) => void;
  errorMessage?: string;
}

/** One tag with its remove button; a tag staff haven't approved says so. */
function TagChip({
  tag,
  isWaiting,
  onRemove,
}: {
  tag: string;
  isWaiting: boolean;
  onRemove: () => void;
}) {
  const { t } = useTranslation('writing');
  return (
    <span className="inline-flex h-9 items-center gap-1 pr-1 rounded-field border border-hero-line bg-hero pl-3 type-meta leading-none font-semibold text-ink-heading">
      {tag}
      {isWaiting && <span className="ml-2 font-normal">{t('newStory.tagWaiting')}</span>}
      <button
        type="button"
        aria-label={t('newStory.removeTag', { tag })}
        onClick={onRemove}
        className="inline-flex size-7 items-center justify-center rounded-cover text-ink-heading hover:bg-tint"
      >
        <svg
          width="14"
          height="14"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="2"
          strokeLinecap="round"
          aria-hidden="true"
          focusable="false"
        >
          <path d="M18 6 6 18" />
          <path d="m6 6 12 12" />
        </svg>
      </button>
    </span>
  );
}

/**
 * How typing turns into tags: Enter or a comma adds the typed tag, a pasted list adds each of its
 * tags, Backspace on an empty field removes the last one.
 *
 * @param props - the tags, onChange and the tag catalogue
 * @returns the typed text, addName (the suggestions), addTyped (also used on blur) and the
 *   change, key and paste handlers
 */
function useTagTyping({
  tags,
  onChange,
  catalogue,
}: {
  tags: string[];
  onChange: (tags: string[]) => void;
  catalogue: TagCatalogue;
}) {
  const [typed, setTyped] = useState('');

  /** The list with one more tag, by the interface language's name when it is a known tag. */
  function withName(current: string[], name: string): string[] {
    const shown = catalogue.showTag(name);
    // A name for a tag the story already has, in another language, adds nothing.
    const isAlreadyThere = current.some(
      (existing) => normaliseTag(catalogue.showTag(existing)) === normaliseTag(shown),
    );
    return isAlreadyThere ? current : addTag(current, shown);
  }

  /** Adds every tag in a text with commas between them. */
  function addNames(text: string) {
    const next = splitTags(text).reduce(withName, tags);
    if (next !== tags) onChange(next);
  }

  /** Adds what was typed, if it is a new tag, and clears the field. */
  function addTyped() {
    addNames(typed);
    setTyped('');
  }

  /**
   * Keeps what is typed. A comma that came without its key (some phone keyboards, an
   * autocomplete) adds what stands before it, and the rest stays in the field.
   */
  function handleChange(text: string) {
    const lastComma = text.lastIndexOf(',');
    if (lastComma === -1) return setTyped(text);
    addNames(text.slice(0, lastComma));
    setTyped(text.slice(lastComma + 1).trimStart());
  }

  /** A pasted list becomes one tag each; the browser would cut it at one tag's length. */
  function handlePaste(event: ClipboardEvent<HTMLInputElement>) {
    const pasted = event.clipboardData.getData('text');
    if (!/[,\n]/.test(pasted.trim())) return;
    event.preventDefault();
    addNames(`${typed}${pasted}`);
    setTyped('');
  }

  /** Enter or a comma adds; Backspace on an empty field removes the last tag. */
  function handleKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.key === 'Enter' || event.key === ',') {
      event.preventDefault();
      addTyped();
    } else if (event.key === 'Backspace' && typed === '' && tags.length > 0) {
      onChange(tags.slice(0, -1));
    }
  }

  return { typed, addName: addNames, addTyped, handleChange, handleKeyDown, handlePaste };
}

/**
 * The hint under the box ("3 of 10 tags…") and the error, when there is one.
 *
 * @returns the two paragraphs
 */
function TagBoxMessages({
  id,
  hint,
  errorMessage,
}: {
  id: string;
  hint: string;
  errorMessage: string | undefined;
}) {
  return (
    <>
      <p id={`${id}-hint`} className="m-0 type-meta text-ink-muted">
        {hint}
      </p>
      {errorMessage !== undefined && (
        <p id={`${id}-error`} className="m-0 type-body text-destructive">
          {errorMessage}
        </p>
      )}
    </>
  );
}

/**
 * Renders the box.
 *
 * @returns the labelled tag field
 */
export function TagInput({ tags, onChange, errorMessage }: TagInputProps) {
  // What is typed here is in the story's language (S1-E3-29).
  const writingLanguage = useWritingLanguage();
  const { t } = useTranslation('writing');
  const id = useId();
  const catalogue = useTagCatalogue();
  const isFull = tags.length >= MAXIMUM_TAGS;
  const typing = useTagTyping({ tags, onChange, catalogue });

  const hint = isFull
    ? t('newStory.tagsFull', { max: MAXIMUM_TAGS })
    : t('newStory.tagsHint', { count: tags.length, max: MAXIMUM_TAGS });
  const describedBy = `${id}-hint${errorMessage === undefined ? '' : ` ${id}-error`}`;

  return (
    <div className="flex flex-col gap-2">
      <label htmlFor={id} className="type-label font-semibold text-ink-heading">
        {t('newStory.tags')}{' '}
        <span className="type-meta font-normal text-ink-muted">{t('newStory.optional')}</span>
      </label>
      <div className="flex min-h-12 flex-wrap items-center gap-2 rounded-field border border-control-border bg-field p-2">
        {tags.map((tag) => (
          <TagChip
            key={tag}
            tag={catalogue.showTag(tag)}
            isWaiting={catalogue.isLoaded && !catalogue.isApproved(tag)}
            onRemove={() => onChange(tags.filter((existing) => existing !== tag))}
          />
        ))}
        <input
          id={id}
          type="text"
          {...writingLanguage}
          value={typing.typed}
          disabled={isFull}
          placeholder={t('newStory.tagPlaceholder')}
          aria-describedby={describedBy}
          aria-invalid={errorMessage === undefined ? undefined : true}
          maxLength={MAXIMUM_TAG_LENGTH}
          onChange={(event) => {
            normaliseTypedText(event.target);
            typing.handleChange(event.target.value);
          }}
          onKeyDown={typing.handleKeyDown}
          onPaste={typing.handlePaste}
          onBlur={typing.addTyped}
          className="h-10 min-w-[160px] flex-1 border-0 bg-transparent px-3 font-body type-body text-ink outline-none placeholder:text-ink-muted"
        />
      </div>
      <TagBoxMessages id={id} hint={hint} errorMessage={errorMessage} />
      <TagSuggestions
        recommended={catalogue.recommended}
        chosen={tags.map(catalogue.showTag)}
        onAdd={typing.addName}
        isFull={isFull}
      />
    </div>
  );
}

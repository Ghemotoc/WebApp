/**
 * GenrePickerField: "Genres", the bookshop genres a story belongs to (story S1-E3-01; Robert, 26
 * Nov 2026, 20:34 UTC: "They can start from typing and then one pops up").
 *
 * Built like "Set in" (SetInCountriesField, CALM-9): up to three genres as chips, each with a
 * remove button, and a search field whose pop-up list shows the genres that match what is typed.
 * While the field is empty, the pop-up list offers the 14 most common genres; once the writer
 * types, it offers every genre that matches (Robert, 29 Nov 2026, 12:58 UTC). Under the hint, the
 * first five of those common genres sit as chips with a plus (GenreSuggestions; board D02).
 * Picking one from the list (or typing its full name and pressing Enter) adds it; at three the
 * field closes with a line saying to remove one first. An 18+ genre (erotica) is offered only to
 * adults (the database's genres_select_public), and the field says when the story must be rated
 * 18+ to keep it (set_my_story_genres() refuses it on a younger story).
 * Who uses it: CategoryTagsSection (the new story wizard and story settings).
 * What it calls: hooks/useGenres.ts for the list, useStoryListGenres() for how common each genre
 * is, and lib/genreChoices.ts for the matching and the suggestions.
 */
import { useId, useState, type ChangeEvent, type KeyboardEvent, type ReactNode } from 'react';
import { useTranslation } from 'react-i18next';

import { CrossIcon } from '@/components/icons/CrossIcon';
import { useStoryListGenres } from '@/features/discovery/hooks/useStoryListGenres';
import { MAXIMUM_GENRES, type StoryRating } from '@/schemas/story';

import type { Genre } from '../api/genres';
import { useGenres } from '../hooks/useGenres';
import {
  chosenGenreNames,
  findGenre,
  genreChoices,
  needsAdultRating,
  suggestedGenres,
  type GenreChoice,
} from '../lib/genreChoices';

import { GenreSuggestions } from './GenreSuggestions';

/** What the field needs. */
export interface GenrePickerFieldProps {
  /** The genre slugs chosen so far, in the order picked. */
  genreSlugs: readonly string[];
  /** Called with the whole new list after each change. */
  onChange: (genreSlugs: string[]) => void;
  /** The story's rating so far, so the field can say when an 18+ genre needs it. */
  rating: StoryRating | null;
  /** A translated mistake from the form's check, when there is one. */
  errorMessage?: string;
}

/** One chosen genre: its name and a remove button. */
function GenreChip({ name, onRemove }: { name: string; onRemove: () => void }) {
  const { t } = useTranslation('writing');
  return (
    <li className="inline-flex h-9 items-center gap-1 pr-1 rounded-field border border-hero-line bg-hero pl-3 type-meta leading-none font-semibold text-ink-heading">
      {name}
      <button
        type="button"
        aria-label={t('genres.remove', { genre: name })}
        onClick={onRemove}
        className="inline-flex size-7 items-center justify-center rounded-cover text-ink-heading hover:bg-tint"
      >
        <CrossIcon />
      </button>
    </li>
  );
}

/**
 * The chosen genres as chips, in the order picked; nothing while none is chosen.
 *
 * @returns the list of chips, or null
 */
function ChosenGenres({
  genreSlugs,
  genres,
  onChange,
}: {
  genreSlugs: readonly string[];
  genres: readonly Genre[];
  onChange: (genreSlugs: string[]) => void;
}) {
  const { t, i18n } = useTranslation('writing');
  if (genreSlugs.length === 0) return null;
  return (
    <ul aria-label={t('genres.groupLabel')} className="m-0 flex list-none flex-wrap gap-2 p-0">
      {genreSlugs.map((slug) => (
        <GenreChip
          key={slug}
          name={chosenGenreNames([slug], genres, i18n.language)[0] ?? slug}
          onRemove={() => onChange(genreSlugs.filter((chosen) => chosen !== slug))}
        />
      ))}
    </ul>
  );
}

/**
 * How typing turns into genres: picking a name from the pop-up list, or typing one in full and
 * pressing Enter, adds it and clears the field.
 *
 * @returns the typed text, isUnknown (Enter was pressed on a name that is no genre) and the
 *   field's two handlers
 */
function useGenreTyping({
  genreSlugs,
  onChange,
  choices,
  isFull,
}: {
  genreSlugs: readonly string[];
  onChange: (genreSlugs: string[]) => void;
  choices: GenreChoice[];
  isFull: boolean;
}) {
  const [typed, setTyped] = useState('');
  const [isUnknown, setUnknown] = useState(false);

  /** Adds the genre the text names, if any, and clears the field. */
  function addFrom(text: string): boolean {
    const slug = findGenre(text, choices);
    if (slug === null || isFull) return false;
    onChange([...genreSlugs, slug]);
    setTyped('');
    return true;
  }

  /** Picking a name from the list fills the field with it exactly, so it is added at once. */
  function handleChange(event: ChangeEvent<HTMLInputElement>) {
    const text = event.target.value;
    setUnknown(false);
    if (!addFrom(text)) setTyped(text);
  }

  /** Enter adds the typed genre and never sends the form (that would move the wizard on). */
  function handleKeyDown(event: KeyboardEvent<HTMLInputElement>) {
    if (event.key !== 'Enter') return;
    event.preventDefault();
    // A name that is no genre used to do nothing at all; now the field says so (S1-E3-22).
    if (!addFrom(typed)) setUnknown(typed.trim() !== '');
  }

  return { typed, isUnknown, handleChange, handleKeyDown };
}

/** The line under the field: how many are left, or that the field is full. */
function useGenreHint(count: number): string {
  const { t } = useTranslation('writing');
  if (count >= MAXIMUM_GENRES) return t('genres.full', { max: MAXIMUM_GENRES });
  return t('genres.hint', { count, max: MAXIMUM_GENRES });
}

/** The lines under the field: the 18+ rating a genre needs, and a mistake. */
function GenreFieldNotes({
  needsAdult,
  errorMessage,
}: {
  needsAdult: boolean;
  errorMessage: string | undefined;
}) {
  const { t } = useTranslation('writing');
  return (
    <>
      {needsAdult && (
        <p className="m-0 type-meta font-semibold text-ink">{t('genres.needsAdultRating')}</p>
      )}
      {errorMessage !== undefined && (
        <p role="alert" className="m-0 type-meta font-semibold text-destructive">
          {errorMessage}
        </p>
      )}
    </>
  );
}

/** What the field's box needs. */
interface GenreBoxProps {
  fieldId: string;
  listId: string;
  typing: ReturnType<typeof useGenreTyping>;
  isDisabled: boolean;
  isInvalid: boolean;
  /** The chosen genres' chips, drawn before the place to type. */
  chosen: ReactNode;
}

/**
 * The field's box: the chosen genres sit inside it, before the place to type, as Tags do
 * (board D07, NEWLOOK-7a).
 *
 * @returns the box
 */
function GenreBox({ fieldId, listId, typing, isDisabled, isInvalid, chosen }: GenreBoxProps) {
  const { t } = useTranslation('writing');
  return (
    <div className="flex min-h-12 flex-wrap items-center gap-2 rounded-field border border-control-border bg-field p-2 has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-(--focus-ring)">
      {chosen}
      <input
        id={fieldId}
        type="text"
        placeholder={t('genres.search')}
        list={listId}
        value={typing.typed}
        disabled={isDisabled}
        autoComplete="off"
        aria-describedby={`${fieldId}-hint`}
        aria-invalid={isInvalid ? true : undefined}
        onChange={typing.handleChange}
        onKeyDown={typing.handleKeyDown}
        className="h-10 min-w-[160px] flex-1 border-0 bg-transparent px-3 font-body type-body text-ink outline-none placeholder:text-ink-muted"
      />
    </div>
  );
}

/**
 * Renders the label, the chips, the search field with its pop-up list and the hints.
 *
 * @returns the field
 */
export function GenrePickerField({
  genreSlugs,
  onChange,
  rating,
  errorMessage,
}: GenrePickerFieldProps) {
  const { t, i18n } = useTranslation('writing');
  const fieldId = useId();
  const listId = useId();
  const { genres, isLoaded, loadFailed } = useGenres();
  // The field waits for the list: a name typed before it loaded matched nothing and was never
  // added (found by the S1-E12 epic check, 28 Nov 2026). A failed load leaves it open.
  const isWaitingForList = !isLoaded && !loadFailed;
  const choices = genreChoices(genreSlugs, genres, i18n.language);
  const isFull = genreSlugs.length >= MAXIMUM_GENRES;
  const typing = useGenreTyping({ genreSlugs, onChange, choices, isFull });
  // The empty field offers the most common genres; typing searches every genre on offer.
  const listedGenres = useStoryListGenres(true);
  const offered = typing.typed.trim() === '' ? suggestedGenres(choices, listedGenres) : choices;
  const hint = useGenreHint(genreSlugs.length);
  const problem = typing.isUnknown ? t('genres.unknown') : errorMessage;
  return (
    <div className="flex flex-col gap-3">
      <label htmlFor={fieldId} className="type-label font-semibold text-ink-heading">
        {t('genres.label')}{' '}
        <span className="type-meta font-normal text-ink-muted">{t('newStory.optional')}</span>
      </label>
      <GenreBox
        fieldId={fieldId}
        listId={listId}
        typing={typing}
        isDisabled={isFull || isWaitingForList}
        isInvalid={problem !== undefined}
        chosen={<ChosenGenres genreSlugs={genreSlugs} genres={genres} onChange={onChange} />}
      />
      <datalist id={listId}>
        {offered.map((choice) => (
          <option key={choice.slug} value={choice.name} />
        ))}
      </datalist>
      <p id={`${fieldId}-hint`} className="m-0 type-meta text-ink-muted">
        {hint}
      </p>
      {/* Board D02: five common genres to add with one press, while there is room for one. */}
      {!isFull && (
        <GenreSuggestions
          suggestions={suggestedGenres(choices, listedGenres)}
          onAdd={(slug) => onChange([...genreSlugs, slug])}
        />
      )}
      <GenreFieldNotes
        needsAdult={needsAdultRating(genreSlugs, genres, rating)}
        errorMessage={problem}
      />
    </div>
  );
}
